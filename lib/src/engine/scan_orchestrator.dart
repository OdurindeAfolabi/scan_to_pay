import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../config/scan_to_pay_config.dart';
import '../model/bank_info.dart';
import '../model/scan_result.dart';
import 'account_extractor.dart';
import 'camera_engine.dart';
import 'handwriting_validator.dart';
import 'ocr_engine.dart';

/// Discriminated union of states the UI renders.
sealed class ScanOrchestrationState {
  const ScanOrchestrationState();
}

/// Before camera init or permission grant.
class ScanIdle extends ScanOrchestrationState {
  const ScanIdle();
}

/// Host app should present a "camera permission denied" UI.
class ScanPermissionDenied extends ScanOrchestrationState {
  const ScanPermissionDenied();
}

/// Camera ready, no candidate locked yet.
class ScanSearching extends ScanOrchestrationState {
  const ScanSearching({required this.controller});
  final CameraController controller;
}

/// A candidate account number has been seen but hasn't yet hit the
/// required confirmation count.
class ScanConfirming extends ScanOrchestrationState {
  const ScanConfirming({
    required this.controller,
    required this.candidateAccount,
    required this.confirmCount,
    required this.required,
  });

  final CameraController controller;
  final String candidateAccount;
  final int confirmCount;
  final int required;
}

/// Orchestrator locked a result; UI should show the confirmation sheet.
class ScanComplete extends ScanOrchestrationState {
  const ScanComplete(this.result);
  final ScanResult result;
}

/// Unrecoverable error. UI should offer a retry entry point.
class ScanFailed extends ScanOrchestrationState {
  const ScanFailed(this.error);
  final Object error;
}

/// Pure-Dart engine that mirrors the logic in
/// `OptimizedScannerScreen` and PremiumMobile's `ScanToPayScannerScreen`.
///
/// No `BuildContext`, no `setState`. Everything flows through
/// [states] so the UI can be a thin `StreamBuilder`.
class ScanOrchestrator {
  ScanOrchestrator(
    this.config, {
    CameraEngine? cameraEngine,
    OcrEngine? ocrEngine,
    HandwritingValidator? validator,
    AccountNumberExtractor? extractor,
    ImagePicker? imagePicker,
  })  : _camera = cameraEngine ??
            CameraEngine(focusRefreshInterval: config.focusRefreshInterval),
        _ocr = ocrEngine ?? OcrEngine(),
        _validator = validator ?? const HandwritingValidator(),
        _extractor = extractor ??
            AccountNumberExtractor(
              minAccountLength: config.minAccountLength,
              maxAccountLength: config.maxAccountLength,
            ),
        _picker = imagePicker ?? ImagePicker() {
    _emit(const ScanIdle());
  }

  final ScanToPayConfig config;
  final CameraEngine _camera;
  final OcrEngine _ocr;
  final HandwritingValidator _validator;
  final AccountNumberExtractor _extractor;
  final ImagePicker _picker;

  final _controller = StreamController<ScanOrchestrationState>.broadcast();

  Stream<ScanOrchestrationState> get states => _controller.stream;
  CameraEngine get camera => _camera;

  ScanOrchestrationState _last = const ScanIdle();
  ScanOrchestrationState get currentState => _last;

  final Map<String, int> _candidateVotes = <String, int>{};
  final StringBuffer _sessionRawText = StringBuffer();
  final StringBuffer _postLockRawText = StringBuffer();

  String? _lockedAccount;
  int _confirmCount = 0;
  bool _sheetShown = false;
  bool _isProcessing = false;
  DateTime _lastProcessedAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;

  Future<void> start() async {
    final status = await Permission.camera.request();
    if (!status.isGranted) {
      _emit(const ScanPermissionDenied());
      return;
    }

    try {
      await _camera.initialize();
      unawaited(config.bankResolver.prefetch());
      _emit(ScanSearching(controller: _camera.controller!));
      await _camera.startStream(_handleFrame);
    } catch (e, st) {
      _report(e, st);
      _emit(ScanFailed(e));
    }
  }

  Future<void> reset() async {
    _candidateVotes.clear();
    _sessionRawText.clear();
    _postLockRawText.clear();
    _lockedAccount = null;
    _confirmCount = 0;
    _sheetShown = false;
    _isProcessing = false;
    _lastProcessedAt = DateTime.fromMillisecondsSinceEpoch(0);
    config.analyticsDelegate?.onRescan();

    if (_camera.isReady && !_camera.isStreaming) {
      await _camera.startStream(_handleFrame);
    }
    _emit(ScanSearching(controller: _camera.controller!));
  }

  Future<void> setFlash(bool on) => _camera.setFlash(on);
  Future<void> setZoom(double value) => _camera.setZoom(value);

  /// Gallery single-shot: same pipeline, no voting.
  Future<void> pickFromGallery() async {
    if (!config.enableGalleryPicker) return;
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 95,
      );
      if (image == null) return;

      final inputImage = InputImage.fromFilePath(image.path);
      final recognized = await _ocr.process(inputImage);
      final validation = _validator.validate(recognized);
      final account = _extractor.extractFromRecognized(recognized);

      if (account == null) {
        _report(
          const FormatException('No account number detected in selected image'),
          StackTrace.current,
        );
        return;
      }

      await _camera.stopStream();
      final bank = await config.bankResolver.resolve(
        accountNumber: account,
        rawOcrText: recognized.text,
      );
      _emitComplete(
        account: account,
        rawText: recognized.text,
        confidence: validation.averageConfidence,
        confirmations: 1,
        bank: bank,
      );
    } catch (e, st) {
      _report(e, st);
    }
  }

  /// Dispose all internal resources. Safe to call multiple times.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _camera.dispose();
    await _ocr.dispose();
    await config.bankResolver.invalidate();
    await _controller.close();
  }

  // -- internals ------------------------------------------------------

  Future<void> _handleFrame(CameraImage image) async {
    if (_sheetShown) return;
    final now = DateTime.now();
    if (now.difference(_lastProcessedAt) < config.processInterval) return;
    if (_isProcessing) return;

    _lastProcessedAt = now;
    _isProcessing = true;
    final stopwatch = Stopwatch()..start();

    try {
      final inputImage = _camera.buildInputImage(image);
      if (inputImage == null) return;

      final recognized = await _ocr.process(inputImage);
      final raw = recognized.text;
      _sessionRawText.write(' $raw');

      final validation = _validator.validate(recognized);
      if (!validation.isReliable) return;

      final account = _extractor.extractFromRecognized(recognized);
      if (account == null) return;

      _candidateVotes[account] = (_candidateVotes[account] ?? 0) + 1;

      if (account == _lockedAccount) {
        _confirmCount = _candidateVotes[account]!;
        _postLockRawText.write(' $raw');
      } else {
        _lockedAccount = account;
        _confirmCount = _candidateVotes[account]!;
        _postLockRawText
          ..clear()
          ..write(raw);
      }

      config.analyticsDelegate
          ?.onAccountCandidate(accountNumber: account, votes: _confirmCount);

      if (_confirmCount < config.requiredConfirmations) {
        _emit(ScanConfirming(
          controller: _camera.controller!,
          candidateAccount: account,
          confirmCount: _confirmCount,
          required: config.requiredConfirmations,
        ));
        return;
      }

      _sheetShown = true;
      await _camera.stopStream();

      final rawForBank = _postLockRawText.isNotEmpty
          ? _postLockRawText.toString()
          : _sessionRawText.toString();

      BankInfo? bank;
      try {
        bank = await config.bankResolver.resolve(
          accountNumber: account,
          rawOcrText: rawForBank,
        );
      } catch (e, st) {
        _report(e, st);
      }

      _emitComplete(
        account: account,
        rawText: rawForBank,
        confidence: validation.averageConfidence,
        confirmations: _confirmCount,
        bank: bank,
      );
    } catch (e, st) {
      _report(e, st);
    } finally {
      stopwatch.stop();
      config.analyticsDelegate?.onFrameProcessed(millis: stopwatch.elapsedMilliseconds);
      _isProcessing = false;
    }
  }

  void _emitComplete({
    required String account,
    required String rawText,
    required double confidence,
    required int confirmations,
    required BankInfo? bank,
  }) {
    final result = ScanResult(
      accountNumber: account,
      rawOcrText: rawText.trim(),
      confidence: confidence,
      confirmationCount: confirmations,
      bank: bank,
    );
    config.analyticsDelegate?.onAccountLocked(result);
    config.analyticsDelegate
        ?.onBankResolved(accountNumber: account, bank: bank?.name);
    _emit(ScanComplete(result));
  }

  void _emit(ScanOrchestrationState state) {
    if (_disposed) return;
    _last = state;
    if (!_controller.isClosed) {
      _controller.add(state);
    }
  }

  void _report(Object error, StackTrace stackTrace) {
    final handler = config.onError;
    if (handler != null) {
      handler(error, stackTrace);
    } else {
      config.analyticsDelegate?.onError(error, stackTrace);
      if (kDebugMode && !_isSilentError(error)) {
        // ignore: avoid_print
        print('[scan_to_pay] $error\n$stackTrace');
      }
    }
  }

  bool _isSilentError(Object error) {
    // Frame-level parse errors are common and noisy — swallow.
    return error is FormatException;
  }

  // Platform helper kept here so the orchestrator has zero Flutter deps
  // beyond foundation + the camera / mlkit / picker plugins.
  @visibleForTesting
  static bool get isAndroidPlatform => Platform.isAndroid;
}
