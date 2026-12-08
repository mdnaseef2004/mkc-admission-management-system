import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/role_badge.dart';
import '../../../../core/widgets/soft_card.dart';
import 'daily_mail_reports_screen.dart';
import 'super_admin_records_screen.dart';

/// Super Admin settings, profile picture manager, and Password Reset Desk
/// for requests submitted to `admission@markazknowledgecity.com`.
class SuperProfileScreen extends ConsumerWidget {
  final VoidCallback onOpenInstitutions;
  final VoidCallback onOpenAdmissions;

  const SuperProfileScreen({
    super.key,
    required this.onOpenInstitutions,
    required this.onOpenAdmissions,
  });

  Future<void> _replyViaMail(BuildContext context, PasswordResetRequest req) async {
    final uri = Uri(
      scheme: 'mailto',
      path: req.requesterEmail,
      queryParameters: {
        'subject': 'MKC Portal Password Reset Instructions (${req.roleLabel})',
        'body':
            'Hello,\n\nYour password reset request received by $kSuperAdminResetEmail is approved.\n',
      },
    );
    try {
      await launchUrl(uri);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Reply mail ready for ${req.requesterEmail}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final admissions = ref.watch(admissionsProvider);
    final resetRequests = ref.watch(passwordResetRequestsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final displayName = session?.displayName ?? 'Dr. Tariq Al-Mansoor';
    final profileBytes = session?.profileImageBytes;

    void openPhotoPicker() {
      showProfilePictureSheet(
        context: context,
        displayName: displayName,
        currentBytes: profileBytes,
        backgroundColor: AppColors.superPurpleSoft,
        foregroundColor: AppColors.violet,
        onSelected: (bytes) =>
            ref.read(authSessionProvider.notifier).updateProfilePicture(bytes),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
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
                      backgroundColor: AppColors.superPurpleSoft,
                      foregroundColor: AppColors.violet,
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
                          color: AppColors.violet,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.violet,
                        backgroundColor: AppColors.violet.withValues(alpha: 0.08),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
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
                      session?.email ?? 'superadmin@mkc.edu',
                      style: AppTypography.regular(
                        size: 13,
                        color: secondaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const RoleBadge(role: AdminRole.superAdmin),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.royalBlue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.mark_email_read_outlined,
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
                                'Password Reset Desk',
                                style: AppTypography.semiBold(
                                  size: 15,
                                  color: primaryText,
                                ),
                              ),
                              Text(
                                'Managed via $kSuperAdminResetEmail',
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
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.violet.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${resetRequests.length} Pending',
                            style: AppTypography.semiBold(
                              size: 11.5,
                              color: AppColors.violet,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (resetRequests.isEmpty)
                      Text(
                        'No pending password reset requests sent to $kSuperAdminResetEmail.',
                        style: AppTypography.regular(
                          size: 13,
                          color: secondaryText,
                        ),
                      )
                    else
                      ...List.generate(resetRequests.length, (i) {
                        final req = resetRequests[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkInputFill
                                : const Color(0xFFF6F9FE),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      req.requesterEmail,
                                      style: AppTypography.semiBold(
                                        size: 13.5,
                                        color: primaryText,
                                      ),
                                    ),
                                    Text(
                                      '${req.roleLabel} • ${DateFormat('dd MMM, hh:mm a').format(req.requestedAt)}',
                                      style: AppTypography.regular(
                                        size: 12,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => _replyViaMail(context, req),
                                child: const Text('Reply'),
                              ),
                              IconButton(
                                onPressed: () => ref
                                    .read(passwordResetRequestsProvider.notifier)
                                    .resolveAt(i),
                                icon: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  color: AppColors.statusCompleted,
                                ),
                                tooltip: 'Mark Resolved',
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SoftCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.manage_accounts_rounded,
                        color: AppColors.royalBlue,
                      ),
                      title: Text(
                        'Admin Records & Credentials (${admissions.admissionAdmins.length + admissions.superAdmins.length + admissions.institutions.length})',
                        style: AppTypography.medium(
                          size: 14,
                          color: primaryText,
                        ),
                      ),
                      subtitle: const Text(
                        'View all admin IDs, passwords, phone numbers, and access controls',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SuperAdminRecordsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.schedule_send_rounded,
                        color: AppColors.royalBlue,
                      ),
                      title: Text(
                        'Daily Processing Mailer (11:59 PM)',
                        style: AppTypography.medium(
                          size: 14,
                          color: primaryText,
                        ),
                      ),
                      subtitle: const Text(
                        'Mail daily Super Admin summary & Institution Processing PDFs at 11:59 PM',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const DailyMailReportsScreen(),
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.apartment_rounded,
                        color: AppColors.violet,
                      ),
                      title: Text(
                        'Institutions (${admissions.institutions.length})',
                        style: AppTypography.medium(
                          size: 14,
                          color: primaryText,
                        ),
                      ),
                      subtitle: const Text(
                        'Register new MKC institutions and inspect courses',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onOpenInstitutions,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.admin_panel_settings_rounded,
                        color: AppColors.royalBlue,
                      ),
                      title: Text(
                        'Admissions & Completed Overrides (${admissions.records.length})',
                        style: AppTypography.medium(
                          size: 14,
                          color: primaryText,
                        ),
                      ),
                      subtitle: const Text(
                        'Only Super Admin may edit or override Completed records',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: onOpenAdmissions,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.statusDenied,
                      ),
                      title: Text(
                        'Logout',
                        style: AppTypography.semiBold(
                          size: 14,
                          color: AppColors.statusDenied,
                        ),
                      ),
                      onTap: () {
                        ref.read(authSessionProvider.notifier).signOut();
                        context.go('/login/super');
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
