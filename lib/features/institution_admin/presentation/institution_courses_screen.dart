import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/add_course_sheet.dart';
import '../../../../core/widgets/soft_card.dart';

/// Institution-scoped Courses manager allowing each Institution Admin to add
/// programs (when unlocked by Super Admin) and stop enquiries when seats are full.
class InstitutionCoursesScreen extends ConsumerStatefulWidget {
  const InstitutionCoursesScreen({super.key});

  @override
  ConsumerState<InstitutionCoursesScreen> createState() =>
      _InstitutionCoursesScreenState();
}

class _InstitutionCoursesScreenState extends ConsumerState<InstitutionCoursesScreen> {
  EducationCategory? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final fallbackInst =
        state.institutions.isNotEmpty ? state.institutions.first : null;
    final instId = session?.institution?.id ?? fallbackInst?.id ?? '';
    final matchedInst = state.institutions.cast<InstitutionItem?>().firstWhere(
          (i) => i?.id == instId,
          orElse: () => null,
        );
    final instName =
        matchedInst?.name ?? session?.institution?.name ?? fallbackInst?.name ?? 'Institution';
    final instCode =
        matchedInst?.shortCode ?? session?.institution?.shortCode ?? fallbackInst?.shortCode ?? 'MKC';
    final canAddCourses = matchedInst?.canAddCourses ?? true;

    final allInstCourses = state.coursesForInstitution(instId);
    final courses = _selectedCategory == null
        ? allInstCourses
        : allInstCourses.where((c) => c.category == _selectedCategory).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$instCode Courses',
                          style: AppTypography.bold(size: 20, color: primaryText),
                        ),
                        Text(
                          '$instName • ${allInstCourses.length} offered courses',
                          style: AppTypography.regular(size: 12.5, color: secondaryText),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: canAddCourses
                        ? () => showAddCourseSheet(
                              context: context,
                              instId: instId,
                              instName: instName,
                              instCode: instCode,
                              initialCategory: _selectedCategory ?? EducationCategory.ug,
                            )
                        : () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Course additions for $instCode are locked by Super Admin.',
                                ),
                                backgroundColor: AppColors.statusDenied,
                              ),
                            );
                          },
                    icon: Icon(
                      canAddCourses ? Icons.add_rounded : Icons.lock_outline_rounded,
                      size: 18,
                    ),
                    label: Text(canAddCourses ? 'Add Course' : 'Add Locked'),
                    style: FilledButton.styleFrom(
                      backgroundColor: canAddCourses
                          ? AppColors.royalBlue
                          : AppColors.lightTextSecondary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
              if (!canAddCourses) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.statusProcessingSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 16,
                        color: AppColors.admissionYellowDark,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Adding new courses is locked by Super Admin for $instCode.',
                          style: AppTypography.semiBold(
                            size: 12,
                            color: AppColors.admissionYellowDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('All (${allInstCourses.length})'),
                      selected: _selectedCategory == null,
                      onSelected: (_) => setState(() => _selectedCategory = null),
                    ),
                    const SizedBox(width: 8),
                    ...EducationCategory.values.map((cat) {
                      final count = allInstCourses.where((c) => c.category == cat).length;
                      if (count == 0) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('${cat.label} ($count)'),
                          selected: _selectedCategory == cat,
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: courses.isEmpty
              ? Center(
                  child: Text(
                    'No courses found under this category for $instCode.',
                    style: AppTypography.medium(size: 14, color: secondaryText),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: courses.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, idx) {
                    final course = courses[idx];
                    final open = course.enquiriesOpen;
                    final applicants = state.records
                        .where(
                          (r) =>
                              r.institutionId == instId &&
                              r.courseName == course.name,
                        )
                        .length;
                    return SoftCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: AppColors.royalBlue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  course.code.length > 5
                                      ? course.code.substring(0, 5)
                                      : course.code,
                                  style: AppTypography.bold(
                                    size: 10.5,
                                    color: AppColors.royalBlue,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      course.name,
                                      style: AppTypography.semiBold(
                                        size: 14.5,
                                        color: primaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${course.category.label} • Code: ${course.code}',
                                      style: AppTypography.regular(
                                        size: 12,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.royalBlue.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$applicants leads',
                                  style: AppTypography.semiBold(
                                    size: 11.5,
                                    color: AppColors.royalBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: open
                                      ? AppColors.statusCompletedSoft
                                      : AppColors.statusDeniedSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  open ? 'Enquiries Open' : 'Seats Full • Stopped',
                                  style: AppTypography.semiBold(
                                    size: 11,
                                    color: open
                                        ? AppColors.statusCompleted
                                        : AppColors.statusDenied,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => ref
                                    .read(admissionsProvider.notifier)
                                    .toggleCourseEnquiries(
                                      byRole: AdminRole.institutionAdmin,
                                      actorInstitutionId: instId,
                                      courseId: course.id,
                                      enquiriesOpen: !open,
                                    ),
                                icon: Icon(
                                  open
                                      ? Icons.event_busy_rounded
                                      : Icons.event_available_rounded,
                                  size: 15,
                                ),
                                label: Text(
                                  open
                                      ? 'Seats Full • Stop Enquiries'
                                      : 'Reopen Enquiries',
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
