import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../config/scan_to_pay_config.dart';
import '../config/scan_to_pay_theme.dart';
import '../engine/scan_orchestrator.dart';
import '../model/scan_result.dart';
import 'account_found_sheet.dart';
import 'scan_viewfinder.dart';

/// Full-screen scanner view. Can be pushed directly by host apps that
/// want custom navigation, or invoked via [ScanToPayLauncher.push]
/// which handles routing + result callback for you.
class ScanToPayView extends StatefulWidget {
  const ScanToPayView({super.key, required this.config});

  final ScanToPayConfig config;

  @override
  State<ScanToPayView> createState() => _ScanToPayViewState();
}

class _ScanToPayViewState extends State<ScanToPayView>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final ScanOrchestrator _orchestrator;
  late final AnimationController _pulse;
  Timer? _hintRotation;
  int _hintIndex = 0;
  bool _flashOn = false;
  bool _sheetShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _orchestrator = ScanOrchestrator(widget.config);
    widget.config.analyticsDelegate?.onScannerOpened();

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _hintRotation = Timer.periodic(
      const Duration(seconds: 4),
      (_) {
        if (!mounted) return;
        final list = widget.config.hintMessages;
        if (list.isEmpty) return;
        setState(() => _hintIndex = (_hintIndex + 1) % list.length);
      },
    );

    _orchestrator.states.listen(_onState);
    _orchestrator.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _orchestrator.camera.stopStream();
    } else if (state == AppLifecycleState.resumed) {
      if (_orchestrator.currentState is ScanSearching ||
          _orchestrator.currentState is ScanConfirming) {
        _orchestrator.camera
            .startStream((image) async {}); // reuses internal path
      }
    }
  }

  void _onState(ScanOrchestrationState state) {
    if (state is ScanComplete && !_sheetShown) {
      _sheetShown = true;
      _presentSheet(state.result);
    }
  }

  Future<void> _presentSheet(ScanResult result) async {
    final theme = widget.config.theme;
    final custom = theme.accountSheetBuilder;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (ctx) {
        if (custom != null) {
          return custom(
            ctx,
            result,
            onConfirm: () async {
              Navigator.of(ctx).pop();
              await _complete(result);
            },
            onRescan: () async {
              Navigator.of(ctx).pop();
              await _rescan();
            },
          );
        }
        return AccountFoundSheet(
          result: result,
          theme: theme,
          knownBankNames: widget.config.bankResolver.knownBankNames,
          onConfirm: (updated) async {
            Navigator.of(ctx).pop();
            await _complete(updated);
          },
          onRescan: () async {
            Navigator.of(ctx).pop();
            await _rescan();
          },
        );
      },
    );
  }

  Future<void> _complete(ScanResult result) async {
    widget.config.analyticsDelegate?.onResolveCalled(result);
    try {
      await widget.config.onAccountResolved(result);
    } catch (e, st) {
      widget.config.onError?.call(e, st);
    }
    if (mounted) Navigator.of(context).maybePop(result);
  }

  Future<void> _rescan() async {
    _sheetShown = false;
    await _orchestrator.reset();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hintRotation?.cancel();
    _pulse.dispose();
    _orchestrator.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.config.theme;

    return Scaffold(
      backgroundColor: theme.backgroundColor,
      body: StreamBuilder<ScanOrchestrationState>(
        stream: _orchestrator.states,
        initialData: _orchestrator.currentState,
        builder: (context, snapshot) {
          final state = snapshot.data ?? const ScanIdle();
          return Stack(
            fit: StackFit.expand,
            children: [
              _buildPreview(state, theme),
              _buildViewfinder(state, theme),
              _buildTopBar(context, theme, state),
              _buildHint(context, theme, state),
              if (widget.config.enableGalleryPicker)
                _buildGalleryButton(context, theme),
              if (state is ScanPermissionDenied)
                _buildPermissionDenied(context, theme),
              if (state is ScanFailed) _buildFailed(context, theme, state),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPreview(ScanOrchestrationState state, ScanToPayTheme theme) {
    CameraController? controller;
    if (state is ScanSearching) {
      controller = state.controller;
    } else if (state is ScanConfirming) {
      controller = state.controller;
    }
    if (controller == null || !controller.value.isInitialized) {
      return Container(color: Colors.black);
    }
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.previewSize?.height ?? 0,
        height: controller.value.previewSize?.width ?? 0,
        child: CameraPreview(controller),
      ),
    );
  }

  Widget _buildViewfinder(ScanOrchestrationState state, ScanToPayTheme theme) {
    final isLocked = state is ScanComplete;
    final accountFound = state is ScanConfirming || state is ScanComplete;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final viewState = ScanViewfinderState(
          isLocked: isLocked,
          accountFound: accountFound,
          pulseValue: _pulse.value,
          theme: theme,
        );
        final builder = theme.viewfinderBuilder;
        if (builder != null) return builder(context, viewState);
        return ScanViewfinder(state: viewState);
      },
    );
  }

  Widget _buildTopBar(
      BuildContext context, ScanToPayTheme theme, ScanOrchestrationState state) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.close_rounded, color: theme.primaryTextColor),
              onPressed: () {
                widget.config.analyticsDelegate?.onCancel();
                Navigator.of(context).maybePop();
              },
            ),
            Expanded(
              child: Center(
                child: Text(
                  theme.title,
                  style: theme.textStyle(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                _flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: theme.primaryTextColor,
              ),
              onPressed: () async {
                setState(() => _flashOn = !_flashOn);
                await _orchestrator.setFlash(_flashOn);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHint(
      BuildContext context, ScanToPayTheme theme, ScanOrchestrationState state) {
    final hints = widget.config.hintMessages;
    String text;
    Widget? progress;

    if (state is ScanConfirming) {
      text = 'Account detected — confirming…';
      progress = _ConfirmationDots(
        confirmCount: state.confirmCount,
        required: state.required,
        theme: theme,
      );
    } else if (state is ScanComplete) {
      text = 'Done';
    } else if (state is ScanPermissionDenied) {
      text = 'Camera permission required';
    } else if (state is ScanFailed) {
      text = 'Something went wrong';
    } else {
      text = hints.isEmpty ? '' : hints[_hintIndex];
    }

    return Positioned(
      left: 0,
      right: 0,
      bottom: 120,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (progress != null) ...[
            progress,
            const SizedBox(height: 12),
          ],
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            child: Text(
              text,
              key: ValueKey(text),
              textAlign: TextAlign.center,
              style: theme.textStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.primaryTextColor.withValues(alpha: 0.88),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGalleryButton(BuildContext context, ScanToPayTheme theme) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 36,
      child: Center(
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white.withValues(alpha: 0.12),
            foregroundColor: theme.primaryTextColor,
            padding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
            elevation: 0,
          ),
          onPressed: _orchestrator.pickFromGallery,
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: Text(
            'Scan from photo',
            style: theme.textStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionDenied(BuildContext context, ScanToPayTheme theme) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.85),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.videocam_off_outlined,
                    size: 42, color: theme.primaryTextColor),
                const SizedBox(height: 14),
                Text(
                  'Camera permission is required to scan',
                  textAlign: TextAlign.center,
                  style: theme.textStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFailed(
      BuildContext context, ScanToPayTheme theme, ScanFailed state) {
    return Positioned.fill(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.85),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline_rounded,
                    size: 42, color: theme.primaryTextColor),
                const SizedBox(height: 14),
                Text(
                  state.error.toString(),
                  textAlign: TextAlign.center,
                  style: theme.textStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfirmationDots extends StatelessWidget {
  const _ConfirmationDots({
    required this.confirmCount,
    required this.required,
    required this.theme,
  });

  final int confirmCount;
  final int required;
  final ScanToPayTheme theme;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(required, (i) {
        final active = i < confirmCount;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: 22,
          height: 4,
          decoration: BoxDecoration(
            color: active
                ? theme.accentColor
                : Colors.white.withValues(alpha: 0.25),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }
}
