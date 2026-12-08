import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/soft_card.dart';

/// Soft capsule-bar Intake Trend Chart matching the reference aesthetic
/// (Y-axis labels + subtle grid + Royal Blue active Daily|Monthly pill).
class MonthlyCapsuleChartCard extends StatefulWidget {
  final List<AdmissionRecord> records;
  final bool useAreaLineChart;
  final bool compact;

  const MonthlyCapsuleChartCard({
    super.key,
    required this.records,
    this.useAreaLineChart = false,
    this.compact = false,
  });

  @override
  State<MonthlyCapsuleChartCard> createState() => _MonthlyCapsuleChartCardState();
}

class _MonthlyCapsuleChartCardState extends State<MonthlyCapsuleChartCard> {
  bool _isDaily = true;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final toggleBg = isDark ? AppColors.darkInputFill : const Color(0xFFF1F5FB);
    final gridColor = (isDark ? AppColors.darkBorder : AppColors.lightBorder).withValues(alpha: 0.7);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final items = _isDaily
        ? List.generate(7, (i) {
            final day = today.subtract(Duration(days: 6 - i));
            final count = widget.records
                .where((r) =>
                    r.createdAt.year == day.year &&
                    r.createdAt.month == day.month &&
                    r.createdAt.day == day.day)
                .length;
            final label = i == 6 ? 'Today' : DateFormat('dd MMM').format(day);
            return (label: label, count: count);
          })
        : List.generate(6, (i) {
            final dt = DateTime(now.year, now.month - (5 - i), 1);
            final label = DateFormat('MMM').format(dt);
            final count = widget.records
                .where((r) => r.createdAt.year == dt.year && r.createdAt.month == dt.month)
                .length;
            return (label: label, count: count);
          });

    final rawMax = items.map((m) => m.count).reduce(math.max);
    final maxVal = math.max(2, rawMax);
    final midVal = (maxVal / 2).ceil();

    return SoftCard(
      padding: EdgeInsets.all(widget.compact ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.royalBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.royalBlue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isDaily ? 'Daily Admissions' : 'Monthly Admissions',
                      style: AppTypography.semiBold(size: 15.5, color: primaryText),
                    ),
                    Text(
                      _isDaily ? 'Last 7 days intake trend' : 'Last 6 months intake trend',
                      style: AppTypography.regular(size: 11.5, color: secondaryText),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: toggleBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TogglePill(
                      label: 'Daily',
                      selected: _isDaily,
                      onTap: () => setState(() => _isDaily = true),
                    ),
                    _TogglePill(
                      label: 'Monthly',
                      selected: !_isDaily,
                      onTap: () => setState(() => _isDaily = false),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: widget.compact ? 10 : 18),
          SizedBox(
            height: widget.compact ? 116 : 146,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Y-axis scale (max, mid, 0)
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 24, right: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('$maxVal', style: AppTypography.medium(size: 10.5, color: secondaryText)),
                      Text('$midVal', style: AppTypography.medium(size: 10.5, color: secondaryText)),
                      Text('0', style: AppTypography.medium(size: 10.5, color: secondaryText)),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      // Subtle horizontal reference grid lines
                      Positioned.fill(
                        top: 20,
                        bottom: 24,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Divider(height: 1, thickness: 1, color: gridColor),
                            Divider(height: 1, thickness: 1, color: gridColor),
                            Divider(height: 1, thickness: 1, color: gridColor),
                          ],
                        ),
                      ),
                      if (widget.useAreaLineChart)
                        _AreaLineTrendPlot(
                          items: items,
                          maxVal: maxVal,
                          primaryText: primaryText,
                          secondaryText: secondaryText,
                        )
                      else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: items.map((m) {
                            final frac = m.count == 0
                                ? 0.42
                                : (m.count / maxVal).clamp(0.32, 1.0);
                            return Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    '${m.count}',
                                    style: AppTypography.semiBold(size: 11, color: primaryText),
                                  ),
                                  const SizedBox(height: 4),
                                  SizedBox(
                                    height: 94,
                                    child: Align(
                                      alignment: Alignment.bottomCenter,
                                      child: FractionallySizedBox(
                                        heightFactor: frac,
                                        child: Container(
                                          width: 18,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: m.count == 0
                                                  ? [
                                                      const Color(0xFFE2E8F0),
                                                      const Color(0xFFCBD5E1).withValues(alpha: 0.7),
                                                    ]
                                                  : const [Color(0xFF4F8BFF), AppColors.royalBlue],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            ),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 2),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        m.label,
                                        maxLines: 1,
                                        style: AppTypography.medium(
                                          size: 10.5,
                                          color: secondaryText,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaLineTrendPlot extends StatelessWidget {
  final List<({String label, int count})> items;
  final int maxVal;
  final Color primaryText;
  final Color secondaryText;

  const _AreaLineTrendPlot({
    required this.items,
    required this.maxVal,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 4),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final latest = items.isNotEmpty ? items.last : (label: 'Today', count: 0);
                final n = items.length;
                final lastX = n <= 1 ? constraints.maxWidth / 2 : constraints.maxWidth * (n - 0.5) / n;
                final lastRatio = (latest.count / maxVal).clamp(0.08, 1.0);
                final pointY = constraints.maxHeight * (1 - lastRatio);

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _AreaLinePainter(items: items, maxVal: maxVal),
                        ),
                      ),
                    ),
                    // Highlighted Royal Blue pin badge on the latest point ("Today")
                    Positioned(
                      left: (lastX - 13).clamp(0.0, math.max(0.0, constraints.maxWidth - 26)),
                      top: (pointY - 32).clamp(-6.0, math.max(0.0, constraints.maxHeight - 28)),
                      child: Container(
                        width: 26,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.royalBlue,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            topRight: Radius.circular(12),
                            bottomLeft: Radius.circular(12),
                            bottomRight: Radius.circular(3),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.royalBlue.withValues(alpha: 0.35),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Text(
                          '${latest.count}',
                          style: AppTypography.bold(size: 11, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
        SizedBox(
          height: 20,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        items[i].label,
                        maxLines: 1,
                        style: i == items.length - 1
                            ? AppTypography.bold(size: 11, color: AppColors.royalBlue)
                            : AppTypography.medium(size: 10.5, color: secondaryText),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AreaLinePainter extends CustomPainter {
  final List<({String label, int count})> items;
  final int maxVal;

  _AreaLinePainter({required this.items, required this.maxVal});

  @override
  void paint(Canvas canvas, Size size) {
    if (items.isEmpty) return;
    final n = items.length;
    final points = <Offset>[];
    for (var i = 0; i < n; i++) {
      final x = n <= 1 ? size.width / 2 : size.width * (i + 0.5) / n;
      final ratio = items[i].count == 0 ? 0.14 : (items[i].count / maxVal).clamp(0.18, 1.0);
      final y = size.height * (1 - ratio);
      points.add(Offset(x, y));
    }

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final p0 = points[i];
      final p1 = points[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    final areaPath = Path.from(linePath)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.royalBlue.withValues(alpha: 0.22),
          AppColors.skyBlue.withValues(alpha: 0.02),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawPath(areaPath, fillPaint);

    final strokePaint = Paint()
      ..color = AppColors.royalBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(linePath, strokePaint);

    // Subtle vertical highlight line under latest point
    final last = points.last;
    canvas.drawLine(
      last,
      Offset(last.dx, size.height),
      Paint()
        ..color = AppColors.royalBlue.withValues(alpha: 0.25)
        ..strokeWidth = 1.4,
    );

    final fillDot = Paint()..color = AppColors.royalBlue;
    final ringDot = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (var i = 0; i < points.length; i++) {
      final pt = points[i];
      final isLast = i == points.length - 1;
      canvas.drawCircle(pt, isLast ? 5.2 : 3.6, fillDot);
      canvas.drawCircle(pt, isLast ? 5.2 : 3.6, ringDot);
    }
  }

  @override
  bool shouldRepaint(covariant _AreaLinePainter oldDelegate) =>
      oldDelegate.items != items || oldDelegate.maxVal != maxVal;
}

class _TogglePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.royalBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: AppTypography.semiBold(
            size: 11.5,
            color: selected
                ? Colors.white
                : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
          ),
        ),
      ),
    );
  }
}

/// Side-by-side Donut + Legend Status Mix card matching the reference layout.
class StatusDonutChartCard extends StatelessWidget {
  final int completed;
  final int processing;
  final int denied;
  final bool compact;

  const StatusDonutChartCard({
    super.key,
    required this.completed,
    required this.processing,
    required this.denied,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final total = math.max(1, completed + processing + denied);
    final conversionPct = ((completed / total) * 100).round();

    return SoftCard(
      padding: EdgeInsets.all(compact ? 14 : 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.royalBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.pie_chart_rounded,
                  color: AppColors.royalBlue,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admission Status Mix',
                      style: AppTypography.semiBold(size: 15.5, color: primaryText),
                    ),
                    Text(
                      'Distribution across active records',
                      style: AppTypography.regular(size: 11.5, color: secondaryText),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 10 : 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final donutSize = compact
                  ? (constraints.maxWidth < 340 ? 104.0 : 116.0)
                  : (constraints.maxWidth < 340 ? 112.0 : 132.0);
              final gap = constraints.maxWidth < 340 ? 14.0 : 18.0;
              return Row(
                children: [
                  SizedBox(
                    width: donutSize,
                    height: donutSize,
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _GappedDonutPainter(
                          completed: completed,
                          processing: processing,
                          denied: denied,
                        ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$conversionPct%',
                                  style: AppTypography.bold(
                                    size: donutSize < 120 ? 17 : 21,
                                    color: primaryText,
                                  ),
                                ),
                                Text(
                                  'Completed',
                                  style: AppTypography.medium(
                                    size: compact ? 9.5 : 10.5,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _LegendRow(
                          label: 'Completed',
                          count: completed,
                          total: total,
                          color: AppColors.statusCompleted,
                        ),
                        const SizedBox(height: 12),
                        _LegendRow(
                          label: 'Processing',
                          count: processing,
                          total: total,
                          color: AppColors.statusProcessing,
                        ),
                        const SizedBox(height: 12),
                        _LegendRow(
                          label: 'Denied',
                          count: denied,
                          total: total,
                          color: AppColors.statusDenied,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _LegendRow({
    required this.label,
    required this.count,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final pct = ((count / total) * 100).round();

    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(label, style: AppTypography.medium(size: 12.5, color: secondaryText)),
        ),
        Text(
          '$count ($pct%)',
          style: AppTypography.semiBold(size: 12.5, color: primaryText),
        ),
      ],
    );
  }
}

class _GappedDonutPainter extends CustomPainter {
  final int completed;
  final int processing;
  final int denied;

  _GappedDonutPainter({
    required this.completed,
    required this.processing,
    required this.denied,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = completed + processing + denied;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width / 2 - 12,
    );
    const stroke = 18.0;

    if (total == 0) {
      final bg = Paint()
        ..color = Colors.grey.withValues(alpha: 0.2)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke;
      canvas.drawArc(rect, 0, math.pi * 2, false, bg);
      return;
    }

    final segments = [
      (count: completed, color: AppColors.statusCompleted),
      (count: processing, color: AppColors.statusProcessing),
      (count: denied, color: AppColors.statusDenied),
    ].where((s) => s.count > 0).toList();

    final gap = segments.length > 1 ? 0.14 : 0.0;
    final available = math.pi * 2 - (gap * segments.length);
    var startAngle = -math.pi / 2;

    for (final seg in segments) {
      final sweep = (seg.count / total) * available;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, sweep, false, paint);
      startAngle += sweep + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _GappedDonutPainter old) =>
      old.completed != completed || old.processing != processing || old.denied != denied;
}
