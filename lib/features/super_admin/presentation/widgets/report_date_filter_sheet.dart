import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

enum ReportDateFilterPreset {
  all('All'),
  today('Today'),
  yesterday('Yesterday'),
  fromToDate('From Date - To Date'),
  thisWeek('This Week'),
  thisMonth('This Month'),
  selectMonth('Select Month');

  final String label;
  const ReportDateFilterPreset(this.label);
}

class ReportDateFilter {
  final ReportDateFilterPreset preset;
  final DateTime? fromDate;
  final DateTime? toDate;
  final int? selectedMonth;
  final int? selectedYear;

  const ReportDateFilter({
    this.preset = ReportDateFilterPreset.all,
    this.fromDate,
    this.toDate,
    this.selectedMonth,
    this.selectedYear,
  });

  bool get isActive => preset != ReportDateFilterPreset.all;

  String get chipLabel {
    final now = DateTime.now();
    switch (preset) {
      case ReportDateFilterPreset.all:
        return 'Filter';
      case ReportDateFilterPreset.today:
        return 'Filter: Today';
      case ReportDateFilterPreset.yesterday:
        return 'Filter: Yesterday';
      case ReportDateFilterPreset.thisWeek:
        return 'Filter: This Week';
      case ReportDateFilterPreset.thisMonth:
        return 'Filter: This Month';
      case ReportDateFilterPreset.selectMonth:
        final month = selectedMonth ?? now.month;
        final year = selectedYear ?? now.year;
        return 'Filter: ${DateFormat('MMM yyyy').format(DateTime(year, month))}';
      case ReportDateFilterPreset.fromToDate:
        final from = fromDate ?? now;
        final to = toDate ?? now;
        return 'Filter: ${DateFormat('dd MMM').format(from)} - ${DateFormat('dd MMM').format(to)}';
    }
  }

  bool matches(DateTime createdAt, {DateTime? referenceNow}) {
    final now = referenceNow ?? DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    switch (preset) {
      case ReportDateFilterPreset.all:
        return true;
      case ReportDateFilterPreset.today:
        return !createdAt.isBefore(todayStart) && !createdAt.isAfter(todayEnd);
      case ReportDateFilterPreset.yesterday:
        final yStart = todayStart.subtract(const Duration(days: 1));
        final yEnd = todayStart.subtract(const Duration(milliseconds: 1));
        return !createdAt.isBefore(yStart) && !createdAt.isAfter(yEnd);
      case ReportDateFilterPreset.thisWeek:
        final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));
        return !createdAt.isBefore(weekStart) && !createdAt.isAfter(todayEnd);
      case ReportDateFilterPreset.thisMonth:
        return createdAt.year == now.year && createdAt.month == now.month;
      case ReportDateFilterPreset.selectMonth:
        final targetMonth = selectedMonth ?? now.month;
        final targetYear = selectedYear ?? now.year;
        return createdAt.year == targetYear && createdAt.month == targetMonth;
      case ReportDateFilterPreset.fromToDate:
        if (fromDate == null || toDate == null) return true;
        final rawStart = DateTime(
          fromDate!.year,
          fromDate!.month,
          fromDate!.day,
        );
        final rawEnd = DateTime(
          toDate!.year,
          toDate!.month,
          toDate!.day,
          23,
          59,
          59,
          999,
        );
        final start = rawStart.isAfter(rawEnd)
            ? DateTime(toDate!.year, toDate!.month, toDate!.day)
            : rawStart;
        final end = rawStart.isAfter(rawEnd)
            ? DateTime(
                fromDate!.year,
                fromDate!.month,
                fromDate!.day,
                23,
                59,
                59,
                999,
              )
            : rawEnd;
        return !createdAt.isBefore(start) && !createdAt.isAfter(end);
    }
  }

  List<AdmissionRecord> applyTo(
    List<AdmissionRecord> source, {
    DateTime? referenceNow,
  }) {
    if (!isActive) return source;
    return source
        .where((r) => matches(r.createdAt, referenceNow: referenceNow))
        .toList();
  }
}

Future<void> showReportDateFilterSheet(
  BuildContext context, {
  required String title,
  required ReportDateFilter current,
  required ValueChanged<ReportDateFilter> onApply,
}) {
  final now = DateTime.now();
  var tempPreset = current.preset;
  var tempFrom = current.fromDate ?? now.subtract(const Duration(days: 7));
  var tempTo = current.toDate ?? now;
  var tempMonth = current.selectedMonth ?? now.month;
  var tempYear = current.selectedYear ?? now.year;

  final years = [now.year - 2, now.year - 1, now.year, now.year + 1];

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final primaryText = AppColors.deepNavy;
        final secondaryText = AppColors.lightTextSecondary;

        return SafeArea(
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    style: AppTypography.bold(size: 18, color: primaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select a date range for this report export.',
                    style: AppTypography.regular(size: 12.5, color: secondaryText),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ReportDateFilterPreset.values.map((preset) {
                      final selected = tempPreset == preset;
                      return ChoiceChip(
                        label: Text(preset.label),
                        selected: selected,
                        selectedColor: AppColors.royalBlue.withValues(alpha: 0.14),
                        labelStyle: AppTypography.medium(
                          size: 12.5,
                          color: selected ? AppColors.royalBlue : primaryText,
                        ),
                        onSelected: (_) => setSheetState(() => tempPreset = preset),
                      );
                    }).toList(),
                  ),
                  if (tempPreset == ReportDateFilterPreset.fromToDate) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: tempFrom,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(now.year + 2),
                              );
                              if (picked != null) {
                                setSheetState(() => tempFrom = picked);
                              }
                            },
                            icon: const Icon(Icons.date_range_rounded, size: 16),
                            label: Text(
                              'From: ${DateFormat('dd MMM yyyy').format(tempFrom)}',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: tempTo,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(now.year + 2),
                              );
                              if (picked != null) {
                                setSheetState(() => tempTo = picked);
                              }
                            },
                            icon: const Icon(Icons.event_rounded, size: 16),
                            label: Text(
                              'To: ${DateFormat('dd MMM yyyy').format(tempTo)}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (tempPreset == ReportDateFilterPreset.selectMonth) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<int>(
                            initialValue: tempMonth,
                            decoration: const InputDecoration(
                              labelText: 'Month',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: List.generate(12, (i) {
                              final m = i + 1;
                              return DropdownMenuItem<int>(
                                value: m,
                                child: Text(
                                  DateFormat('MMMM').format(DateTime(now.year, m)),
                                ),
                              );
                            }),
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => tempMonth = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<int>(
                            initialValue: tempYear,
                            decoration: const InputDecoration(
                              labelText: 'Year',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: years
                                .map(
                                  (y) => DropdownMenuItem<int>(
                                    value: y,
                                    child: Text('$y'),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => tempYear = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            onApply(const ReportDateFilter());
                            Navigator.pop(ctx);
                          },
                          child: const Text('Reset'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          onPressed: () {
                            onApply(
                              ReportDateFilter(
                                preset: tempPreset,
                                fromDate: tempFrom,
                                toDate: tempTo,
                                selectedMonth: tempMonth,
                                selectedYear: tempYear,
                              ),
                            );
                            Navigator.pop(ctx);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.royalBlue,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Apply Filter'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}

/// Outlined date-filter trigger button displaying the active [ReportDateFilter].
class ReportDateFilterButton extends StatelessWidget {
  final Key buttonKey;
  final ReportDateFilter filter;
  final Color accentColor;
  final Color? backgroundColor;
  final VoidCallback onTap;

  const ReportDateFilterButton({
    super.key,
    required this.buttonKey,
    required this.filter,
    required this.accentColor,
    this.backgroundColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = filter.isActive;
    final secondaryText = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    final borderColor = active
        ? accentColor
        : accentColor.withValues(alpha: 0.35);

    return OutlinedButton.icon(
      key: buttonKey,
      onPressed: onTap,
      icon: Icon(
        active ? Icons.filter_alt_rounded : Icons.tune_rounded,
        size: 16,
      ),
      label: Text(filter.chipLabel),
      style: OutlinedButton.styleFrom(
        foregroundColor: active ? accentColor : secondaryText,
        backgroundColor: active
            ? accentColor.withValues(alpha: 0.08)
            : (backgroundColor ?? Colors.white),
        side: BorderSide(color: borderColor),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
