import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum AdmissionStatus {
  completed,
  processing,
  denied;

  String get label => switch (this) {
        AdmissionStatus.completed => 'Completed',
        AdmissionStatus.processing => 'Processing',
        AdmissionStatus.denied => 'Denied',
      };
}

class StatusBadge extends StatelessWidget {
  final AdmissionStatus status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color, softBg) = switch (status) {
      AdmissionStatus.completed => ('Completed', AppColors.statusCompleted, AppColors.statusCompletedSoft),
      AdmissionStatus.processing => ('Processing', AppColors.statusProcessing, AppColors.statusProcessingSoft),
      AdmissionStatus.denied => ('Denied', AppColors.statusDenied, AppColors.statusDeniedSoft),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.semiBold(size: 11.5, color: color),
          ),
        ],
      ),
    );
  }
}

/// Indicator pill showing whether an admin or institution login is active or disabled.
class AccessStatusBadge extends StatelessWidget {
  final bool enabled;
  final bool compact;

  const AccessStatusBadge({
    super.key,
    required this.enabled,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = enabled ? AppColors.statusCompleted : AppColors.statusDenied;
    final softBg =
        enabled ? AppColors.statusCompletedSoft : AppColors.statusDeniedSoft;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 10,
        vertical: compact ? 2.5 : 4,
      ),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 6 : 7,
            height: compact ? 6 : 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              enabled ? 'Access Enabled' : 'Access Disabled',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.semiBold(
                size: compact ? 10 : 11,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
