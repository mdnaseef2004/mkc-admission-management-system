import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../admission_admin/presentation/admission_detail_screen.dart';
import '../../admission_admin/presentation/widgets/download_sheet.dart';
import '../../super_admin/presentation/widgets/report_date_filter_sheet.dart';

/// Institution-scoped Reports & Export view matching the `Reports` rail tab.
class InstitutionReportsScreen extends ConsumerStatefulWidget {
  final void Function({AdmissionStatus? status, DateFilterPreset datePreset})?
      onOpenApplications;

  const InstitutionReportsScreen({
    super.key,
    this.onOpenApplications,
  });

  @override
  ConsumerState<InstitutionReportsScreen> createState() =>
      _InstitutionReportsScreenState();
}

class _InstitutionReportsScreenState
    extends ConsumerState<InstitutionReportsScreen> {
  String? _selectedCourseId;
  ReportDateFilter _reportFilter = const ReportDateFilter();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fallbackInst =
        state.institutions.isNotEmpty ? state.institutions.first : null;
    final instId = session?.institution?.id ?? fallbackInst?.id ?? '';
    final instName =
        session?.institution?.name ?? fallbackInst?.name ?? 'Institution';
    final instCode =
        session?.institution?.shortCode ?? fallbackInst?.shortCode ?? 'MKC';
    final instRecords = state
        .recordsVisibleTo(AdminRole.institutionAdmin)
        .where((r) => r.institutionId == instId)
        .toList();
    final filteredRecords = _reportFilter.applyTo(instRecords);
    final instCourses = state.coursesForInstitution(instId);

    final effectiveCourseId =
        instCourses.any((c) => c.id == _selectedCourseId) ? _selectedCourseId : null;
    final visibleCourses = effectiveCourseId == null
        ? instCourses
        : instCourses.where((c) => c.id == effectiveCourseId).toList();

    final completed = filteredRecords
        .where((r) => r.status == AdmissionStatus.completed)
        .length;
    final processing = filteredRecords
        .where((r) => r.status == AdmissionStatus.processing)
        .length;
    final denied =
        filteredRecords.where((r) => r.status == AdmissionStatus.denied).length;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [AppColors.darkBackground, AppColors.darkBackground]
              : const [Color(0xFFF3F8FF), Color(0xFFF6F9FE), Color(0xFFEEF4FF)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ReportsHeroBanner(
              instCode: instCode,
              instName: instName,
              filter: _reportFilter,
              onFilterTap: () => showReportDateFilterSheet(
                context,
                title: 'Filter $instCode Report Export',
                current: _reportFilter,
                onApply: (next) => setState(() => _reportFilter = next),
              ),
              onExportTap: () => showDownloadSheet(
                context,
                records: filteredRecords,
                downloadedBy: session?.displayName ?? instName,
                scopeInstitutionName: instName,
                customSubtitle: _reportFilter.isActive
                    ? 'Export $instName filtered records (${filteredRecords.length} matching ${_reportFilter.chipLabel.replaceFirst('Filter: ', '')}).'
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            _CourseBreakdownCard(
              instCode: instCode,
              courses: instCourses,
              visibleCourses: visibleCourses,
              selectedCourseId: effectiveCourseId,
              records: filteredRecords,
              onCourseChanged: (val) => setState(() => _selectedCourseId = val),
              onViewCourseDetails: (course, matched) => _showCourseDetailsSheet(
                context: context,
                course: course,
                records: matched,
                downloadedBy: session?.displayName ?? instName,
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width >= 980 ? 4 : 2;
                const spacing = 14.0;
                final tileWidth =
                    ((width - spacing * (crossAxisCount - 1)) / crossAxisCount)
                        .floorToDouble();

                final kpiCards = [
                  _ReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Total Enquiries',
                    value: '${filteredRecords.length}',
                    icon: Icons.groups_rounded,
                    colors: const [Color(0xFF3B82F6), Color(0xFF1D5BFF)],
                    onTap: widget.onOpenApplications == null
                        ? null
                        : () => widget.onOpenApplications!(
                              status: null,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                  _ReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Completed',
                    value: '$completed',
                    icon: Icons.check_rounded,
                    colors: const [Color(0xFF34D399), Color(0xFF10B981)],
                    onTap: widget.onOpenApplications == null
                        ? null
                        : () => widget.onOpenApplications!(
                              status: AdmissionStatus.completed,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                  _ReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Pending Review',
                    value: '$processing',
                    icon: Icons.star_rounded,
                    colors: const [Color(0xFFFCD34D), Color(0xFFF59E0B)],
                    onTap: widget.onOpenApplications == null
                        ? null
                        : () => widget.onOpenApplications!(
                              status: AdmissionStatus.processing,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                  _ReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Denied',
                    value: '$denied',
                    icon: Icons.close_rounded,
                    colors: const [Color(0xFFFF8FA3), Color(0xFFF43F5E)],
                    onTap: widget.onOpenApplications == null
                        ? null
                        : () => widget.onOpenApplications!(
                              status: AdmissionStatus.denied,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                ];

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: kpiCards,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCourseDetailsSheet({
    required BuildContext context,
    required CourseItem course,
    required List<AdmissionRecord> records,
    required String downloadedBy,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: secondaryText.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            course.name,
                            style: AppTypography.bold(size: 18, color: primaryText),
                          ),
                          Text(
                            '${course.category.label} • ${course.code} • ${records.length} applications',
                            style: AppTypography.regular(
                              size: 12.5,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (records.isNotEmpty)
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          showDownloadSheet(
                            context,
                            records: records,
                            downloadedBy: downloadedBy,
                          );
                        },
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('Export'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (records.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'No admission applications have been submitted for ${course.name} yet.',
                      style: AppTypography.regular(size: 13, color: secondaryText),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: records.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final rec = records[idx];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          tileColor: isDark
                              ? AppColors.darkInputFill
                              : const Color(0xFFF6F9FE),
                          title: Text(
                            '${rec.studentName} (${rec.admissionId})',
                            style: AppTypography.semiBold(
                              size: 13.5,
                              color: primaryText,
                            ),
                          ),
                          subtitle: Text(
                            '${rec.place} • ${DateFormat('dd MMM yyyy').format(rec.createdAt)}',
                            style: AppTypography.regular(
                              size: 12,
                              color: secondaryText,
                            ),
                          ),
                          trailing: StatusBadge(status: rec.status),
                          onTap: () {
                            Navigator.pop(sheetCtx);
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AdmissionDetailScreen(
                                  admissionId: rec.admissionId,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReportsHeroBanner extends StatelessWidget {
  final String instCode;
  final String instName;
  final ReportDateFilter filter;
  final VoidCallback onFilterTap;
  final VoidCallback onExportTap;

  const _ReportsHeroBanner({
    required this.instCode,
    required this.instName,
    required this.filter,
    required this.onFilterTap,
    required this.onExportTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final width = MediaQuery.sizeOf(context).width;
    final showCampusArt = width >= 640;

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: isDark ? AppColors.darkSurface : Colors.white,
          boxShadow: [
            BoxShadow(
              color: AppColors.deepNavy.withValues(alpha: isDark ? 0.2 : 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              if (showCampusArt)
                Positioned.fill(
                  child: Row(
                    children: [
                      const Spacer(flex: 42),
                      Expanded(
                        flex: 58,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/reports_education_banner.jpg',
                              fit: BoxFit.cover,
                              cacheHeight: 280,
                              color: Colors.white.withValues(
                                alpha: isDark ? 0.24 : 0.92,
                              ),
                              colorBlendMode: BlendMode.modulate,
                              alignment: Alignment.bottomRight,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    isDark
                                        ? AppColors.darkSurface
                                        : Colors.white,
                                    (isDark
                                            ? AppColors.darkSurface
                                            : Colors.white)
                                        .withValues(alpha: 0.0),
                                  ],
                                  stops: const [0.0, 0.36],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _HeroLeftAccentPainter(isDark: isDark)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final identityRow = Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? AppColors.royalBlue
                                  : const Color(0xFFE0ECFF))
                              .withValues(alpha: isDark ? 0.22 : 0.72),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 32,
                          color: Color(0xFF173A7A),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$instCode Admission Reports',
                              style: AppTypography.bold(
                                size: width < 560 ? 19 : 22,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Export $instName admission records in Excel, PDF, CSV, or Google Sheets.',
                              style: AppTypography.regular(
                                size: 13,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );

                  final exportBtn = DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2584FF), Color(0xFF0E5AE8)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.royalBlue.withValues(alpha: 0.34),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: FilledButton.icon(
                      onPressed: onExportTap,
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Export All Records',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.arrow_forward_rounded, size: 15),
                        ],
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  );

                  final actions = Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ReportDateFilterButton(
                        buttonKey: const Key('institution_reports_filter'),
                        filter: filter,
                        accentColor: AppColors.royalBlue,
                        backgroundColor: isDark
                            ? AppColors.darkSurface
                            : Colors.white.withValues(alpha: 0.94),
                        onTap: onFilterTap,
                      ),
                      exportBtn,
                    ],
                  );

                  if (constraints.maxWidth >= 740) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(child: identityRow),
                        const SizedBox(width: 20),
                        actions,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      identityRow,
                      const SizedBox(height: 14),
                      actions,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _CourseBreakdownCard extends StatelessWidget {
  final String instCode;
  final List<CourseItem> courses;
  final List<CourseItem> visibleCourses;
  final String? selectedCourseId;
  final List<AdmissionRecord> records;
  final ValueChanged<String?> onCourseChanged;
  final void Function(CourseItem course, List<AdmissionRecord> matched)
      onViewCourseDetails;

  const _CourseBreakdownCard({
    required this.instCode,
    required this.courses,
    required this.visibleCourses,
    required this.selectedCourseId,
    required this.records,
    required this.onCourseChanged,
    required this.onViewCourseDetails,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE3ECF8);

    return SoftCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final titleRow = Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF4F46E5), Color(0xFF2563EB)],
                      ),
                    ),
                    child: const Icon(
                      Icons.grid_view_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Course-Wise Application Breakdown',
                          style: AppTypography.bold(size: 16, color: primaryText),
                        ),
                        Text(
                          'Detailed report for each course',
                          style: AppTypography.regular(
                            size: 12,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );

              final dropdown = courses.isEmpty
                  ? const SizedBox.shrink()
                  : Container(
                      height: 38,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkInputFill : Colors.white,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(color: borderColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String?>(
                          value: selectedCourseId,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: secondaryText,
                          ),
                          style: AppTypography.medium(
                            size: 12.5,
                            color: primaryText,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('All Courses'),
                            ),
                            ...courses.map(
                              (c) => DropdownMenuItem<String?>(
                                value: c.id,
                                child: Text(c.code),
                              ),
                            ),
                          ],
                          onChanged: onCourseChanged,
                        ),
                      ),
                    );

              if (constraints.maxWidth >= 540) {
                return Row(
                  children: [
                    Expanded(child: titleRow),
                    if (courses.isNotEmpty) ...[
                      const SizedBox(width: 12),
                      dropdown,
                    ],
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleRow,
                  if (courses.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    dropdown,
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          if (visibleCourses.isEmpty)
            Text(
              'No courses registered yet for $instCode.',
              style: AppTypography.regular(size: 13, color: secondaryText),
            )
          else
            ...visibleCourses.map((course) {
              final matched =
                  records.where((r) => r.courseName == course.name).toList();
              return _CourseBreakdownRow(
                course: course,
                matched: matched,
                onViewDetails: () => onViewCourseDetails(course, matched),
              );
            }),
        ],
      ),
    );
  }
}

class _CourseBreakdownRow extends StatelessWidget {
  final CourseItem course;
  final List<AdmissionRecord> matched;
  final VoidCallback onViewDetails;

  const _CourseBreakdownRow({
    required this.course,
    required this.matched,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE7EFFA);

    final cDone =
        matched.where((r) => r.status == AdmissionStatus.completed).length;
    final cProc =
        matched.where((r) => r.status == AdmissionStatus.processing).length;
    final visual = _courseVisual(course);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wideRow = constraints.maxWidth >= 700;
        final courseIdentity = Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark
                    ? visual.fg.withValues(alpha: 0.16)
                    : visual.bg,
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(visual.icon, color: visual.fg, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.name,
                    style: AppTypography.semiBold(size: 14, color: primaryText),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${course.category.label} • ${course.code}',
                    style: AppTypography.regular(
                      size: 12,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

        final totalChip = _CourseMetricChip(
          icon: Icons.person_rounded,
          color: AppColors.royalBlue,
          count: matched.length,
          label: 'Total',
        );
        final doneChip = _CourseMetricChip(
          icon: Icons.check_circle_rounded,
          color: AppColors.statusCompleted,
          count: cDone,
          label: 'Done',
        );
        final pendingChip = _CourseMetricChip(
          icon: Icons.access_time_filled_rounded,
          color: AppColors.statusProcessing,
          count: cProc,
          label: 'Pending',
        );

        final metricsRow = wideRow
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  totalChip,
                  _VerticalHairline(color: borderColor),
                  doneChip,
                  _VerticalHairline(color: borderColor),
                  pendingChip,
                ],
              )
            : Wrap(
                spacing: 14,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [totalChip, doneChip, pendingChip],
              );

        final viewDetailsBtn = OutlinedButton.icon(
          onPressed: onViewDetails,
          icon: const Icon(Icons.visibility_outlined, size: 15),
          label: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('View Details'),
              SizedBox(width: 4),
              Icon(Icons.arrow_forward_rounded, size: 14),
            ],
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryText,
            backgroundColor:
                isDark ? AppColors.darkInputFill : const Color(0xFFF9FBFF),
            side: BorderSide(
              color: AppColors.royalBlue.withValues(alpha: 0.35),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            minimumSize: const Size(0, 36),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
        );

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkInputFill : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: AppColors.deepNavy.withValues(alpha: 0.025),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: wideRow
              ? Row(
                  children: [
                    Expanded(flex: 5, child: courseIdentity),
                    const SizedBox(width: 12),
                    metricsRow,
                    const SizedBox(width: 16),
                    viewDetailsBtn,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    courseIdentity,
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        metricsRow,
                        viewDetailsBtn,
                      ],
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _CourseMetricChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final String label;

  const _CourseMetricChip({
    required this.icon,
    required this.color,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 13.5, color: color),
        ),
        const SizedBox(width: 7),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$count',
              style: AppTypography.bold(size: 13.5, color: primaryText, height: 1.05),
            ),
            Text(
              label,
              style: AppTypography.regular(size: 10.5, color: secondaryText),
            ),
          ],
        ),
      ],
    );
  }
}

class _VerticalHairline extends StatelessWidget {
  final Color color;

  const _VerticalHairline({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: color,
    );
  }
}

class _ReportGradientKpiCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback? onTap;

  const _ReportGradientKpiCard({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    required this.colors,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.last.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _GlossyCardWavePainter()),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 230;
                      final iconChip = Container(
                        width: compact ? 36 : 44,
                        height: compact ? 36 : 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: compact ? 18 : 22,
                        ),
                      );
                      final arrowChip = Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: colors.last,
                        ),
                      );

                      if (compact) {
                        return Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [iconChip, arrowChip],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                value,
                                style: AppTypography.bold(
                                  size: 22,
                                  color: Colors.white,
                                  height: 1.05,
                                ),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  style: AppTypography.medium(
                                    size: 12,
                                    color: Colors.white.withValues(alpha: 0.94),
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
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            iconChip,
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    value,
                                    style: AppTypography.bold(
                                      size: 24,
                                      color: Colors.white,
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
                                        color:
                                            Colors.white.withValues(alpha: 0.94),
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
          ),
        ),
      ),
    );
  }
}

class _HeroLeftAccentPainter extends CustomPainter {
  final bool isDark;

  _HeroLeftAccentPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFF0E74FF).withValues(alpha: isDark ? 0.22 : 0.78),
          const Color(0xFF60A5FA).withValues(alpha: isDark ? 0.14 : 0.35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width * 0.25, size.height));

    final leftWave = Path()
      ..moveTo(0, size.height * 0.30)
      ..quadraticBezierTo(
        size.width * 0.055,
        size.height * 0.45,
        size.width * 0.035,
        size.height,
      )
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(leftWave, wavePaint);

    final softArc = Paint()
      ..color = AppColors.royalBlue.withValues(alpha: isDark ? 0.10 : 0.10)
      ..style = PaintingStyle.fill;
    final arcPath = Path()
      ..moveTo(size.width * 0.02, 0)
      ..quadraticBezierTo(
        size.width * 0.14,
        size.height * 0.55,
        size.width * 0.07,
        size.height,
      )
      ..lineTo(0, size.height)
      ..lineTo(0, 0)
      ..close();
    canvas.drawPath(arcPath, softArc);
  }

  @override
  bool shouldRepaint(covariant _HeroLeftAccentPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _GlossyCardWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(size.width * 0.35, size.height)
      ..quadraticBezierTo(
        size.width * 0.62,
        size.height * 0.40,
        size.width,
        size.height * 0.56,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

({IconData icon, Color bg, Color fg}) _courseVisual(CourseItem course) {
  final name = course.name.toLowerCase();
  if (name.contains('computer') || name.contains('b.tech') || name.contains('software')) {
    return (
      icon: Icons.laptop_mac_rounded,
      bg: const Color(0xFFE5EEFF),
      fg: const Color(0xFF2563EB),
    );
  }
  if (name.contains('data') || name.contains('cloud') || name.contains('bca')) {
    return (
      icon: Icons.cloud_queue_rounded,
      bg: const Color(0xFFF0E8FF),
      fg: const Color(0xFF7C3AED),
    );
  }
  if (name.contains('ai') || name.contains('intelligence') || name.contains('robot')) {
    return (
      icon: Icons.psychology_rounded,
      bg: const Color(0xFFE0F7EE),
      fg: const Color(0xFF059669),
    );
  }
  if (name.contains('law') || name.contains('llb')) {
    return (
      icon: Icons.gavel_rounded,
      bg: const Color(0xFFFFEDE5),
      fg: const Color(0xFFD97706),
    );
  }
  if (name.contains('unani') || name.contains('med') || name.contains('health')) {
    return (
      icon: Icons.medical_services_rounded,
      bg: const Color(0xFFFFE7EC),
      fg: const Color(0xFFE11D48),
    );
  }
  return (
    icon: Icons.menu_book_rounded,
    bg: const Color(0xFFE6F4FE),
    fg: const Color(0xFF0284C7),
  );
}
