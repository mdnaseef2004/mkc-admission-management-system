import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../admission_admin/presentation/admission_detail_screen.dart';
import '../../admission_admin/presentation/widgets/download_sheet.dart';
import '../../admission_admin/services/export_service.dart';
import 'daily_mail_reports_screen.dart';
import 'widgets/report_date_filter_sheet.dart';

/// System-wide Central Reports & Export screen for Super Admin.
class SuperReportsScreen extends ConsumerStatefulWidget {
  final void Function({
    AdmissionStatus? status,
    String? institutionId,
    DateFilterPreset datePreset,
  })? onOpenAdmissions;

  const SuperReportsScreen({
    super.key,
    this.onOpenAdmissions,
  });

  @override
  ConsumerState<SuperReportsScreen> createState() => _SuperReportsScreenState();
}

class _SuperReportsScreenState extends ConsumerState<SuperReportsScreen> {
  String? _selectedInstId;
  String? _selectedAdminId;
  ReportDateFilter _exportAllFilter = const ReportDateFilter();
  ReportDateFilter _downloadReportFilter = const ReportDateFilter();
  ReportDateFilter _exportAdminFilter = const ReportDateFilter();

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE3ECF8);

    final institutions = state.institutions;
    final effectiveInstId =
        institutions.any((i) => i.id == _selectedInstId) ? _selectedInstId : null;
    final visibleInstitutions = effectiveInstId == null
        ? institutions
        : institutions.where((i) => i.id == effectiveInstId).toList();
    final instScopedAllRecords = effectiveInstId == null
        ? state.records
        : state.records.where((r) => r.institutionId == effectiveInstId).toList();
    final exportAllRecords = _exportAllFilter.applyTo(instScopedAllRecords);
    final instDateFilteredRecords = _downloadReportFilter.applyTo(state.records);
    final filteredRecords = effectiveInstId == null
        ? instDateFilteredRecords
        : instDateFilteredRecords
            .where((r) => r.institutionId == effectiveInstId)
            .toList();

    final admissionAdmins = state.admissionAdmins;
    final effectiveAdminId =
        admissionAdmins.any((a) => a.id == _selectedAdminId)
            ? _selectedAdminId
            : null;
    final visibleAdmissionAdmins = effectiveAdminId == null
        ? admissionAdmins
        : admissionAdmins.where((a) => a.id == effectiveAdminId).toList();
    final adminDateFilteredRecords = _exportAdminFilter.applyTo(state.records);
    final filteredAdminRecords =
        effectiveAdminId == null || visibleAdmissionAdmins.isEmpty
            ? adminDateFilteredRecords
            : adminDateFilteredRecords
                .where(
                  (r) => AdmissionExportService.matchesAdmissionAdmin(
                    r,
                    visibleAdmissionAdmins.first,
                  ),
                )
                .toList();

    final completed =
        filteredRecords.where((r) => r.status == AdmissionStatus.completed).length;
    final processing =
        filteredRecords.where((r) => r.status == AdmissionStatus.processing).length;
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
            _SuperReportsHeroBanner(
              institutionCount: institutions.length,
              filter: _exportAllFilter,
              onFilterTap: () => showReportDateFilterSheet(
                context,
                title: 'Filter Export All Records',
                current: _exportAllFilter,
                onApply: (next) => setState(() => _exportAllFilter = next),
              ),
              onDailyMailerTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DailyMailReportsScreen(),
                ),
              ),
              onExportTap: () => showDownloadSheet(
                context,
                records: exportAllRecords,
                downloadedBy: session?.displayName ?? 'Super Admin',
                scopeInstitutionName: effectiveInstId == null ||
                        visibleInstitutions.isEmpty
                    ? null
                    : visibleInstitutions.first.name,
                institutions: visibleInstitutions,
                courses: state.courses,
                admissionAdmins: state.admissionAdmins,
              ),
            ),
            const SizedBox(height: 16),
            SoftCard(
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
                                colors: [AppColors.violet, Color(0xFF2563EB)],
                              ),
                            ),
                            child: const Icon(
                              Icons.apartment_rounded,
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
                                  'Institution-Wise Application Breakdown',
                                  style: AppTypography.bold(
                                    size: 16,
                                    color: primaryText,
                                  ),
                                ),
                                Text(
                                  'Central admissions summary across MKC schools',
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

                      final controls = Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkInputFill
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(color: borderColor),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String?>(
                                value: effectiveInstId,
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
                                    child: Text('All Institutions'),
                                  ),
                                  ...institutions.map(
                                    (i) => DropdownMenuItem<String?>(
                                      value: i.id,
                                      child: Text(i.shortCode),
                                    ),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _selectedInstId = v),
                              ),
                            ),
                          ),
                          ReportDateFilterButton(
                            buttonKey: const Key('filter_download_report'),
                            filter: _downloadReportFilter,
                            accentColor: AppColors.royalBlue,
                            onTap: () => showReportDateFilterSheet(
                              context,
                              title: 'Filter Download Report',
                              current: _downloadReportFilter,
                              onApply: (next) =>
                                  setState(() => _downloadReportFilter = next),
                            ),
                          ),
                          OutlinedButton.icon(
                            key: const Key('download_all_institution_report'),
                            onPressed: () =>
                                showAllInstitutionsReportDownloadSheet(
                              context,
                              institutions: visibleInstitutions,
                              courses: state.courses,
                              records: filteredRecords,
                              downloadedBy:
                                  session?.displayName ?? 'Super Admin',
                            ),
                            icon: const Icon(Icons.download_rounded, size: 15),
                            label: const Text('Download Report'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.royalBlue,
                              side: BorderSide(
                                color:
                                    AppColors.royalBlue.withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                        ],
                      );

                      if (constraints.maxWidth >= 680) {
                        return Row(
                          children: [
                            Expanded(child: titleRow),
                            const SizedBox(width: 12),
                            controls,
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titleRow,
                          const SizedBox(height: 10),
                          controls,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  ...visibleInstitutions.map((inst) {
                    final matched = instDateFilteredRecords
                        .where((r) => r.institutionId == inst.id)
                        .toList();
                    final cDone = matched
                        .where((r) => r.status == AdmissionStatus.completed)
                        .length;
                    final cProc = matched
                        .where((r) => r.status == AdmissionStatus.processing)
                        .length;
                    final instCourses = state.coursesForInstitution(inst.id);
                    final cCount = instCourses.length;
                    final rowBorderColor =
                        isDark ? AppColors.darkBorder : const Color(0xFFE7EFFA);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkInputFill : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: rowBorderColor),
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: AppColors.deepNavy
                                      .withValues(alpha: 0.025),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 780;
                          final identity = Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: inst.crestColor.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Center(
                                  child: Text(
                                    inst.shortCode,
                                    style: AppTypography.bold(
                                      size: 11.5,
                                      color: inst.crestColor,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      inst.name,
                                      style: AppTypography.semiBold(
                                        size: 14,
                                        color: primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      '$cCount courses • ${inst.email}',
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

                          final totalChip = _SuperBreakdownMetricChip(
                            icon: Icons.person_rounded,
                            color: AppColors.royalBlue,
                            count: matched.length,
                            label: 'Total',
                          );
                          final doneChip = _SuperBreakdownMetricChip(
                            icon: Icons.check_circle_rounded,
                            color: AppColors.statusCompleted,
                            count: cDone,
                            label: 'Done',
                          );
                          final pendingChip = _SuperBreakdownMetricChip(
                            icon: Icons.access_time_filled_rounded,
                            color: AppColors.statusProcessing,
                            count: cProc,
                            label: 'Pending',
                          );

                          final metrics = wide
                              ? Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    totalChip,
                                    _SuperVerticalHairline(
                                      color: rowBorderColor,
                                    ),
                                    doneChip,
                                    _SuperVerticalHairline(
                                      color: rowBorderColor,
                                    ),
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
                            key: Key('view_details_inst_${inst.id}'),
                            onPressed: () => _showInstitutionDetailsSheet(
                              context: context,
                              institution: inst,
                              courses: instCourses,
                              records: matched,
                              downloadedBy:
                                  session?.displayName ?? 'Super Admin',
                            ),
                            icon:
                                const Icon(Icons.visibility_outlined, size: 15),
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
                              backgroundColor: isDark
                                  ? AppColors.darkInputFill
                                  : const Color(0xFFF9FBFF),
                              side: BorderSide(
                                color:
                                    AppColors.royalBlue.withValues(alpha: 0.35),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              minimumSize: const Size(0, 36),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          );

                          final exportBtn = OutlinedButton.icon(
                            key: Key('export_inst_${inst.id}'),
                            onPressed: () => showDownloadSheet(
                              context,
                              records: matched,
                              downloadedBy:
                                  session?.displayName ?? 'Super Admin',
                              scopeInstitutionName: inst.name,
                              institutions: [inst],
                              courses: state.courses,
                              admissionAdmins: state.admissionAdmins,
                              customSubtitle:
                                  'Export ${inst.name} (${inst.shortCode}) enquiries & status breakdown (${matched.length} total).',
                            ),
                            icon: const Icon(Icons.download_rounded, size: 15),
                            label: const Text('Export'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.royalBlue,
                              side: BorderSide(
                                color:
                                    AppColors.royalBlue.withValues(alpha: 0.35),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              minimumSize: const Size(0, 36),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                          );

                          final actions = Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [viewDetailsBtn, exportBtn],
                          );

                          if (wide) {
                            return Row(
                              children: [
                                Expanded(flex: 5, child: identity),
                                const SizedBox(width: 12),
                                metrics,
                                const SizedBox(width: 16),
                                actions,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              identity,
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [metrics, actions],
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _AdmissionAdminBreakdownCard(
              admissionAdmins: admissionAdmins,
              visibleAdmins: visibleAdmissionAdmins,
              selectedAdminId: effectiveAdminId,
              filter: _exportAdminFilter,
              onFilterTap: () => showReportDateFilterSheet(
                context,
                title: 'Filter Export Admin Report',
                current: _exportAdminFilter,
                onApply: (next) => setState(() => _exportAdminFilter = next),
              ),
              institutions: state.institutions,
              allRecords: adminDateFilteredRecords,
              filteredRecords: filteredAdminRecords,
              downloadedBy: session?.displayName ?? 'Super Admin',
              onSelectAdmin: (id) => setState(() => _selectedAdminId = id),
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
                  _SuperReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Total Admissions',
                    value: '${filteredRecords.length}',
                    icon: Icons.groups_rounded,
                    colors: const [Color(0xFF3B82F6), Color(0xFF1D5BFF)],
                    onTap: widget.onOpenAdmissions == null
                        ? null
                        : () => widget.onOpenAdmissions!(
                              institutionId: effectiveInstId,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                  _SuperReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Completed',
                    value: '$completed',
                    icon: Icons.check_rounded,
                    colors: const [Color(0xFF34D399), Color(0xFF10B981)],
                    onTap: widget.onOpenAdmissions == null
                        ? null
                        : () => widget.onOpenAdmissions!(
                              status: AdmissionStatus.completed,
                              institutionId: effectiveInstId,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                  _SuperReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Pending Review',
                    value: '$processing',
                    icon: Icons.star_rounded,
                    colors: const [Color(0xFFFCD34D), Color(0xFFF59E0B)],
                    onTap: widget.onOpenAdmissions == null
                        ? null
                        : () => widget.onOpenAdmissions!(
                              status: AdmissionStatus.processing,
                              institutionId: effectiveInstId,
                              datePreset: DateFilterPreset.all,
                            ),
                  ),
                  _SuperReportGradientKpiCard(
                    width: tileWidth,
                    title: 'Denied',
                    value: '$denied',
                    icon: Icons.close_rounded,
                    colors: const [Color(0xFFFF8FA3), Color(0xFFF43F5E)],
                    onTap: widget.onOpenAdmissions == null
                        ? null
                        : () => widget.onOpenAdmissions!(
                              status: AdmissionStatus.denied,
                              institutionId: effectiveInstId,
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

  void _showInstitutionDetailsSheet({
    required BuildContext context,
    required InstitutionItem institution,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
    required String downloadedBy,
  }) {
    final primaryText = AppColors.deepNavy;
    final secondaryText = AppColors.lightTextSecondary;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: SingleChildScrollView(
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
                              institution.name,
                              style: AppTypography.bold(
                                size: 18,
                                color: primaryText,
                              ),
                            ),
                            Text(
                              '${institution.shortCode} • ${courses.length} courses • ${records.length} applications',
                              style: AppTypography.regular(
                                size: 12.5,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          showDownloadSheet(
                            context,
                            records: records,
                            downloadedBy: downloadedBy,
                            scopeInstitutionName: institution.name,
                            institutions: [institution],
                            courses: courses,
                            admissionAdmins:
                                ref.read(admissionsProvider).admissionAdmins,
                            customSubtitle:
                                'Export ${institution.name} (${institution.shortCode}) enquiries & status breakdown (${records.length} total).',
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
                  if (courses.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Course-Wise Breakdown',
                      style: AppTypography.bold(size: 14, color: primaryText),
                    ),
                    const SizedBox(height: 8),
                    ...courses.map((course) {
                      final courseRecs = records
                          .where(
                            (r) =>
                                r.courseName.trim().toLowerCase() ==
                                course.name.trim().toLowerCase(),
                          )
                          .toList();
                      final cDone = courseRecs
                          .where((r) => r.status == AdmissionStatus.completed)
                          .length;
                      final cProc = courseRecs
                          .where((r) => r.status == AdmissionStatus.processing)
                          .length;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFE),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE7EFFA)),
                        ),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  course.name,
                                  style: AppTypography.semiBold(
                                    size: 13.5,
                                    color: primaryText,
                                  ),
                                ),
                                Text(
                                  '${course.category.label} • ${course.code}',
                                  style: AppTypography.regular(
                                    size: 11.5,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 12,
                              runSpacing: 6,
                              children: [
                                _SuperBreakdownMetricChip(
                                  icon: Icons.person_rounded,
                                  color: AppColors.royalBlue,
                                  count: courseRecs.length,
                                  label: 'Total',
                                ),
                                _SuperBreakdownMetricChip(
                                  icon: Icons.check_circle_rounded,
                                  color: AppColors.statusCompleted,
                                  count: cDone,
                                  label: 'Done',
                                ),
                                _SuperBreakdownMetricChip(
                                  icon: Icons.access_time_filled_rounded,
                                  color: AppColors.statusProcessing,
                                  count: cProc,
                                  label: 'Pending',
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Applications (${records.length})',
                    style: AppTypography.bold(size: 14, color: primaryText),
                  ),
                  const SizedBox(height: 8),
                  if (records.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'No admission applications match the selected filter for ${institution.name}.',
                        style: AppTypography.regular(
                          size: 13,
                          color: secondaryText,
                        ),
                      ),
                    )
                  else
                    ...records.map(
                      (rec) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          tileColor: const Color(0xFFF6F9FE),
                          title: Text(
                            '${rec.studentName} (${rec.admissionId})',
                            style: AppTypography.semiBold(
                              size: 13.5,
                              color: primaryText,
                            ),
                          ),
                          subtitle: Text(
                            '${rec.courseName} • ${rec.place} • ${DateFormat('dd MMM yyyy').format(rec.createdAt)}',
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
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SuperReportsHeroBanner extends StatelessWidget {
  final int institutionCount;
  final ReportDateFilter filter;
  final VoidCallback onFilterTap;
  final VoidCallback onDailyMailerTap;
  final VoidCallback onExportTap;

  const _SuperReportsHeroBanner({
    required this.institutionCount,
    required this.filter,
    required this.onFilterTap,
    required this.onDailyMailerTap,
    required this.onExportTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final width = MediaQuery.sizeOf(context).width;
    final showArt = width >= 640;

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
              if (showArt)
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final identity = Row(
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: (isDark
                                  ? AppColors.violet
                                  : const Color(0xFFEDE8FF))
                              .withValues(alpha: isDark ? 0.24 : 0.85),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 30,
                          color: AppColors.violet,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MKC Central Reports',
                              style: AppTypography.bold(
                                size: width < 560 ? 19 : 22,
                                color: primaryText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Export records across $institutionCount MKC institutions in Excel, PDF, CSV, or Google Sheets.',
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

                  final mailBtn = OutlinedButton.icon(
                    onPressed: onDailyMailerTap,
                    icon: const Icon(Icons.schedule_send_rounded, size: 17),
                    label: const Text('Daily 11:59 PM Mailer'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.royalBlue,
                      backgroundColor: isDark
                          ? AppColors.darkSurface
                          : Colors.white.withValues(alpha: 0.94),
                      side: BorderSide(
                        color: AppColors.royalBlue.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  );

                  final btn = DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        colors: [AppColors.violet, Color(0xFF2563EB)],
                      ),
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
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      mailBtn,
                      ReportDateFilterButton(
                        buttonKey: const Key('filter_export_all_records'),
                        filter: filter,
                        accentColor: AppColors.royalBlue,
                        backgroundColor: isDark
                            ? AppColors.darkSurface
                            : Colors.white.withValues(alpha: 0.94),
                        onTap: onFilterTap,
                      ),
                      btn,
                    ],
                  );

                  if (constraints.maxWidth >= 680) {
                    return Row(
                      children: [
                        Expanded(child: identity),
                        const SizedBox(width: 20),
                        actions,
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [identity, const SizedBox(height: 14), actions],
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

class _MetricText extends StatelessWidget {
  final int count;
  final String label;
  final Color color;

  const _MetricText({
    required this.count,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final secondaryText = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: AppTypography.bold(size: 13.5, color: color),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.regular(size: 12, color: secondaryText),
        ),
      ],
    );
  }
}

class _SuperReportGradientKpiCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback? onTap;

  const _SuperReportGradientKpiCard({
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
            child: LayoutBuilder(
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
                                  color: Colors.white.withValues(alpha: 0.94),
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
          ),
        ),
      ),
    );
  }
}

class _AdmissionAdminBreakdownCard extends StatelessWidget {
  final List<AdmissionAdminAccount> admissionAdmins;
  final List<AdmissionAdminAccount> visibleAdmins;
  final String? selectedAdminId;
  final ReportDateFilter filter;
  final VoidCallback onFilterTap;
  final List<InstitutionItem> institutions;
  final List<AdmissionRecord> allRecords;
  final List<AdmissionRecord> filteredRecords;
  final String downloadedBy;
  final ValueChanged<String?> onSelectAdmin;

  const _AdmissionAdminBreakdownCard({
    required this.admissionAdmins,
    required this.visibleAdmins,
    required this.selectedAdminId,
    required this.filter,
    required this.onFilterTap,
    required this.institutions,
    required this.allRecords,
    required this.filteredRecords,
    required this.downloadedBy,
    required this.onSelectAdmin,
  });

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'AA';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE3ECF8);
    final now = DateTime.now();

    final selectedAdminName = selectedAdminId == null || visibleAdmins.isEmpty
        ? null
        : visibleAdmins.first.name;

    final headerControls = Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkInputFill : Colors.white,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: borderColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: selectedAdminId,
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
                  child: Text('All Admission Admins'),
                ),
                ...admissionAdmins.map(
                  (a) => DropdownMenuItem<String?>(
                    value: a.id,
                    child: Text(a.name),
                  ),
                ),
              ],
              onChanged: onSelectAdmin,
            ),
          ),
        ),
        ReportDateFilterButton(
          buttonKey: const Key('filter_export_admin_report'),
          filter: filter,
          accentColor: AppColors.violet,
          onTap: onFilterTap,
        ),
        OutlinedButton.icon(
          key: const Key('export_all_admission_admin_reports'),
          onPressed: () => showDownloadSheet(
            context,
            records: filteredRecords,
            downloadedBy: downloadedBy,
            scopeAdmissionAdminName: selectedAdminName,
            includeAdmissionAdminBreakdown: true,
            admissionAdmins: visibleAdmins,
            institutions: institutions,
            customSubtitle: selectedAdminName != null
                ? 'Export Admission Admin report for $selectedAdminName (${filteredRecords.length} enquiries).'
                : 'Export Admission Admin enquiry & status breakdown (${filteredRecords.length} enquiries).',
          ),
          icon: const Icon(Icons.download_rounded, size: 15),
          label: const Text('Export Admin Report'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.violet,
            side: BorderSide(color: AppColors.violet.withValues(alpha: 0.45)),
          ),
        ),
      ],
    );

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
                        colors: [Color(0xFF4F46E5), Color(0xFF06B6D4)],
                      ),
                    ),
                    child: const Icon(
                      Icons.support_agent_rounded,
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
                          'Admission Admin-Wise Enquiry Breakdown',
                          style: AppTypography.bold(
                            size: 16,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          'Daily & cumulative enquiry summary by Admission Admin',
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

              if (constraints.maxWidth >= 680) {
                return Row(
                  children: [
                    Expanded(child: titleRow),
                    const SizedBox(width: 12),
                    headerControls,
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  titleRow,
                  const SizedBox(height: 10),
                  headerControls,
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          if (visibleAdmins.isEmpty)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkInputFill : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                'No Admission Admin accounts registered yet.',
                style: AppTypography.regular(size: 13, color: secondaryText),
              ),
            )
          else
            ...visibleAdmins.map((admin) {
              final matched = allRecords
                  .where(
                    (r) => AdmissionExportService.matchesAdmissionAdmin(r, admin),
                  )
                  .toList();
              final cToday = matched
                  .where((r) => AdmissionRecord.isSameCalendarDay(r.createdAt, now))
                  .length;
              final cDone = matched
                  .where((r) => r.status == AdmissionStatus.completed)
                  .length;
              final cProc = matched
                  .where((r) => r.status == AdmissionStatus.processing)
                  .length;
              final cDenied = matched
                  .where((r) => r.status == AdmissionStatus.denied)
                  .length;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkInputFill : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 700;
                    final identity = Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.violet.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              _initials(admin.name),
                              style: AppTypography.bold(
                                size: 12.5,
                                color: AppColors.violet,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      admin.name,
                                      style: AppTypography.semiBold(
                                        size: 14,
                                        color: primaryText,
                                      ),
                                    ),
                                  ),
                                  if (!admin.isActive) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.statusDenied
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'Disabled',
                                        style: AppTypography.medium(
                                          size: 10.5,
                                          color: AppColors.statusDenied,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '${admin.email} • ${admin.phoneNumber}',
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

                    final metrics = Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _MetricText(
                          count: cToday,
                          label: 'Today',
                          color: AppColors.violet,
                        ),
                        _MetricText(
                          count: matched.length,
                          label: 'Total',
                          color: AppColors.royalBlue,
                        ),
                        _MetricText(
                          count: cDone,
                          label: 'Done',
                          color: AppColors.statusCompleted,
                        ),
                        _MetricText(
                          count: cProc,
                          label: 'Pending',
                          color: AppColors.statusProcessing,
                        ),
                        _MetricText(
                          count: cDenied,
                          label: 'Denied',
                          color: AppColors.statusDenied,
                        ),
                      ],
                    );

                    final exportBtn = OutlinedButton.icon(
                      key: Key('export_admin_${admin.id}'),
                      onPressed: () => showDownloadSheet(
                        context,
                        records: matched,
                        downloadedBy: downloadedBy,
                        scopeAdmissionAdminName: admin.name,
                        includeAdmissionAdminBreakdown: true,
                        admissionAdmins: [admin],
                        institutions: institutions,
                        customSubtitle:
                            'Export ${admin.name} enquiries & status breakdown (${matched.length} total).',
                      ),
                      icon: const Icon(Icons.download_rounded, size: 15),
                      label: const Text('Export'),
                    );

                    if (wide) {
                      return Row(
                        children: [
                          Expanded(flex: 5, child: identity),
                          const SizedBox(width: 12),
                          metrics,
                          const SizedBox(width: 14),
                          exportBtn,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        identity,
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [metrics, exportBtn],
                        ),
                      ],
                    );
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SuperBreakdownMetricChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final int count;
  final String label;

  const _SuperBreakdownMetricChip({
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
              style: AppTypography.bold(
                size: 13.5,
                color: primaryText,
                height: 1.05,
              ),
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

class _SuperVerticalHairline extends StatelessWidget {
  final Color color;

  const _SuperVerticalHairline({required this.color});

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
