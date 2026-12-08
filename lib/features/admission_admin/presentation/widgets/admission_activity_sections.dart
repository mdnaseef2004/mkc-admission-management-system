import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../admission_detail_screen.dart';

/// Shared full-width "Processing Admissions" card with soft amber header,
/// Royal Blue "View All" capsule CTA, and full-width inner enquiry rows.
class ProcessingAdmissionsCard extends StatelessWidget {
  final List<AdmissionRecord> records;
  final VoidCallback onViewAll;
  final ValueChanged<AdmissionRecord>? onRecordTap;
  final AdminRole? viewerRole;
  final ValueChanged<AdmissionRecord>? onDailyCommentTap;
  final ValueChanged<AdmissionRecord>? onCallTap;
  final String emptyText;

  const ProcessingAdmissionsCard({
    super.key,
    required this.records,
    required this.onViewAll,
    this.onRecordTap,
    this.viewerRole,
    this.onDailyCommentTap,
    this.onCallTap,
    this.emptyText = 'No admissions currently in processing.',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return SoftCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.statusProcessing.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.hourglass_bottom_rounded,
                  color: AppColors.statusProcessing,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Processing Admissions',
                  style: AppTypography.semiBold(size: 15.5, color: primaryText),
                ),
              ),
              FilledButton.icon(
                onPressed: onViewAll,
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                label: const Text('View All'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.royalBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ],
          ),
          if (records.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                emptyText,
                style: AppTypography.regular(size: 13, color: secondaryText),
              ),
            )
          else
            ...records.map((rec) {
              return InkWell(
                onTap: () {
                  if (onRecordTap != null) {
                    onRecordTap!(rec);
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            AdmissionDetailScreen(admissionId: rec.admissionId),
                      ),
                    );
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkInputFill : const Color(0xFFF8FAFE),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: AppColors.statusProcessing,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${rec.studentName} (${rec.admissionId})',
                                  style: AppTypography.semiBold(
                                    size: 13,
                                    color: primaryText,
                                  ),
                                ),
                                Text(
                                  '${rec.courseName} • ${rec.institutionName}',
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
                          const SizedBox(width: 10),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 13,
                                color: AppColors.royalBlue,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                DateFormat('MMM d').format(rec.createdAt),
                                style: AppTypography.semiBold(
                                  size: 12,
                                  color: primaryText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (viewerRole != null ||
                          onDailyCommentTap != null ||
                          onCallTap != null) ...[
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 22),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (viewerRole != null)
                                DailyCommentStatusBadge(
                                  record: rec,
                                  viewerRole: viewerRole!,
                                ),
                              if (onCallTap != null &&
                                  rec.phoneNumber.trim().isNotEmpty)
                                _ActivityActionPill(
                                  icon: Icons.call_rounded,
                                  label: 'Call',
                                  color: AppColors.statusCompleted,
                                  onTap: () => onCallTap!(rec),
                                ),
                              if (onDailyCommentTap != null)
                                _ActivityActionPill(
                                  icon: Icons.comment_outlined,
                                  label: 'Comment',
                                  color: AppColors.royalBlue,
                                  onTap: () => onDailyCommentTap!(rec),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// Shared full-width "Recent Admissions" section header + stacked white SoftCard tiles.
class RecentAdmissionsSection extends StatelessWidget {
  final List<AdmissionRecord> records;
  final VoidCallback onViewAll;
  final String title;
  final String emptyText;
  final ValueChanged<AdmissionRecord>? onCallTap;
  final ValueChanged<AdmissionRecord>? onCommentTap;

  const RecentAdmissionsSection({
    super.key,
    required this.records,
    required this.onViewAll,
    this.title = 'Recent Admissions',
    this.emptyText = 'No admissions recorded yet.',
    this.onCallTap,
    this.onCommentTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTypography.semiBold(size: 16, color: primaryText),
              ),
            ),
            TextButton(
              onPressed: onViewAll,
              child: Text(
                'View All',
                style: AppTypography.semiBold(size: 12.5, color: AppColors.royalBlue),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (records.isEmpty)
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              emptyText,
              style: AppTypography.regular(size: 13, color: secondaryText),
            ),
          )
        else
          ...records.map(
            (rec) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _RecentAdmissionTile(
                record: rec,
                onCallTap: onCallTap,
                onCommentTap: onCommentTap,
              ),
            ),
          ),
      ],
    );
  }
}

class _RecentAdmissionTile extends StatelessWidget {
  final AdmissionRecord record;
  final ValueChanged<AdmissionRecord>? onCallTap;
  final ValueChanged<AdmissionRecord>? onCommentTap;

  const _RecentAdmissionTile({
    required this.record,
    this.onCallTap,
    this.onCommentTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final initials = record.studentName
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0] : '')
        .join()
        .toUpperCase();
    final canCall = onCallTap != null && record.phoneNumber.trim().isNotEmpty;

    return SoftCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdmissionDetailScreen(admissionId: record.admissionId),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.royalBlue.withValues(alpha: 0.12),
                child: Text(
                  initials,
                  style: AppTypography.bold(size: 13, color: AppColors.royalBlue),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.studentName,
                      style: AppTypography.semiBold(size: 14, color: primaryText),
                    ),
                    Text(
                      '${record.courseName} • ${record.place}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.regular(size: 12, color: secondaryText),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusBadge(status: record.status),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMM').format(record.createdAt),
                    style: AppTypography.medium(size: 11, color: secondaryText),
                  ),
                ],
              ),
            ],
          ),
          if (canCall || onCommentTap != null) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 56),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (canCall)
                    _ActivityActionPill(
                      icon: Icons.call_rounded,
                      label: 'Call',
                      color: AppColors.statusCompleted,
                      onTap: () => onCallTap!(record),
                    ),
                  if (onCommentTap != null)
                    _ActivityActionPill(
                      icon: Icons.comment_outlined,
                      label: 'Comment',
                      color: AppColors.royalBlue,
                      onTap: () => onCommentTap!(record),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActivityActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActivityActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: color),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.semiBold(size: 11, color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
