import 'dart:async';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Thin wrapper around [CameraController] that encapsulates the
/// NV21/BGRA8888 + sensor-orientation handling the Blayzz_Pay and
/// PremiumMobile scanners duplicate, and exposes the minimal surface
/// [ScanOrchestrator] needs.
class CameraEngine {
  CameraEngine({this.focusRefreshInterval = const Duration(seconds: 2)});

  final Duration focusRefreshInterval;

  CameraController? _controller;
  CameraDescription? _description;
  Timer? _focusTimer;
  bool _streaming = false;

  CameraController? get controller => _controller;
  bool get isReady => _controller?.value.isInitialized ?? false;
  bool get isStreaming => _streaming;

  Future<void> initialize() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw CameraException('no_camera', 'No cameras available');
    }

    _description = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      _description!,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    await _controller!.initialize();
    await _safeSet(() => _controller!.setFocusMode(FocusMode.auto));
    await _safeSet(() => _controller!.setExposureMode(ExposureMode.auto));
  }

  Future<void> startStream(
    Future<void> Function(CameraImage image) onFrame,
  ) async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (_streaming) return;
    _streaming = true;
    await controller.startImageStream((image) async {
      try {
        await onFrame(image);
      } catch (e, st) {
        if (kDebugMode) {
          // ignore: avoid_print
          print('[scan_to_pay] frame handler threw: $e\n$st');
        }
      }
    });

    if (focusRefreshInterval > Duration.zero) {
      _focusTimer?.cancel();
      _focusTimer = Timer.periodic(focusRefreshInterval, (_) {
        _safeSet(() async {
          await _controller?.setFocusMode(FocusMode.auto);
          await _controller?.setExposureMode(ExposureMode.auto);
        });
      });
    }
  }

  Future<void> stopStream() async {
    _focusTimer?.cancel();
    _focusTimer = null;
    if (!_streaming) return;
    _streaming = false;
    try {
      await _controller?.stopImageStream();
    } catch (_) {}
  }

  Future<void> setFlash(bool on) async {
    await _safeSet(
      () => _controller!.setFlashMode(on ? FlashMode.torch : FlashMode.off),
    );
  }

  Future<void> setZoom(double value) async {
    await _safeSet(() => _controller!.setZoomLevel(value));
  }

  Future<double> minZoom() async => _controller?.getMinZoomLevel() ?? 1.0;
  Future<double> maxZoom() async => _controller?.getMaxZoomLevel() ?? 1.0;

  Future<void> dispose() async {
    await stopStream();
    await _controller?.dispose();
    _controller = null;
  }

  /// Build an [InputImage] suitable for ML Kit from a camera frame.
  InputImage? buildInputImage(CameraImage image) {
    try {
      final bytes = _concatenatePlanes(image.planes);
      final rotation = _rotationFromSensor(_description?.sensorOrientation ?? 0);
      final format = Platform.isAndroid
          ? InputImageFormat.nv21
          : InputImageFormat.bgra8888;

      return InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: rotation,
          format: format,
          bytesPerRow: image.planes.first.bytesPerRow,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeSet(Future<void> Function() op) async {
    try {
      await op();
    } catch (_) {}
  }

  static Uint8List _concatenatePlanes(List<Plane> planes) {
    final total = planes.fold<int>(0, (sum, p) => sum + p.bytes.length);
    final out = Uint8List(total);
    var offset = 0;
    for (final p in planes) {
      out.setRange(offset, offset + p.bytes.length, p.bytes);
      offset += p.bytes.length;
    }
    return out;
  }

  static InputImageRotation _rotationFromSensor(int sensorOrientation) {
    switch (sensorOrientation) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }
}
