import 'package:flutter/material.dart';
import '../theme/app_typography.dart';
import 'soft_card.dart';

class GradientKpiItem {
  final String title;
  final String value;
  final IconData icon;
  final Color iconColor;
  final List<Color> colors;
  final VoidCallback onTap;

  const GradientKpiItem({
    required this.title,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.colors,
    required this.onTap,
  });
}

/// Renders KPI cards in a `3x2` full-width rectangular grid on tablet/Windows (`>= 600px`)
/// and a `2x3` full-label compact grid on mobile (`< 600px`).
class ResponsiveKpiGrid extends StatelessWidget {
  final List<GradientKpiItem> items;

  const ResponsiveKpiGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final width = constraints.maxWidth;
        final crossAxisCount = screenWidth >= 600 ? 3 : 2;
        final spacing = screenWidth >= 900 ? 14.0 : 12.0;
        final tileWidth =
            ((width - spacing * (crossAxisCount - 1)) / crossAxisCount).floorToDouble();

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items
              .map((item) => GradientKpiCard(width: tileWidth, item: item))
              .toList(),
        );
      },
    );
  }
}

class GradientKpiCard extends StatelessWidget {
  final double width;
  final GradientKpiItem item;

  const GradientKpiCard({
    super.key,
    required this.width,
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final isCompact = width < 230;

    return SizedBox(
      width: width,
      child: SoftCard(
        onTap: item.onTap,
        borderRadius: 18,
        padding: EdgeInsets.zero,
        gradient: LinearGradient(
          colors: item.colors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        child: Stack(
          children: [
            Positioned(
              right: 10,
              bottom: -6,
              child: IgnorePointer(
                child: Icon(
                  item.icon,
                  size: isCompact ? 50 : 62,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
            ),
            if (isCompact)
              Padding(
                padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(item.icon, color: item.iconColor, size: 19),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.value,
                            style: AppTypography.bold(size: 22, color: Colors.white, height: 1.05),
                          ),
                        ),
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.title,
                      maxLines: 2,
                      style: AppTypography.semiBold(
                        size: 12.5,
                        color: Colors.white.withValues(alpha: 0.96),
                      ),
                    ),
                  ],
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.icon, color: item.iconColor, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            item.value,
                            style: AppTypography.bold(size: 25, color: Colors.white, height: 1.05),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.medium(
                              size: 12.5,
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Align(
                      alignment: Alignment.topRight,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
