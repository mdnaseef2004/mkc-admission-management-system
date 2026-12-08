import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Soft iOS-inspired floating rounded card matching the visual reference board.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Gradient? gradient;
  final Color? color;
  final VoidCallback? onTap;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 22,
    this.gradient,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useLightShadow = MediaQuery.sizeOf(context).width >= 720;
    final bgColor = color ?? (isDark ? AppColors.darkSurface : AppColors.lightSurface);
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final decoration = BoxDecoration(
      color: gradient == null ? bgColor : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(borderRadius),
      border: gradient == null ? Border.all(color: borderColor, width: 1) : null,
    );

    final cardBody = Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(borderRadius),
      clipBehavior: onTap == null ? Clip.none : Clip.hardEdge,
      child: Ink(
        decoration: decoration,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(borderRadius),
                child: Padding(padding: padding, child: child),
              ),
      ),
    );

    return useLightShadow
        ? Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : AppColors.deepNavy)
                      .withValues(alpha: isDark ? 0.20 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: cardBody,
          )
        : cardBody;
  }
}
