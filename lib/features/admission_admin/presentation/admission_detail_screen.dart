import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../institution_admin/presentation/widgets/status_decision_sheet.dart';
import '../../super_admin/presentation/widgets/admin_credential_sheets.dart';
import 'add_admission_screen.dart';
import 'widgets/download_sheet.dart';

class AdmissionDetailScreen extends ConsumerWidget {
  final String admissionId;

  const AdmissionDetailScreen({super.key, required this.admissionId});

  Future<void> _launchAction(BuildContext context, Uri uri, String fallbackLabel) async {
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fallbackLabel: ${uri.path}')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fallbackLabel: ${uri.path}')),
        );
      }
    }
  }

  Future<void> _scheduleFollowUp(BuildContext context, WidgetRef ref, AdmissionRecord rec) async {
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Set Follow-up Reminder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded, color: AppColors.royalBlue),
                title: Text(DateFormat('EEE, dd MMM yyyy').format(pickedDate)),
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: pickedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 120)),
                  );
                  if (d != null) setState(() => pickedDate = d);
                },
              ),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes',
                  hintText: 'Follow up with student or guardian...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                if (notesCtrl.text.trim().isEmpty) return;
                ref.read(admissionsProvider.notifier).addFollowUp(
                      admissionId: rec.admissionId,
                      studentName: rec.studentName,
                      dueDate: pickedDate,
                      notes: notesCtrl.text,
                    );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Follow-up reminder scheduled')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appState = ref.watch(admissionsProvider);
    final records = appState.records;
    final rec = records.firstWhere(
      (r) => r.admissionId == admissionId,
      orElse: () => records.first,
    );
    final instPhone = appState.resolveInstitutionPhone(rec);
    final adminPhone = appState.resolveAdmissionAdminPhone(rec);
    final session = ref.watch(authSessionProvider);
    final isSuperAdmin = session?.role == AdminRole.superAdmin;
    final isInstitutionAdmin = session?.role == AdminRole.institutionAdmin;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final canContact = rec.status == AdmissionStatus.processing || isSuperAdmin;
    final canCallAdmins =
        isSuperAdmin || rec.status == AdmissionStatus.processing;
    final canEdit = rec.canBeEditedBy(session?.role) &&
        session?.role != AdminRole.institutionAdmin;
    final canUpdateStatus = session?.role == AdminRole.superAdmin ||
        (session?.role == AdminRole.institutionAdmin &&
            session?.institution?.id == rec.institutionId &&
            rec.status != AdmissionStatus.completed);

    return Scaffold(
      appBar: AppBar(
        title: Text(rec.admissionId),
        actions: [
          if (canEdit)
            IconButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditAdmissionScreen(record: rec),
                ),
              ),
              icon: const Icon(Icons.edit_rounded),
              tooltip: 'Edit Application',
            ),
          IconButton(
            onPressed: () => showDownloadSheet(
              context,
              records: [rec],
              downloadedBy: session?.displayName ?? 'Admission Admin',
            ),
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Download Student Record',
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: AppColors.royalBlue.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                rec.admissionId,
                                style: AppTypography.bold(size: 12, color: AppColors.royalBlue),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StatusBadge(status: rec.status),
                                const SizedBox(width: 8),
                                if (canEdit)
                                  OutlinedButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => EditAdmissionScreen(record: rec),
                                      ),
                                    ),
                                    icon: const Icon(Icons.edit_outlined, size: 15),
                                    label: const Text('Edit'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.royalBlue,
                                      side: BorderSide(
                                        color: AppColors.royalBlue.withValues(alpha: 0.35),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      minimumSize: const Size(0, 32),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.darkInputFill
                                          : AppColors.lightBackground,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isDark
                                            ? AppColors.darkBorder
                                            : AppColors.lightBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.lock_outline_rounded,
                                          size: 13.5,
                                          color: secondaryText,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Super Admin Only',
                                          style: AppTypography.semiBold(
                                            size: 11,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        rec.studentName,
                        style: AppTypography.bold(size: 21, color: primaryText),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${rec.educationCategory.label} • ${rec.courseName}',
                        style: AppTypography.medium(size: 13.5, color: secondaryText),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: canContact
                                  ? () => _launchAction(
                                        context,
                                        Uri(scheme: 'tel', path: rec.phoneNumber),
                                        'Call Student',
                                      )
                                  : null,
                              icon: const Icon(Icons.call_rounded, size: 17),
                              label: const Text('Call Student'),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.royalBlue,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: canContact
                                  ? () => _launchAction(
                                        context,
                                        Uri(scheme: 'sms', path: rec.phoneNumber),
                                        'Message Student',
                                      )
                                  : null,
                              icon: const Icon(Icons.message_rounded, size: 17),
                              label: const Text('Message'),
                              style: OutlinedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (canUpdateStatus) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: () => showStatusDecisionSheet(
                              context: context,
                              ref: ref,
                              record: rec,
                              actorRole: session?.role,
                              actorInstitutionId: session?.institution?.id,
                              actorName: session?.displayName ?? 'Institution Admin',
                            ),
                            icon: const Icon(Icons.fact_check_outlined, size: 17),
                            label: const Text('Update Admission Status'),
                          ),
                        ),
                      ],
                      if (session?.role == AdminRole.superAdmin) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => showVisibilityControlSheet(
                              context: context,
                              ref: ref,
                              record: rec,
                            ),
                            icon: Icon(
                              rec.isHiddenAnywhere
                                  ? Icons.visibility_rounded
                                  : Icons.visibility_off_outlined,
                              size: 17,
                            ),
                            label: Text(
                              rec.isHiddenAnywhere
                                  ? '${rec.hiddenAudienceLabel} • Hide / Unhide'
                                  : 'Hide / Unhide Data',
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final deleted = await showDeleteAdmissionDialog(
                                context: context,
                                ref: ref,
                                record: rec,
                              );
                              if (deleted && context.mounted) {
                                Navigator.of(context).pop();
                              }
                            },
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                            ),
                            label: const Text('Delete Admission Enquiry'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.statusDenied,
                              side: BorderSide(
                                color: AppColors.statusDenied
                                    .withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (!canContact) ...[
                        const SizedBox(height: 8),
                        Text(
                          rec.status == AdmissionStatus.completed && !canEdit
                              ? 'Call, message & editing are locked for completed admissions. Only Super Admin can edit.'
                              : 'Call & message actions are disabled because this admission is ${rec.status.name}.',
                          style: AppTypography.regular(size: 11.5, color: secondaryText),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Student & Institution Metadata
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Location & Institution Details',
                        style: AppTypography.semiBold(size: 15, color: primaryText),
                      ),
                      const SizedBox(height: 12),
                      _InfoLine(label: 'Phone', value: rec.phoneNumber),
                      _InfoLine(label: 'Location', value: '${rec.place}, ${rec.district}'),
                      _InfoLine(label: 'State / PIN', value: '${rec.state} — ${rec.pinCode}'),
                      _InfoLine(label: 'Institution', value: rec.institutionName),
                      _InfoLine(label: 'Institution Phone', value: instPhone),
                      _InfoLine(label: 'Handled By', value: rec.handledByName),
                      if (adminPhone.trim().isNotEmpty)
                        _InfoLine(label: 'Admin Phone', value: adminPhone),
                      _InfoLine(
                        label: 'Entered On',
                        value: DateFormat('dd MMM yyyy, hh:mm a').format(rec.createdAt),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (!isInstitutionAdmin) ...[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: canCallAdmins && instPhone.trim().isNotEmpty
                                    ? () => _launchAction(
                                          context,
                                          Uri(scheme: 'tel', path: instPhone),
                                          'Call Institution',
                                        )
                                    : null,
                                icon: const Icon(Icons.call_rounded, size: 16),
                                label: const Text('Call Institution'),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: canCallAdmins && instPhone.trim().isNotEmpty
                                  ? () => _launchAction(
                                        context,
                                        Uri(scheme: 'sms', path: instPhone),
                                        'Message Institution',
                                      )
                                  : null,
                              icon: const Icon(Icons.sms_outlined, size: 16),
                              label: const Text('Message Institution'),
                            ),
                          ),
                        ],
                      ),
                      if (adminPhone.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: canCallAdmins
                                    ? () => _launchAction(
                                          context,
                                          Uri(scheme: 'tel', path: adminPhone),
                                          'Call Admission Admin',
                                        )
                                    : null,
                                icon: const Icon(
                                  Icons.support_agent_rounded,
                                  size: 16,
                                ),
                                label: const Text('Call Admission Admin'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: canCallAdmins
                                    ? () => _launchAction(
                                          context,
                                          Uri(scheme: 'sms', path: adminPhone),
                                          'Message Admission Admin',
                                        )
                                    : null,
                                icon: const Icon(Icons.sms_outlined, size: 16),
                                label: const Text('Message Admission Admin'),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => _scheduleFollowUp(context, ref, rec),
                          icon: const Icon(Icons.event_available_rounded, size: 17),
                          label: const Text('Set Follow-up'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (rec.status == AdmissionStatus.processing) ...[
                  _DailyProcessingDetailCard(
                    record: rec,
                    viewerRole: session?.role ?? AdminRole.admissionAdmin,
                    actorInstitutionId: session?.institution?.id,
                    actorName: session?.displayName ?? 'Admin',
                  ),
                  const SizedBox(height: 14),
                ],

                // Status History Timeline
                SoftCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status Tracking Timeline',
                        style: AppTypography.semiBold(size: 15, color: primaryText),
                      ),
                      const SizedBox(height: 12),
                      ...rec.statusHistory.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 5),
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: AppColors.royalBlue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        StatusBadge(status: entry.status),
                                        Text(
                                          DateFormat('dd MMM, hh:mm a').format(entry.changedAt),
                                          style: AppTypography.regular(
                                            size: 11,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      entry.notes,
                                      style: AppTypography.regular(size: 13, color: primaryText),
                                    ),
                                    Text(
                                      'By ${entry.changedBy}',
                                      style: AppTypography.medium(
                                        size: 11.5,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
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

class _InfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InfoLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: AppTypography.medium(size: 12.5, color: secondaryText)),
          ),
          Expanded(
            child: Text(value, style: AppTypography.semiBold(size: 13, color: primaryText)),
          ),
        ],
      ),
    );
  }
}

class _DailyProcessingDetailCard extends StatelessWidget {
  final AdmissionRecord record;
  final AdminRole viewerRole;
  final String? actorInstitutionId;
  final String actorName;

  const _DailyProcessingDetailCard({
    required this.record,
    required this.viewerRole,
    required this.actorInstitutionId,
    required this.actorName,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final now = DateTime.now();
    final instDone = record.hasDailyCommentForRoleOnDate(
      AdminRole.institutionAdmin,
      now,
    );
    final admDone = record.hasDailyCommentForRoleOnDate(
      AdminRole.admissionAdmin,
      now,
    );
    final canComment = viewerRole == AdminRole.superAdmin ||
        viewerRole == AdminRole.admissionAdmin ||
        (viewerRole == AdminRole.institutionAdmin &&
            actorInstitutionId == record.institutionId);

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.event_repeat_rounded,
                size: 18,
                color: AppColors.statusProcessing,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Daily Processing Reason Comments',
                  style: AppTypography.semiBold(size: 15, color: primaryText),
                ),
              ),
              DailyCommentStatusBadge(
                record: record,
                viewerRole: viewerRole,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Daily reason required from both Institution and Admission Admin while status is Processing.',
            style: AppTypography.regular(size: 12, color: secondaryText),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: instDone
                        ? AppColors.statusCompletedSoft
                        : AppColors.statusProcessingSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Institution: ${instDone ? "Commented Today" : "Due Today"}',
                    style: AppTypography.semiBold(
                      size: 11.5,
                      color: instDone
                          ? AppColors.statusCompleted
                          : AppColors.admissionYellowDark,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: admDone
                        ? AppColors.statusCompletedSoft
                        : AppColors.statusProcessingSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Admission Admin: ${admDone ? "Commented Today" : "Due Today"}',
                    style: AppTypography.semiBold(
                      size: 11.5,
                      color: admDone
                          ? AppColors.statusCompleted
                          : AppColors.admissionYellowDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (canComment) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => showDailyProcessingCommentSheet(
                  context: context,
                  record: record,
                  actorRole: viewerRole,
                  actorInstitutionId: actorInstitutionId,
                  actorName: actorName,
                ),
                icon: const Icon(Icons.add_comment_outlined, size: 17),
                label: const Text('Add Daily Processing Comment'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.statusProcessing,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
          if (record.processingComments.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...record.processingComments.take(5).map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkInputFill
                            : AppColors.lightBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${c.roleLabel} • ${c.authorName}',
                                style: AppTypography.semiBold(
                                  size: 11.5,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                              Text(
                                DateFormat('dd MMM, hh:mm a').format(c.createdAt),
                                style: AppTypography.regular(
                                  size: 11,
                                  color: secondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            c.comment,
                            style: AppTypography.regular(size: 12.5, color: primaryText),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
