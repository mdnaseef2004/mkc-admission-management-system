import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/models/admin_role.dart';
import '../../../core/models/admission_models.dart';
import '../../../core/state/admissions_provider.dart';
import '../../../core/state/daily_report_mailer_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/soft_card.dart';
import '../../admission_admin/services/export_saver.dart';
import '../../admission_admin/services/export_service.dart';

/// Super Admin control center for automated daily 11:59 PM Processing-only
/// PDF reports scoped per institution and mailed from admission@markazknowledgecity.com.
class DailyMailReportsScreen extends ConsumerWidget {
  const DailyMailReportsScreen({super.key});

  Future<void> _saveAndNotifyPdf(
    BuildContext context, {
    required Uint8List bytes,
    required String fileName,
  }) async {
    final msg = await saveExportBytes(
      bytes: bytes,
      fileName: fileName,
      mimeType: 'application/pdf',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$fileName: $msg'),
        backgroundColor: AppColors.statusCompleted,
      ),
    );
  }

  Future<void> _downloadInstitutionPdf(
    BuildContext context,
    InstitutionItem inst,
    List<AdmissionRecord> allRecords, {
    DailyReportDispatchItem? existingLog,
  }) async {
    final now = DateTime.now();
    final bytes = existingLog?.pdfBytes ??
        await AdmissionExportService.buildInstitutionProcessingPdfBytes(
          institution: inst,
          allRecords: allRecords,
          senderEmail: kDailyReportSenderEmail,
          reportDate: now,
        );
    final fileName = existingLog?.pdfFileName ??
        'MKC_${inst.shortCode}_Processing_Report_${DateFormat('yyyyMMdd').format(now)}.pdf';

    if (!context.mounted) return;
    await _saveAndNotifyPdf(context, bytes: bytes, fileName: fileName);
  }

  Future<void> _downloadSuperAdminPdf(
    BuildContext context,
    SuperAdminDailySummaryData summary, {
    SuperAdminDailyDispatchItem? existingReport,
  }) async {
    final now = DateTime.now();
    final bytes = existingReport?.pdfBytes ??
        await AdmissionExportService.buildSuperAdminDailyReportPdfBytes(
          summary: summary,
          senderEmail: kDailyReportSenderEmail,
          recipientEmail: kSuperAdminReportRecipientEmail,
        );
    final fileName = existingReport?.pdfFileName ??
        'MKC_SuperAdmin_Daily_Summary_${DateFormat('yyyyMMdd').format(now)}.pdf';

    if (!context.mounted) return;
    await _saveAndNotifyPdf(context, bytes: bytes, fileName: fileName);
  }

  Future<void> _openMailUri(
    BuildContext context, {
    required Uri uri,
    required String senderEmail,
    required String recipientEmail,
    required String pdfFileName,
  }) async {
    try {
      final launched = await launchUrl(uri);
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Prepared email from $senderEmail to $recipientEmail ($pdfFileName)',
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Prepared email from $senderEmail to $recipientEmail ($pdfFileName)',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final admissions = ref.watch(admissionsProvider);
    final mailer = ref.watch(dailyReportMailerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final liveSummary = mailer.latestSuperAdminReport?.summary ??
        AdmissionExportService.buildSuperAdminDailySummaryData(
          records: admissions.records,
          institutions: admissions.institutions,
          admissionAdmins: admissions.admissionAdmins,
        );
    final latestSuper = mailer.latestSuperAdminReport;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Mail Reports (11:59 PM)'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.royalBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.schedule_send_rounded,
                        color: AppColors.royalBlue,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Processing PDF Mailer',
                            style: AppTypography.bold(size: 16.5, color: primaryText),
                          ),
                          Text(
                            'From: $kDailyReportSenderEmail',
                            style: AppTypography.semiBold(
                              size: 12.5,
                              color: AppColors.royalBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: mailer.autoScheduleEnabled,
                    onChanged: (v) => ref
                        .read(dailyReportMailerProvider.notifier)
                        .toggleAutoSchedule(v),
                    title: Text(
                      'Auto-Schedule Every Day at 11:59 PM',
                      style: AppTypography.semiBold(size: 13.5, color: primaryText),
                    ),
                    subtitle: Text(
                      mailer.autoScheduleEnabled
                          ? 'Next scheduled run: ${DateFormat('dd MMM yyyy, hh:mm a').format(mailer.nextScheduledRun)}'
                          : 'Daily 11:59 PM schedule paused',
                      style: AppTypography.regular(size: 12, color: secondaryText),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: const [
                    _ScopeBadge(label: 'Only Processing Status'),
                    _ScopeBadge(label: 'Institution-Specific Only'),
                    _ScopeBadge(label: 'PDF Attached'),
                    _ScopeBadge(label: 'Includes Daily Comments'),
                  ],
                ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkInputFill
                        : const Color(0xFFF6F9FE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Each institution receives only its own Processing admissions and daily reason comments as an attached PDF. In this client-only web build, reports run locally in the mail queue with 1-click PDF export and mail draft launch; unattended SMTP delivery requires connecting a server relay.',
                    style: AppTypography.regular(size: 11.5, color: secondaryText),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: mailer.isDispatching
                        ? null
                        : () async {
                            final batch = await ref
                                .read(dailyReportMailerProvider.notifier)
                                .dispatchDailyProcessingReports(
                                  byRole: AdminRole.superAdmin,
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Generated Super Admin Daily Summary PDF & ${batch.length} institution Processing PDFs from $kDailyReportSenderEmail.',
                                ),
                                backgroundColor: AppColors.statusCompleted,
                              ),
                            );
                          },
                    icon: const Icon(Icons.send_rounded, size: 17),
                    label: Text(
                      mailer.isDispatching
                          ? 'Generating Daily PDFs...'
                          : 'Generate & Queue Daily Reports Now',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.royalBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Super Admin Daily Report (Institution Status + Admission Admin Daily & Total Enquiries)
          Text(
            'Super Admin Daily Summary Report',
            style: AppTypography.bold(size: 15.5, color: primaryText),
          ),
          const SizedBox(height: 4),
          Text(
            'Mailed from $kDailyReportSenderEmail to $kSuperAdminReportRecipientEmail with Institution statuses & Admission Admin enquiry counts.',
            style: AppTypography.regular(size: 12, color: secondaryText),
          ),
          const SizedBox(height: 10),
          SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: AppColors.violet.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.analytics_rounded,
                        color: AppColors.violet,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Admission Admin & Institution Daily Report',
                            style: AppTypography.bold(
                              size: 14.5,
                              color: primaryText,
                            ),
                          ),
                          Text(
                            'To: $kSuperAdminReportRecipientEmail • From: $kDailyReportSenderEmail',
                            style: AppTypography.medium(
                              size: 12,
                              color: AppColors.violet,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _SummaryStatPill(
                      label: 'Daily Enquiries',
                      value: '${liveSummary.dailyEnquiries}',
                      color: AppColors.royalBlue,
                    ),
                    _SummaryStatPill(
                      label: 'Total Enquiries',
                      value: '${liveSummary.totalEnquiries}',
                      color: AppColors.violet,
                    ),
                    _SummaryStatPill(
                      label: 'Completed',
                      value: '${liveSummary.completedCount}',
                      color: AppColors.statusCompleted,
                    ),
                    _SummaryStatPill(
                      label: 'Processing',
                      value: '${liveSummary.processingCount}',
                      color: AppColors.admissionYellowDark,
                    ),
                    _SummaryStatPill(
                      label: 'Denied',
                      value: '${liveSummary.deniedCount}',
                      color: AppColors.statusDenied,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'From Admission Admins (Daily & Total Enquiries)',
                  style: AppTypography.semiBold(size: 13, color: primaryText),
                ),
                const SizedBox(height: 6),
                ...liveSummary.admissionAdminRows.map(
                  (row) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkInputFill
                          : const Color(0xFFF6F9FE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${row.name} (${row.email})',
                          style: AppTypography.semiBold(
                            size: 12,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          'Daily: ${row.dailyEnquiries} • Total: ${row.totalEnquiries} (Done: ${row.completedCount}, Proc: ${row.processingCount}, Denied: ${row.deniedCount})',
                          style: AppTypography.medium(
                            size: 11.5,
                            color: AppColors.royalBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'From Institutions (Admission Status & Enquiries)',
                  style: AppTypography.semiBold(size: 13, color: primaryText),
                ),
                const SizedBox(height: 6),
                ...liveSummary.institutionRows.map(
                  (row) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkInputFill
                          : const Color(0xFFF8FAFE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          '${row.shortCode} • ${row.institutionName}',
                          style: AppTypography.semiBold(
                            size: 12,
                            color: primaryText,
                          ),
                        ),
                        Text(
                          'Enquiries: ${row.totalEnquiries} (Daily: ${row.dailyEnquiries}) • Completed: ${row.completedCount} • Processing: ${row.processingCount} • Denied: ${row.deniedCount}',
                          style: AppTypography.medium(
                            size: 11.5,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (latestSuper != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Latest Super Admin PDF: ${latestSuper.pdfFileName} (${latestSuper.triggerType})',
                    style: AppTypography.semiBold(
                      size: 11.5,
                      color: AppColors.statusCompleted,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _downloadSuperAdminPdf(
                        context,
                        liveSummary,
                        existingReport: latestSuper,
                      ),
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                      label: const Text('Download Super Admin PDF'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () async {
                        var report = latestSuper;
                        report ??= await ref
                            .read(dailyReportMailerProvider.notifier)
                            .dispatchSuperAdminDailyReport(
                              byRole: AdminRole.superAdmin,
                            );
                        if (report != null && context.mounted) {
                          await _openMailUri(
                            context,
                            uri: report.buildMailtoUri(),
                            senderEmail: report.senderEmail,
                            recipientEmail: report.recipientEmail,
                            pdfFileName: report.pdfFileName,
                          );
                        }
                      },
                      icon: const Icon(Icons.mail_outline_rounded, size: 16),
                      label: const Text('Mail Super Admin Report'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          Text(
            'Per-Institution Processing Reports (${admissions.institutions.length})',
            style: AppTypography.bold(size: 15.5, color: primaryText),
          ),
          const SizedBox(height: 4),
          Text(
            mailer.lastRunAt != null
                ? 'Last dispatch batch: ${DateFormat('dd MMM yyyy, hh:mm a').format(mailer.lastRunAt!)}'
                : 'Previewing live per-institution Processing queues for 11:59 PM delivery.',
            style: AppTypography.regular(size: 12, color: secondaryText),
          ),
          const SizedBox(height: 10),
          ...admissions.institutions.map((inst) {
            final scoped = AdmissionExportService.processingRecordsForInstitution(
              institution: inst,
              allRecords: admissions.records,
            );
            final commentCount = scoped.fold<int>(
              0,
              (sum, r) => sum + r.processingComments.length,
            );
            final latestLog = mailer.dispatchLogs
                .cast<DailyReportDispatchItem?>()
                .firstWhere(
                  (d) => d?.institutionId == inst.id,
                  orElse: () => null,
                );

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: inst.crestColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: Text(
                              inst.shortCode,
                              style: AppTypography.bold(
                                size: 11.5,
                                color: inst.crestColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inst.name,
                                style: AppTypography.bold(
                                  size: 14.5,
                                  color: primaryText,
                                ),
                              ),
                              Text(
                                'To: ${inst.email}',
                                style: AppTypography.medium(
                                  size: 12,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.statusProcessingSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${scoped.length} Processing',
                            style: AppTypography.semiBold(
                              size: 11,
                              color: AppColors.admissionYellowDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'From: $kDailyReportSenderEmail • $commentCount daily comments included • Status: Processing only',
                      style: AppTypography.regular(size: 12, color: secondaryText),
                    ),
                    if (latestLog != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Latest PDF: ${latestLog.pdfFileName} (${latestLog.triggerType})',
                        style: AppTypography.semiBold(
                          size: 11.5,
                          color: AppColors.statusCompleted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _downloadInstitutionPdf(
                            context,
                            inst,
                            admissions.records,
                            existingLog: latestLog,
                          ),
                          icon: const Icon(Icons.picture_as_pdf_rounded, size: 16),
                          label: const Text('Download PDF'),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            var targetLog = latestLog;
                            if (targetLog == null) {
                              final batch = await ref
                                  .read(dailyReportMailerProvider.notifier)
                                  .dispatchDailyProcessingReports(
                                    byRole: AdminRole.superAdmin,
                                  );
                              targetLog = batch
                                  .cast<DailyReportDispatchItem?>()
                                  .firstWhere(
                                    (b) => b?.institutionId == inst.id,
                                    orElse: () => null,
                                  );
                            }
                            if (targetLog != null && context.mounted) {
                              await _openMailUri(
                                context,
                                uri: targetLog.buildMailtoUri(),
                                senderEmail: targetLog.senderEmail,
                                recipientEmail: targetLog.recipientEmail,
                                pdfFileName: targetLog.pdfFileName,
                              );
                            }
                          },
                          icon: const Icon(Icons.mail_outline_rounded, size: 16),
                          label: const Text('Open Mail Draft'),
                        ),
                      ],
                    ),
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

class _ScopeBadge extends StatelessWidget {
  final String label;

  const _ScopeBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.royalBlue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: AppTypography.semiBold(size: 11, color: AppColors.royalBlue),
      ),
    );
  }
}

class _SummaryStatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryStatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label: $value',
        style: AppTypography.semiBold(size: 11.5, color: color),
      ),
    );
  }
}
