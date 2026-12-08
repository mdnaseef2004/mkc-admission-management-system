import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Official MKC Admission logo lockup (emblem | MKC ADMISSION + gateway to success).
class MkcLogo extends StatelessWidget {
  final double crestSize;
  final bool showWordmark;
  final bool centered;
  final bool lightText;
  final bool lockup;

  const MkcLogo({
    super.key,
    this.crestSize = 68,
    this.showWordmark = true,
    this.centered = false,
    this.lightText = false,
    this.lockup = false,
  });

  /// Renders the crisp transparent graduation-cap + colourful ribbon emblem.
  Widget _buildEmblem(bool isDark, double size) {
    final asset = size <= 64
        ? 'assets/images/admission_emblem_sm.png'
        : 'assets/images/admission_emblem.png';

    final img = Image.asset(
      asset,
      height: size,
      fit: BoxFit.contain,
      isAntiAlias: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.school_rounded,
        color: AppColors.royalBlue,
        size: size * 0.72,
      ),
    );

    if (!isDark) {
      return img;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: img,
    );
  }

  /// Renders the full square official logo neatly clipped for large displays.
  Widget _buildFullBadge(bool isDark, double size) {
    final radius = size * 0.22;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepNavy.withValues(alpha: isDark ? 0.35 : 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Transform.scale(
          scale: 1.05,
          child: Image.asset(
            'assets/images/admission_logo.png',
            fit: BoxFit.cover,
            cacheWidth: (size * 2).round(),
            isAntiAlias: true,
            filterQuality: FilterQuality.medium,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.school_rounded,
              color: AppColors.royalBlue,
              size: size * 0.5,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = lightText
        ? Colors.white
        : (isDark ? AppColors.darkTextPrimary : AppColors.deepNavy);
    final subtitleColor = lightText
        ? Colors.white.withValues(alpha: 0.85)
        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary);

    // Reference horizontal lockup: [Emblem] | MKC ADMISSION / gateway to success
    if (lockup) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildEmblem(isDark, crestSize),
            Container(
              width: 1.4,
              height: crestSize * 0.72,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              color: (isDark ? Colors.white : AppColors.deepNavy).withValues(alpha: 0.45),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'MKC ADMISSION',
                  style: AppTypography.extraBold(
                    size: crestSize * 0.31,
                    color: titleColor,
                  ).copyWith(letterSpacing: 0.3),
                ),
                Text(
                  'gateway to success',
                  style: AppTypography.regular(
                    size: crestSize * 0.23,
                    color: titleColor.withValues(alpha: 0.82),
                  ).copyWith(
                    fontStyle: FontStyle.italic,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (!showWordmark) {
      return _buildEmblem(isDark, crestSize);
    }

    if (centered) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildFullBadge(isDark, crestSize),
          const SizedBox(height: 14),
          Text(
            'MARKAZ KNOWLEDGE CITY',
            textAlign: TextAlign.center,
            style: AppTypography.bold(size: 13.5, color: subtitleColor).copyWith(
              letterSpacing: 1.6,
            ),
          ),
        ],
      );
    }

    // Crisp AppBar horizontal brand: clean transparent emblem + MKC ADMISSION / Markaz Knowledge City
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildEmblem(isDark, crestSize),
          Container(
            width: 1.2,
            height: crestSize * 0.68,
            margin: const EdgeInsets.symmetric(horizontal: 11),
            color: (isDark ? Colors.white : AppColors.deepNavy).withValues(alpha: 0.25),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'MKC ADMISSION',
                style: AppTypography.bold(size: 16, color: titleColor),
              ),
              Text(
                'Markaz Knowledge City',
                style: AppTypography.medium(size: 11.5, color: subtitleColor),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
