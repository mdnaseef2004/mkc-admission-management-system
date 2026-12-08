import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/admin_role.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/mkc_backdrop.dart';
import '../../../core/widgets/mkc_logo.dart';

class RoleSelectorScreen extends ConsumerWidget {
  const RoleSelectorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Scaffold(
      body: MkcBackdrop(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Official Lockup: [Emblem] | MKC ADMISSION / gateway to success
                        const MkcLogo(
                          lockup: true,
                          crestSize: 78,
                        ),
                        const SizedBox(height: 28),

                        // Centered Two-Tone Title: "Choose Your Admin Portal"
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'Choose Your ',
                                style: AppTypography.bold(size: 28, color: primaryText),
                              ),
                              TextSpan(
                                text: 'Admin Portal',
                                style: AppTypography.bold(
                                  size: 28,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: Text(
                            'Select your assigned Markaz Knowledge City administrative role to sign in.',
                            textAlign: TextAlign.center,
                            style: AppTypography.regular(size: 14, color: secondaryText),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // 3 Role Cards with Left Coloured Accent Bar
                        for (final role in AdminRole.values) ...[
                          _ReferenceRoleCard(role: role),
                          const SizedBox(height: 14),
                        ],
                        const SizedBox(height: 16),

                        // Footer Security Badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.royalBlue.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.verified_user_rounded,
                                size: 15,
                                color: AppColors.royalBlue,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: 'Accounts are provisioned securely by ',
                                      style: AppTypography.regular(
                                        size: 12.5,
                                        color: secondaryText,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'Super Admin',
                                      style: AppTypography.bold(
                                        size: 12.5,
                                        color: primaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceRoleCard extends StatelessWidget {
  final AdminRole role;

  const _ReferenceRoleCard({required this.role});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final icon = switch (role) {
      AdminRole.admissionAdmin => Icons.groups_rounded,
      AdminRole.institutionAdmin => Icons.account_balance_rounded,
      AdminRole.superAdmin => Icons.verified_user_rounded,
    };

    final accent = role.identityColor;
    final softBg = isDark ? accent.withValues(alpha: 0.18) : role.softTint;

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder.withValues(alpha: 0.9),
        ),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : AppColors.deepNavy)
                .withValues(alpha: isDark ? 0.28 : 0.05),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => context.push(role.loginRoute),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Left Coloured Accent Stripe
                  Container(
                    width: 5,
                    color: accent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      child: Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: softBg,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(icon, color: accent, size: 26),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  role.title,
                                  style: AppTypography.bold(size: 16.5, color: primaryText),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  role.subtitle,
                                  style: AppTypography.regular(
                                    size: 12.5,
                                    color: secondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: softBg,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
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
