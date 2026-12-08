import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/admin_role.dart';
import '../models/admission_models.dart';
import '../state/admissions_provider.dart';
import '../state/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_text_field.dart';

/// Shared bottom sheet allowing Super Admin (for any institution) or an unlocked
/// Institution Admin (for their own institution) to add a course.
Future<void> showAddCourseSheet({
  required BuildContext context,
  required String instId,
  required String instName,
  required String instCode,
  EducationCategory initialCategory = EducationCategory.ug,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddCourseSheetBody(
      hostContext: context,
      instId: instId,
      instName: instName,
      instCode: instCode,
      initialCategory: initialCategory,
    ),
  );
}

class _AddCourseSheetBody extends ConsumerStatefulWidget {
  final BuildContext hostContext;
  final String instId;
  final String instName;
  final String instCode;
  final EducationCategory initialCategory;

  const _AddCourseSheetBody({
    required this.hostContext,
    required this.instId,
    required this.instName,
    required this.instCode,
    required this.initialCategory,
  });

  @override
  ConsumerState<_AddCourseSheetBody> createState() => _AddCourseSheetBodyState();
}

class _AddCourseSheetBodyState extends ConsumerState<_AddCourseSheetBody> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  late EducationCategory _category;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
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
                const SizedBox(height: 16),
                Text(
                  'Add Course for ${widget.instCode}',
                  style: AppTypography.bold(size: 19, color: primaryText),
                ),
                const SizedBox(height: 4),
                Text(
                  'Only visible under ${widget.instName} in Admission Entry.',
                  style: AppTypography.regular(size: 12.5, color: secondaryText),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.statusDeniedSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _errorText!,
                      style: AppTypography.medium(
                        size: 12,
                        color: AppColors.statusDenied,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Course Code *',
                  hint: 'e.g. BTECH-AI',
                  controller: _codeCtrl,
                  prefixIcon: Icons.tag_rounded,
                  validator: (v) =>
                      v == null || v.trim().length < 2 ? 'Enter course code' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Course Name *',
                  hint: 'e.g. B.Tech Robotics & Automation',
                  controller: _nameCtrl,
                  prefixIcon: Icons.menu_book_rounded,
                  validator: (v) =>
                      v == null || v.trim().length < 3 ? 'Enter course name' : null,
                ),
                const SizedBox(height: 12),
                Text(
                  'Education Category *',
                  style: AppTypography.medium(size: 13, color: primaryText),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<EducationCategory>(
                  initialValue: _category,
                  items: EducationCategory.values
                      .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) return;
                    final session = ref.read(authSessionProvider);
                    final inst = ref
                        .read(admissionsProvider)
                        .institutions
                        .cast<InstitutionItem?>()
                        .firstWhere(
                          (i) => i?.id == widget.instId,
                          orElse: () => null,
                        );
                    if (session?.role == AdminRole.institutionAdmin &&
                        inst != null &&
                        !inst.canAddCourses) {
                      setState(
                        () => _errorText =
                            'Course additions for ${widget.instCode} are currently locked by Super Admin.',
                      );
                      return;
                    }

                    final created = ref
                        .read(admissionsProvider.notifier)
                        .addCourseForInstitution(
                          byRole: session?.role,
                          actorInstitutionId:
                              session?.institution?.id ?? widget.instId,
                          institutionId: widget.instId,
                          code: _codeCtrl.text,
                          name: _nameCtrl.text,
                          category: _category,
                        );
                    if (created == null) {
                      setState(
                        () => _errorText =
                            'A course with this code or name already exists in ${widget.instCode}.',
                      );
                      return;
                    }
                    Navigator.pop(context);
                    if (widget.hostContext.mounted) {
                      ScaffoldMessenger.of(widget.hostContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Added course ${created.name} (${created.code})',
                          ),
                          backgroundColor: AppColors.statusCompleted,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Save Course'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
