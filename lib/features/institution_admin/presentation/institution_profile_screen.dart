import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/role_badge.dart';
import '../../../../core/widgets/soft_card.dart';

class InstitutionProfileScreen extends ConsumerWidget {
  final VoidCallback onOpenCourses;

  const InstitutionProfileScreen({super.key, required this.onOpenCourses});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final admissions = ref.watch(admissionsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final fallbackInst =
        admissions.institutions.isNotEmpty ? admissions.institutions.first : null;
    final instId = session?.institution?.id ?? fallbackInst?.id ?? '';
    final instName =
        session?.institution?.name ?? fallbackInst?.name ?? 'Institution';
    final instCode =
        session?.institution?.shortCode ?? fallbackInst?.shortCode ?? 'MKC';
    final coursesCount = admissions.coursesForInstitution(instId).length;
    final displayName = session?.displayName ?? instName;
    final profileBytes = session?.profileImageBytes;

    void openPhotoPicker() {
      showProfilePictureSheet(
        context: context,
        displayName: displayName,
        currentBytes: profileBytes,
        backgroundColor: AppColors.institutionBlueSoft,
        foregroundColor: AppColors.institutionBlue,
        onSelected: (bytes) =>
            ref.read(authSessionProvider.notifier).updateProfilePicture(bytes),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SoftCard(
                child: Column(
                  children: [
                    ProfileAvatar(
                      radius: 40,
                      displayName: displayName,
                      imageBytes: profileBytes,
                      backgroundColor: AppColors.institutionBlueSoft,
                      foregroundColor: AppColors.institutionBlue,
                      editable: true,
                      onTap: openPhotoPicker,
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: openPhotoPicker,
                      icon: Icon(
                        profileBytes == null
                            ? Icons.add_a_photo_rounded
                            : Icons.edit_rounded,
                        size: 15,
                      ),
                      label: Text(
                        profileBytes == null ? 'Add Profile Photo' : 'Change Photo',
                        style: AppTypography.semiBold(
                          size: 12.5,
                          color: AppColors.royalBlue,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.royalBlue,
                        backgroundColor: AppColors.royalBlue.withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        minimumSize: const Size(0, 32),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      displayName,
                      textAlign: TextAlign.center,
                      style: AppTypography.bold(size: 19, color: primaryText),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      session?.email ?? 'eng.admin@mkc.edu',
                      style: AppTypography.regular(size: 13, color: secondaryText),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        const RoleBadge(role: AdminRole.institutionAdmin),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.royalBlue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            instCode,
                            style: AppTypography.bold(
                              size: 11.5,
                              color: AppColors.royalBlue,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SoftCard(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.menu_book_rounded, color: AppColors.royalBlue),
                      title: Text(
                        'Institution Courses',
                        style: AppTypography.semiBold(size: 14, color: primaryText),
                      ),
                      subtitle: Text(
                        '$coursesCount courses active for $instCode',
                        style: AppTypography.regular(size: 12, color: secondaryText),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onOpenCourses,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () {
                  ref.read(authSessionProvider.notifier).signOut();
                  context.go('/login/institution');
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(
                  'Logout',
                  style: AppTypography.semiBold(size: 14, color: AppColors.statusDenied),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.statusDenied,
                  side: const BorderSide(color: AppColors.statusDenied),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
