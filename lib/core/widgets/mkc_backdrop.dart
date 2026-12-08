import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Airy soft-wave & dot-grid background matching the MKC Admission reference aesthetic.
class MkcBackdrop extends StatelessWidget {
  final Widget child;
  final Color accentColor;

  const MkcBackdrop({
    super.key,
    required this.child,
    this.accentColor = AppColors.royalBlue,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [AppColors.darkBackground, const Color(0xFF10192D)]
              : [const Color(0xFFF6F9FF), Colors.white, const Color(0xFFF4F8FF)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _WavesAndDotsPainter(
                    isDark: isDark,
                    accentColor: accentColor,
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _WavesAndDotsPainter extends CustomPainter {
  final bool isDark;
  final Color accentColor;

  _WavesAndDotsPainter({required this.isDark, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Top-left sweeping soft wave
    final topWavePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          accentColor.withValues(alpha: isDark ? 0.22 : 0.24),
          AppColors.skyBlue.withValues(alpha: isDark ? 0.08 : 0.08),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w * 0.45, h * 0.35));

    final topPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.28, 0)
      ..quadraticBezierTo(w * 0.16, h * 0.18, 0, h * 0.24)
      ..close();
    canvas.drawPath(topPath, topWavePaint);

    final topOuterPaint = Paint()
      ..color = AppColors.skyBlue.withValues(alpha: isDark ? 0.06 : 0.09);
    final topOuterPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.36, 0)
      ..quadraticBezierTo(w * 0.20, h * 0.25, 0, h * 0.33)
      ..close();
    canvas.drawPath(topOuterPath, topOuterPaint);

    // Bottom-right sweeping soft wave
    final bottomWavePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.skyBlue.withValues(alpha: isDark ? 0.10 : 0.14),
          accentColor.withValues(alpha: isDark ? 0.26 : 0.30),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(w * 0.55, h * 0.65, w * 0.45, h * 0.35));

    final bottomPath = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.68, h)
      ..quadraticBezierTo(w * 0.80, h * 0.78, w, h * 0.70)
      ..close();
    canvas.drawPath(bottomPath, bottomWavePaint);

    final bottomOuterPaint = Paint()
      ..color = AppColors.skyBlue.withValues(alpha: isDark ? 0.06 : 0.10);
    final bottomOuterPath = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.58, h)
      ..quadraticBezierTo(w * 0.75, h * 0.71, w, h * 0.60)
      ..close();
    canvas.drawPath(bottomOuterPath, bottomOuterPaint);

    // Top-right & bottom-left subtle dot grids
    final dotPaint = Paint()
      ..color = AppColors.skyBlue.withValues(alpha: isDark ? 0.25 : 0.45);

    _drawDotGrid(canvas, dotPaint, Offset(w - 84, 78), rows: 3, cols: 4, spacing: 14);
    _drawDotGrid(canvas, dotPaint, Offset(28, h - 68), rows: 3, cols: 4, spacing: 14);
  }

  void _drawDotGrid(
    Canvas canvas,
    Paint paint,
    Offset origin, {
    required int rows,
    required int cols,
    required double spacing,
  }) {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        canvas.drawCircle(
          Offset(origin.dx + c * spacing, origin.dy + r * spacing),
          2.2,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WavesAndDotsPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.accentColor != accentColor;
}
