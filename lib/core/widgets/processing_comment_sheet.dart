import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/admin_role.dart';
import '../models/admission_models.dart';
import '../state/admissions_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'status_badge.dart';

/// Opens a modal bottom sheet for submitting a daily processing reason comment
/// and inspecting Institution + Admission Admin daily comment history.
Future<void> showDailyProcessingCommentSheet({
  required BuildContext context,
  required AdmissionRecord record,
  required AdminRole actorRole,
  required String? actorInstitutionId,
  required String actorName,
}) async {
  if (record.status != AdmissionStatus.processing) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Daily comments are only required while status is Processing.'),
      ),
    );
    return;
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DailyProcessingCommentSheetBody(
      hostContext: context,
      admissionId: record.admissionId,
      actorRole: actorRole,
      actorInstitutionId: actorInstitutionId,
      actorName: actorName,
    ),
  );
}

/// Opens the daily notifications drawer showing Processing applications that require
/// today's daily comment from [actorRole], alongside completed-today records and optional follow-ups.
Future<void> showDailyProcessingNotificationsSheet({
  required BuildContext context,
  required AdminRole actorRole,
  required String? actorInstitutionId,
  required String actorName,
  List<FollowUpItem> followUpsDue = const [],
  VoidCallback? onOpenFollowUps,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DailyNotificationsSheetBody(
      hostContext: context,
      actorRole: actorRole,
      actorInstitutionId: actorInstitutionId,
      actorName: actorName,
      followUpsDue: followUpsDue,
      onOpenFollowUps: onOpenFollowUps,
    ),
  );
}

/// Compact amber reminder banner displayed on dashboards/lists whenever daily
/// processing reason comments are due today for the active role.
class DailyDueReminderBanner extends StatelessWidget {
  final int dueCount;
  final String roleLabel;
  final VoidCallback onReviewTap;

  const DailyDueReminderBanner({
    super.key,
    required this.dueCount,
    required this.roleLabel,
    required this.onReviewTap,
  });

  @override
  Widget build(BuildContext context) {
    if (dueCount <= 0) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF3A2812)
            : const Color(0xFFFFF8EB),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.statusProcessing.withValues(alpha: isDark ? 0.5 : 0.45),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 440;
          final headerInfo = Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.statusProcessing.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.statusProcessing,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Processing Notification Due ($dueCount)',
                      style: AppTypography.bold(
                        size: 13.5,
                        color: isDark
                            ? AppColors.darkTextPrimary
                            : AppColors.deepNavy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$roleLabel daily reason comment is due today for $dueCount processing admission${dueCount == 1 ? '' : 's'}.',
                      style: AppTypography.regular(
                        size: 12,
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

          final reviewBtn = FilledButton(
            onPressed: onReviewTap,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.statusProcessing,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Comment Now'),
          );

          if (isNarrow) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerInfo,
                const SizedBox(height: 10),
                reviewBtn,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: headerInfo),
              const SizedBox(width: 10),
              reviewBtn,
            ],
          );
        },
      ),
    );
  }
}

/// Reusable compact pill badge showing daily processing comment status on record cards.
class DailyCommentStatusBadge extends StatelessWidget {
  final AdmissionRecord record;
  final AdminRole viewerRole;

  const DailyCommentStatusBadge({
    super.key,
    required this.record,
    required this.viewerRole,
  });

  @override
  Widget build(BuildContext context) {
    if (record.status != AdmissionStatus.processing) {
      return const SizedBox.shrink();
    }

    final now = DateTime.now();
    if (viewerRole == AdminRole.superAdmin) {
      final instDone = record.hasDailyCommentForRoleOnDate(
        AdminRole.institutionAdmin,
        now,
      );
      final admDone = record.hasDailyCommentForRoleOnDate(
        AdminRole.admissionAdmin,
        now,
      );
      final bothDone = instDone && admDone;
      final color = bothDone ? AppColors.statusCompleted : AppColors.statusProcessing;
      final bg = bothDone ? AppColors.statusCompletedSoft : AppColors.statusProcessingSoft;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          'Daily: Inst ${instDone ? "✓" : "Due"} • Adm ${admDone ? "✓" : "Due"}',
          style: AppTypography.semiBold(size: 10.5, color: color),
        ),
      );
    }

    final isDoneToday = record.hasDailyCommentForRoleOnDate(viewerRole, now);
    final color = isDoneToday ? AppColors.statusCompleted : AppColors.admissionYellowDark;
    final bg = isDoneToday ? AppColors.statusCompletedSoft : AppColors.statusProcessingSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isDoneToday ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              isDoneToday ? 'Commented Today' : 'Daily Comment Due',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.semiBold(size: 10.5, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyProcessingCommentSheetBody extends ConsumerStatefulWidget {
  final BuildContext hostContext;
  final String admissionId;
  final AdminRole actorRole;
  final String? actorInstitutionId;
  final String actorName;

  const _DailyProcessingCommentSheetBody({
    required this.hostContext,
    required this.admissionId,
    required this.actorRole,
    required this.actorInstitutionId,
    required this.actorName,
  });

  @override
  ConsumerState<_DailyProcessingCommentSheetBody> createState() =>
      _DailyProcessingCommentSheetBodyState();
}

class _DailyProcessingCommentSheetBodyState
    extends ConsumerState<_DailyProcessingCommentSheetBody> {
  final _commentCtrl = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(admissionsProvider);
    final rec = state.records.firstWhere(
      (r) => r.admissionId == widget.admissionId,
      orElse: () => state.records.first,
    );
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final now = DateTime.now();
    final instDoneToday = rec.hasDailyCommentForRoleOnDate(
      AdminRole.institutionAdmin,
      now,
    );
    final admDoneToday = rec.hasDailyCommentForRoleOnDate(
      AdminRole.admissionAdmin,
      now,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Daily Processing Reason',
                      style: AppTypography.bold(size: 18, color: primaryText),
                    ),
                  ),
                  StatusBadge(status: rec.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${rec.studentName} (${rec.admissionId}) • ${rec.institutionName}',
                style: AppTypography.medium(size: 12.5, color: secondaryText),
              ),
              const SizedBox(height: 14),

              // Two-party daily check tracker
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkInputFill : const Color(0xFFF6F9FE),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's Two-Party Daily Check (${DateFormat('dd MMM yyyy').format(now)})",
                      style: AppTypography.semiBold(size: 12, color: primaryText),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _RoleTodayChip(
                            label: 'Institution',
                            done: instDoneToday,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _RoleTodayChip(
                            label: 'Admission Admin',
                            done: admDoneToday,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: _commentCtrl,
                maxLines: 3,
                onChanged: (_) {
                  if (_errorText != null) setState(() => _errorText = null);
                },
                decoration: InputDecoration(
                  labelText: 'Comment Reason for Processing *',
                  hintText:
                      'e.g. Student requested time until tomorrow for transfer certificate & fee deposit',
                  errorText: _errorText,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    final text = _commentCtrl.text.trim();
                    if (text.isEmpty) {
                      setState(
                        () => _errorText =
                            'Please comment the reason why this admission is still processing.',
                      );
                      return;
                    }
                    final updated = ref
                        .read(admissionsProvider.notifier)
                        .addProcessingComment(
                          admissionId: rec.admissionId,
                          authorRole: widget.actorRole,
                          actorInstitutionId: widget.actorInstitutionId,
                          authorName: widget.actorName,
                          comment: text,
                        );
                    Navigator.pop(context);
                    if (updated != null && widget.hostContext.mounted) {
                      ScaffoldMessenger.of(widget.hostContext).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Daily processing comment saved for ${updated.admissionId}',
                          ),
                          backgroundColor: AppColors.statusCompleted,
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.send_rounded, size: 17),
                  label: const Text('Submit Daily Comment'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.royalBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              if (rec.processingComments.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text(
                  'Processing Comment Log (${rec.processingComments.length})',
                  style: AppTypography.semiBold(size: 13.5, color: primaryText),
                ),
                const SizedBox(height: 8),
                ...rec.processingComments.map(
                  (entry) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkInputFill : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              entry.roleLabel,
                              style: AppTypography.bold(
                                size: 11,
                                color: AppColors.royalBlue,
                              ),
                            ),
                            Text(
                              DateFormat('dd MMM, hh:mm a').format(entry.createdAt),
                              style: AppTypography.regular(
                                size: 11,
                                color: secondaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          entry.comment,
                          style: AppTypography.medium(size: 12.5, color: primaryText),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'By ${entry.authorName}',
                          style: AppTypography.regular(size: 11, color: secondaryText),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleTodayChip extends StatelessWidget {
  final String label;
  final bool done;

  const _RoleTodayChip({required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.statusCompleted : AppColors.admissionYellowDark;
    final bg = done ? AppColors.statusCompletedSoft : AppColors.statusProcessingSoft;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label: ${done ? "Done" : "Due"}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.semiBold(size: 11.5, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyNotificationsSheetBody extends ConsumerWidget {
  final BuildContext hostContext;
  final AdminRole actorRole;
  final String? actorInstitutionId;
  final String actorName;
  final List<FollowUpItem> followUpsDue;
  final VoidCallback? onOpenFollowUps;

  const _DailyNotificationsSheetBody({
    required this.hostContext,
    required this.actorRole,
    required this.actorInstitutionId,
    required this.actorName,
    required this.followUpsDue,
    required this.onOpenFollowUps,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(admissionsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final now = DateTime.now();

    final processingRecords = state.recordsVisibleTo(actorRole).where((r) {
      if (r.status != AdmissionStatus.processing) return false;
      if (actorRole == AdminRole.institutionAdmin && actorInstitutionId != null) {
        return r.institutionId == actorInstitutionId;
      }
      return true;
    }).toList();

    final dueRecords = processingRecords
        .where((r) => !r.hasDailyCommentForRoleOnDate(actorRole, now))
        .toList();
    final commentedTodayRecords = processingRecords
        .where((r) => r.hasDailyCommentForRoleOnDate(actorRole, now))
        .toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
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
            Row(
              children: [
                const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.statusProcessing,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Daily Processing Notifications',
                    style: AppTypography.bold(size: 18, color: primaryText),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Both Institution Admin and Admission Admin must comment the processing reason daily while an admission stays in Processing.',
              style: AppTypography.regular(size: 12.5, color: secondaryText),
            ),
            const SizedBox(height: 16),
            Text(
              'Due Today (${dueRecords.length})',
              style: AppTypography.bold(size: 14, color: primaryText),
            ),
            const SizedBox(height: 8),
            if (dueRecords.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.statusCompletedSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.statusCompleted,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "All daily processing comments for today are submitted.",
                        style: AppTypography.semiBold(
                          size: 12.5,
                          color: AppColors.statusCompleted,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...dueRecords.map((rec) {
                final canCall = rec.phoneNumber.trim().isNotEmpty;
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkInputFill
                        : const Color(0xFFFFFBF2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.statusProcessing.withValues(alpha: 0.4),
                    ),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isCompact = constraints.maxWidth < 480;
                      final details = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${rec.studentName} (${rec.admissionId})',
                            style: AppTypography.semiBold(
                              size: 13.5,
                              color: primaryText,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${rec.courseName} • ${rec.institutionName}',
                            maxLines: isCompact ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.regular(
                              size: 12,
                              color: secondaryText,
                            ),
                          ),
                        ],
                      );

                      final callBtn = OutlinedButton.icon(
                        onPressed: canCall
                            ? () => launchRecordPhoneCall(context, rec)
                            : null,
                        icon: const Icon(Icons.call_rounded, size: 15),
                        label: const Text('Call'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.royalBlue,
                          side: BorderSide(
                            color: AppColors.royalBlue.withValues(alpha: 0.45),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );

                      final commentBtn = FilledButton.icon(
                        onPressed: () {
                          showDailyProcessingCommentSheet(
                            context: context,
                            record: rec,
                            actorRole: actorRole,
                            actorInstitutionId: actorInstitutionId,
                            actorName: actorName,
                          );
                        },
                        icon: const Icon(Icons.comment_outlined, size: 15),
                        label: const Text(
                          'Comment Reason',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      );

                      if (isCompact) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            details,
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                callBtn,
                                const SizedBox(width: 8),
                                Expanded(child: commentBtn),
                              ],
                            ),
                          ],
                        );
                      }

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: details),
                          const SizedBox(width: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [callBtn, commentBtn],
                          ),
                        ],
                      );
                    },
                  ),
                );
              }),

            if (commentedTodayRecords.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Commented Today (${commentedTodayRecords.length})',
                style: AppTypography.bold(size: 14, color: primaryText),
              ),
              const SizedBox(height: 8),
              ...commentedTodayRecords.map((rec) {
                final latestMine = rec.latestCommentForRole(actorRole);
                final canCall = rec.phoneNumber.trim().isNotEmpty;
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkInputFill : const Color(0xFFF6FBF8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.statusCompleted.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${rec.studentName} (${rec.admissionId})',
                              style: AppTypography.semiBold(size: 13, color: primaryText),
                            ),
                          ),
                          DailyCommentStatusBadge(
                            record: rec,
                            viewerRole: actorRole,
                          ),
                        ],
                      ),
                      if (latestMine != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          latestMine.comment,
                          style: AppTypography.regular(size: 12, color: secondaryText),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            onPressed: canCall
                                ? () => launchRecordPhoneCall(context, rec)
                                : null,
                            icon: const Icon(Icons.call_rounded, size: 14),
                            label: const Text('Call'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.royalBlue,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              showDailyProcessingCommentSheet(
                                context: context,
                                record: rec,
                                actorRole: actorRole,
                                actorInstitutionId: actorInstitutionId,
                                actorName: actorName,
                              );
                            },
                            icon: const Icon(Icons.comment_outlined, size: 14),
                            label: const Text('Comment'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.royalBlue,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              visualDensity: VisualDensity.compact,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],

            if (followUpsDue.isNotEmpty && onOpenFollowUps != null) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Follow-ups Due (${followUpsDue.length})',
                      style: AppTypography.bold(size: 14, color: primaryText),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onOpenFollowUps?.call();
                      },
                      child: const Text('View Follow-ups'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Future<void> launchRecordPhoneCall(
  BuildContext context,
  AdmissionRecord record,
) async {
  final phone = record.phoneNumber.trim();
  if (phone.isEmpty) return;
  try {
    final launched = await launchUrl(Uri(scheme: 'tel', path: phone));
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Calling ${record.studentName}: $phone')),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Calling ${record.studentName}: $phone')),
      );
    }
  }
}
