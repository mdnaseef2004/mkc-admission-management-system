import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'soft_card.dart';

/// Responsive glossy pastel KPI tile with wave backdrop that switches between
/// a wide horizontal layout and a stacked compact phone layout with full-text scaling.
class PastelWaveKpiCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;
  final Color accentColor;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const PastelWaveKpiCard({
    super.key,
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppColors.deepNavy;
    final secondaryText =
        isDark ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF334155);

    return SizedBox(
      width: width,
      child: SoftCard(
        onTap: onTap,
        borderRadius: 18,
        padding: EdgeInsets.zero,
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _PastelCardWavePainter(color: accentColor),
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 200;
                final arrowChip = Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: (isDark ? Colors.white : AppColors.deepNavy)
                        .withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: primaryText.withValues(alpha: 0.72),
                  ),
                );
                Widget iconCircle(double size) => Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: accentColor.withValues(alpha: 0.22),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        color: Colors.white,
                        size: size * 0.48,
                      ),
                    );

                if (isCompact) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [iconCircle(36), arrowChip],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          value,
                          style: AppTypography.bold(
                            size: 22,
                            color: primaryText,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            maxLines: 1,
                            style: AppTypography.medium(
                              size: 12,
                              color: secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 18,
                  ),
                  child: Row(
                    children: [
                      iconCircle(44),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              value,
                              style: AppTypography.bold(
                                size: 23,
                                color: primaryText,
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                title,
                                maxLines: 1,
                                style: AppTypography.medium(
                                  size: 12.5,
                                  color: secondaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      arrowChip,
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PastelCardWavePainter extends CustomPainter {
  final Color color;

  _PastelCardWavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width * 0.45, 0)
      ..quadraticBezierTo(
        size.width * 0.7,
        size.height * 0.55,
        size.width,
        size.height * 0.32,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(size.width * 0.25, size.height)
      ..quadraticBezierTo(
        size.width * 0.55,
        size.height * 0.5,
        size.width * 0.45,
        0,
      )
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant _PastelCardWavePainter oldDelegate) =>
      oldDelegate.color != color;
}
