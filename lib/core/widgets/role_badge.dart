import 'package:flutter/material.dart';
import '../models/admin_role.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class RoleBadge extends StatelessWidget {
  final AdminRole role;

  const RoleBadge({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = role == AdminRole.admissionAdmin && !isDark
        ? AppColors.admissionYellowDark
        : role.identityColor;
    final bg = isDark
        ? role.identityColor.withValues(alpha: 0.18)
        : role.softTint;

    final icon = switch (role) {
      AdminRole.admissionAdmin => Icons.person_add_alt_1_rounded,
      AdminRole.institutionAdmin => Icons.apartment_rounded,
      AdminRole.superAdmin => Icons.verified_user_rounded,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: role.identityColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Text(
            role.title,
            style: AppTypography.semiBold(size: 12, color: fg),
          ),
        ],
      ),
    );
  }
}
