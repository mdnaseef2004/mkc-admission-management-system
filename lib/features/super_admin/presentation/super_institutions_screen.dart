import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/add_course_sheet.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../admission_admin/presentation/widgets/download_sheet.dart';
import 'widgets/admin_credential_sheets.dart';

/// Super Admin Institutions overview arranged as per-institution course tables.
/// Highlights each institution with its Super-Admin-selected crest color, displays
/// all offered courses inline, and provides a lock toggle on every course row.
class SuperInstitutionsScreen extends ConsumerWidget {
  final ValueChanged<String> onOpenInstitutionAdmissions;

  const SuperInstitutionsScreen({
    super.key,
    required this.onOpenInstitutionAdmissions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final downloadedBy = session?.displayName ?? 'Super Admin';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final institutions = state.institutions;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MKC Institutions',
                    style: AppTypography.bold(size: 20, color: primaryText),
                  ),
                  Text(
                    '${institutions.length} institutions • Courses & lock controls (manage credentials in Admin Records)',
                    style: AppTypography.regular(
                      size: 12.5,
                      color: secondaryText,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('download_all_institutions_courses'),
                    onPressed: () => showInstitutionCoursesDownloadSheet(
                      context,
                      institutions: institutions,
                      courses: state.courses,
                      downloadedBy: downloadedBy,
                    ),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('Download'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.royalBlue,
                      side: BorderSide(
                        color: AppColors.royalBlue.withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => showAddInstitutionSheet(context),
                    icon: const Icon(Icons.add_business_rounded, size: 18),
                    label: const Text('Add Institution'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.violet,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            itemCount: institutions.length,
            itemBuilder: (context, index) {
              final inst = institutions[index];
              final instCourses = state.coursesForInstitution(inst.id);
              final matched = state.records
                  .where((r) => r.institutionId == inst.id)
                  .toList();
              final completed = matched
                  .where((r) => r.status == AdmissionStatus.completed)
                  .length;
              final processing = matched
                  .where((r) => r.status == AdmissionStatus.processing)
                  .length;

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: _InstitutionCourseTableCard(
                  inst: inst,
                  courses: instCourses,
                  totalAdmissions: matched.length,
                  completedCount: completed,
                  processingCount: processing,
                  downloadedBy: downloadedBy,
                  onOpenAdmissions: () => onOpenInstitutionAdmissions(inst.id),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _InstitutionCourseTableCard extends ConsumerWidget {
  final InstitutionItem inst;
  final List<CourseItem> courses;
  final int totalAdmissions;
  final int completedCount;
  final int processingCount;
  final String downloadedBy;
  final VoidCallback onOpenAdmissions;

  const _InstitutionCourseTableCard({
    required this.inst,
    required this.courses,
    required this.totalAdmissions,
    required this.completedCount,
    required this.processingCount,
    required this.downloadedBy,
    required this.onOpenAdmissions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final accent = inst.crestColor;
    final tableBorderColor = accent.withValues(alpha: isDark ? 0.45 : 0.32);
    final headerBg = accent.withValues(alpha: isDark ? 0.22 : 0.11);
    final rowDivider = accent.withValues(alpha: isDark ? 0.20 : 0.14);

    return Container(
      key: Key('inst_table_${inst.id}'),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tableBorderColor, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: Stack(
          children: [
            // Distinct solid color strip selected by Super Admin for this institution.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 7,
              child: ColoredBox(color: accent),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    color: headerBg,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final wide = constraints.maxWidth >= 980;
                        final identity = Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                inst.shortCode,
                                style: AppTypography.bold(
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        inst.name,
                                        style: AppTypography.bold(
                                          size: 15.5,
                                          color: primaryText,
                                        ),
                                      ),
                                      AccessStatusBadge(
                                        enabled: inst.isActive,
                                        compact: true,
                                      ),
                                      if (!inst.canAddCourses)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                AppColors.statusProcessingSoft,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            'Courses Locked',
                                            style: AppTypography.semiBold(
                                              size: 10.5,
                                              color:
                                                  AppColors.admissionYellowDark,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${courses.length} Courses • $totalAdmissions Admissions ($completedCount completed, $processingCount pending)',
                                    style: AppTypography.medium(
                                      size: 12,
                                      color: secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );

                        final actions = Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              key: Key('download_inst_${inst.id}'),
                              onPressed: () =>
                                  showInstitutionCoursesDownloadSheet(
                                context,
                                institutions: [inst],
                                courses: courses,
                                downloadedBy: downloadedBy,
                              ),
                              icon: const Icon(Icons.download_rounded, size: 15),
                              label: const Text('Download'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.45),
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => showAddCourseSheet(
                                context: context,
                                instId: inst.id,
                                instName: inst.name,
                                instCode: inst.shortCode,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 15),
                              label: const Text('Add Course'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: accent,
                                side: BorderSide(
                                  color: accent.withValues(alpha: 0.45),
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => ref
                                  .read(admissionsProvider.notifier)
                                  .toggleInstitutionCourseLock(
                                    byRole: AdminRole.superAdmin,
                                    institutionId: inst.id,
                                    canAddCourses: !inst.canAddCourses,
                                  ),
                              icon: Icon(
                                inst.canAddCourses
                                    ? Icons.lock_outline_rounded
                                    : Icons.lock_open_rounded,
                                size: 15,
                              ),
                              label: Text(
                                inst.canAddCourses
                                    ? 'Lock Courses'
                                    : 'Unlock Courses',
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: primaryText,
                                side: BorderSide(color: tableBorderColor),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: onOpenAdmissions,
                              icon: const Icon(
                                Icons.fact_check_outlined,
                                size: 15,
                              ),
                              label: const Text('Admissions'),
                              style: FilledButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        );

                        if (wide) {
                          return Row(
                            children: [
                              Expanded(child: identity),
                              const SizedBox(width: 12),
                              actions,
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            identity,
                            const SizedBox(height: 10),
                            actions,
                          ],
                        );
                      },
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: rowDivider),
                  if (courses.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Text(
                        'No courses configured for ${inst.shortCode} yet.',
                        style: AppTypography.regular(
                          size: 13,
                          color: secondaryText,
                        ),
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final table = Table(
                          border: TableBorder(
                            horizontalInside: BorderSide(
                              color: rowDivider,
                              width: 1,
                            ),
                          ),
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          columnWidths: const {
                            0: FlexColumnWidth(2.6),
                            1: FixedColumnWidth(115),
                            2: FixedColumnWidth(120),
                            3: FixedColumnWidth(140),
                            4: FixedColumnWidth(165),
                          },
                          children: [
                            TableRow(
                              decoration: BoxDecoration(
                                color: accent.withValues(
                                  alpha: isDark ? 0.12 : 0.05,
                                ),
                              ),
                              children: [
                                _TableHeaderCell(
                                  'Course Name',
                                  color: secondaryText,
                                ),
                                _TableHeaderCell(
                                  'Code',
                                  color: secondaryText,
                                ),
                                _TableHeaderCell(
                                  'Category',
                                  color: secondaryText,
                                ),
                                _TableHeaderCell(
                                  'Status',
                                  color: secondaryText,
                                ),
                                _TableHeaderCell(
                                  'Lock Course',
                                  color: secondaryText,
                                ),
                              ],
                            ),
                            ...courses.asMap().entries.map((entry) {
                              final idx = entry.key;
                              final course = entry.value;
                              final open = course.enquiriesOpen;
                              final rowBg = idx.isOdd
                                  ? accent.withValues(
                                      alpha: isDark ? 0.06 : 0.025,
                                    )
                                  : Colors.transparent;

                              return TableRow(
                                decoration: BoxDecoration(color: rowBg),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    child: Text(
                                      course.name,
                                      style: AppTypography.semiBold(
                                        size: 13.5,
                                        color: primaryText,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accent.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          course.code,
                                          style: AppTypography.bold(
                                            size: 11,
                                            color: accent,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    child: Text(
                                      course.category.label,
                                      style: AppTypography.medium(
                                        size: 12.5,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: open
                                              ? AppColors.statusCompletedSoft
                                              : AppColors.statusDeniedSoft,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          open ? 'Unlocked' : 'Locked',
                                          style: AppTypography.semiBold(
                                            size: 11,
                                            color: open
                                                ? AppColors.statusCompleted
                                                : AppColors.statusDenied,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    child: OutlinedButton.icon(
                                      key: Key('lock_course_${course.id}'),
                                      onPressed: () => ref
                                          .read(
                                            admissionsProvider.notifier,
                                          )
                                          .toggleCourseEnquiries(
                                            byRole: AdminRole.superAdmin,
                                            actorInstitutionId: null,
                                            courseId: course.id,
                                            enquiriesOpen: !open,
                                          ),
                                      icon: Icon(
                                        open
                                            ? Icons.lock_outline_rounded
                                            : Icons.lock_open_rounded,
                                        size: 15,
                                      ),
                                      label: Text(
                                        open ? 'Lock Course' : 'Unlock Course',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: open
                                            ? AppColors.statusDenied
                                            : AppColors.statusCompleted,
                                        side: BorderSide(
                                          color: (open
                                                  ? AppColors.statusDenied
                                                  : AppColors.statusCompleted)
                                              .withValues(alpha: 0.45),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }),
                          ],
                        );
                        if (constraints.maxWidth >= 640) {
                          return table;
                        }
                        return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: math.max(constraints.maxWidth, 640.0),
                            child: table,
                          ),
                        );
                      },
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

class _TableHeaderCell extends StatelessWidget {
  final String title;
  final Color color;

  const _TableHeaderCell(this.title, {required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Text(
        title,
        style: AppTypography.bold(size: 11.5, color: color),
      ),
    );
  }
}
