import 'package:flutter/material.dart';

import '../config/scan_to_pay_theme.dart';

/// Render-time state passed to the default viewfinder and to any
/// host-supplied [ScanToPayTheme.viewfinderBuilder].
class ScanViewfinderState {
  const ScanViewfinderState({
    required this.isLocked,
    required this.accountFound,
    required this.pulseValue,
    required this.theme,
  });

  final bool isLocked;
  final bool accountFound;

  /// 0..1 value derived from the pulse animation controller.
  final double pulseValue;
  final ScanToPayTheme theme;
}

/// Default viewfinder widget: vignette + rounded-rect frame + corner
/// brackets + animated scan line + lock checkmark. Matches the
/// Blayzz_Pay / PremiumMobile look.
class ScanViewfinder extends StatelessWidget {
  const ScanViewfinder({
    super.key,
    required this.state,
    this.horizontalPadding = 28,
  });

  final ScanViewfinderState state;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context) {
    final theme = state.theme;
    final accent = state.isLocked || state.accountFound
        ? Colors.greenAccent
        : theme.accentColor;

    return IgnorePointer(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: Center(
          child: AspectRatio(
            aspectRatio: 3 / 2,
            child: CustomPaint(
              painter: _ViewfinderPainter(
                accent: accent,
                overlayColor: theme.overlayColor.withValues(
                  alpha: theme.overlayOpacity,
                ),
                cornerRadius: theme.cornerRadius,
                pulse: state.pulseValue,
                isLocked: state.isLocked,
                accountFound: state.accountFound,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter({
    required this.accent,
    required this.overlayColor,
    required this.cornerRadius,
    required this.pulse,
    required this.isLocked,
    required this.accountFound,
  });

  final Color accent;
  final Color overlayColor;
  final double cornerRadius;
  final double pulse;
  final bool isLocked;
  final bool accountFound;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final frame = Rect.fromCenter(
      center: rect.center,
      width: size.width,
      height: size.height,
    );
    final rrect = RRect.fromRectAndRadius(frame, Radius.circular(cornerRadius));

    final overlayPaint = Paint()..color = overlayColor;
    canvas.drawRect(rect, overlayPaint);
    canvas.saveLayer(rect, Paint());
    canvas.drawRect(rect, overlayPaint);
    final cutout = Paint()..blendMode = BlendMode.clear;
    canvas.drawRRect(rrect, cutout);
    canvas.restore();

    final strokePaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 + (pulse * 1.5);
    _drawCorners(canvas, frame, strokePaint);

    if (!isLocked) {
      final linePaint = Paint()
        ..color = accent.withValues(alpha: 0.75)
        ..strokeWidth = 2;
      final y = frame.top + frame.height * pulse;
      canvas.drawLine(
        Offset(frame.left + 16, y),
        Offset(frame.right - 16, y),
        linePaint,
      );
    } else {
      final checkPaint = Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      final center = frame.center;
      final path = Path()
        ..moveTo(center.dx - 16, center.dy)
        ..lineTo(center.dx - 4, center.dy + 14)
        ..lineTo(center.dx + 20, center.dy - 14);
      canvas.drawPath(path, checkPaint);
    }
  }

  void _drawCorners(Canvas canvas, Rect frame, Paint paint) {
    const armLength = 28.0;
    final points = <List<Offset>>[
      [
        Offset(frame.left, frame.top + armLength),
        Offset(frame.left, frame.top),
        Offset(frame.left + armLength, frame.top),
      ],
      [
        Offset(frame.right - armLength, frame.top),
        Offset(frame.right, frame.top),
        Offset(frame.right, frame.top + armLength),
      ],
      [
        Offset(frame.right, frame.bottom - armLength),
        Offset(frame.right, frame.bottom),
        Offset(frame.right - armLength, frame.bottom),
      ],
      [
        Offset(frame.left + armLength, frame.bottom),
        Offset(frame.left, frame.bottom),
        Offset(frame.left, frame.bottom - armLength),
      ],
    ];
    for (final corner in points) {
      final path = Path()..moveTo(corner[0].dx, corner[0].dy);
      for (var i = 1; i < corner.length; i++) {
        path.lineTo(corner[i].dx, corner[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ViewfinderPainter oldDelegate) =>
      oldDelegate.pulse != pulse ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.accountFound != accountFound ||
      oldDelegate.accent != accent;
}
