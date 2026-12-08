import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/admin_role.dart';
import '../../../core/state/auth_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/mkc_logo.dart';
import '../../../core/widgets/role_badge.dart';
import '../../../core/widgets/soft_card.dart';

/// Phase 1 authenticated landing view before Phase 2/3/4 dashboards are plugged in.
class RoleHomePreviewScreen extends ConsumerWidget {
  const RoleHomePreviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    if (session == null) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => context.go('/portal'),
            child: const Text('Session expired — Return to Portal'),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: const MkcLogo(crestSize: 48),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SoftCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RoleBadge(role: session.role),
                    const SizedBox(height: 14),
                    Text(
                      'Welcome, ${session.displayName}',
                      style: AppTypography.bold(size: 22, color: primaryText),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      session.email,
                      style: AppTypography.medium(size: 13.5, color: secondaryText),
                    ),
                    if (session.institution != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Institution: ${session.institution!.name}',
                        style: AppTypography.semiBold(size: 13.5, color: AppColors.royalBlue),
                      ),
                    ],
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkInputFill : AppColors.lightBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Phase 1 Authentication Complete — Ready for Phase 2 (Admission Admin), Phase 3 (Institution Admin), and Phase 4 (Super Admin) dashboards.',
                        style: AppTypography.regular(size: 13, color: secondaryText),
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final target = session.role.loginRoute;
                          ref.read(authSessionProvider.notifier).signOut();
                          context.go(target);
                        },
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Logout'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.statusDenied,
                          side: const BorderSide(color: AppColors.statusDenied),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
