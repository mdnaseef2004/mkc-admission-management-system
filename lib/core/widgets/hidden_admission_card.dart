import 'package:flutter/material.dart';
import '../models/admission_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'soft_card.dart';
import 'status_badge.dart';

/// Redacted card shown in Admission Admin and Institution Admin record lists when
/// Super Admin has hidden an enquiry's details while preserving total and status counts.
class HiddenAdmissionNoticeCard extends StatelessWidget {
  final AdmissionRecord record;
  final bool showInstitution;

  const HiddenAdmissionNoticeCard({
    super.key,
    required this.record,
    this.showInstitution = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final subtitleParts = <String>[
      record.courseName,
      if (showInstitution && record.institutionName.trim().isNotEmpty)
        record.institutionName,
    ];

    return SoftCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.deepNavy.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  record.admissionId,
                  style: AppTypography.semiBold(
                    size: 11.5,
                    color: primaryText,
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusBadge(status: record.status),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.statusDeniedSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.visibility_off_outlined,
                          size: 13,
                          color: AppColors.statusDenied,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Hidden',
                          style: AppTypography.semiBold(
                            size: 11,
                            color: AppColors.statusDenied,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkInputFill
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.statusDeniedSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.lock_person_outlined,
                    size: 18,
                    color: AppColors.statusDenied,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'This data has been hidden by the Super Admin',
                        style: AppTypography.semiBold(
                          size: 13,
                          color: primaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.regular(
                          size: 12,
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
