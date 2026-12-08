import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../features/admission_admin/services/export_service.dart';
import '../models/admin_role.dart';
import '../models/admission_models.dart';
import 'admissions_provider.dart';

const String kDailyReportSenderEmail = 'admission@markazknowledgecity.com';
const String kSuperAdminReportRecipientEmail = 'superadmin@mkc.edu';

/// Computes the next daily 11:59 PM (23:59) schedule timestamp relative to [from].
DateTime computeNextElevenFiftyNinePm(DateTime from) {
  final todayAt1159 = DateTime(from.year, from.month, from.day, 23, 59);
  if (from.isBefore(todayAt1159)) {
    return todayAt1159;
  }
  return DateTime(from.year, from.month, from.day + 1, 23, 59);
}

class DailyReportDispatchItem {
  final String id;
  final String institutionId;
  final String institutionName;
  final String institutionShortCode;
  final String recipientEmail;
  final String senderEmail;
  final DateTime dispatchedAt;
  final int processingCount;
  final int commentCount;
  final String pdfFileName;
  final Uint8List pdfBytes;
  final String emailSubject;
  final String emailBody;
  final String triggerType;

  const DailyReportDispatchItem({
    required this.id,
    required this.institutionId,
    required this.institutionName,
    required this.institutionShortCode,
    required this.recipientEmail,
    required this.senderEmail,
    required this.dispatchedAt,
    required this.processingCount,
    required this.commentCount,
    required this.pdfFileName,
    required this.pdfBytes,
    required this.emailSubject,
    required this.emailBody,
    required this.triggerType,
  });

  Uri buildMailtoUri() {
    return Uri(
      scheme: 'mailto',
      path: recipientEmail,
      query: 'subject=${Uri.encodeComponent(emailSubject)}&body=${Uri.encodeComponent(emailBody)}',
    );
  }
}

class SuperAdminDailyDispatchItem {
  final String id;
  final String senderEmail;
  final String recipientEmail;
  final DateTime dispatchedAt;
  final SuperAdminDailySummaryData summary;
  final String pdfFileName;
  final Uint8List pdfBytes;
  final String emailSubject;
  final String emailBody;
  final String triggerType;

  const SuperAdminDailyDispatchItem({
    required this.id,
    required this.senderEmail,
    required this.recipientEmail,
    required this.dispatchedAt,
    required this.summary,
    required this.pdfFileName,
    required this.pdfBytes,
    required this.emailSubject,
    required this.emailBody,
    required this.triggerType,
  });

  Uri buildMailtoUri() {
    return Uri(
      scheme: 'mailto',
      path: recipientEmail,
      query: 'subject=${Uri.encodeComponent(emailSubject)}&body=${Uri.encodeComponent(emailBody)}',
    );
  }
}

class DailyReportMailerState {
  final bool autoScheduleEnabled;
  final DateTime nextScheduledRun;
  final DateTime? lastRunAt;
  final bool isDispatching;
  final List<DailyReportDispatchItem> dispatchLogs;
  final SuperAdminDailyDispatchItem? latestSuperAdminReport;

  const DailyReportMailerState({
    required this.autoScheduleEnabled,
    required this.nextScheduledRun,
    this.lastRunAt,
    this.isDispatching = false,
    this.dispatchLogs = const [],
    this.latestSuperAdminReport,
  });

  DailyReportMailerState copyWith({
    bool? autoScheduleEnabled,
    DateTime? nextScheduledRun,
    DateTime? lastRunAt,
    bool? isDispatching,
    List<DailyReportDispatchItem>? dispatchLogs,
    SuperAdminDailyDispatchItem? latestSuperAdminReport,
  }) {
    return DailyReportMailerState(
      autoScheduleEnabled: autoScheduleEnabled ?? this.autoScheduleEnabled,
      nextScheduledRun: nextScheduledRun ?? this.nextScheduledRun,
      lastRunAt: lastRunAt ?? this.lastRunAt,
      isDispatching: isDispatching ?? this.isDispatching,
      dispatchLogs: dispatchLogs ?? this.dispatchLogs,
      latestSuperAdminReport:
          latestSuperAdminReport ?? this.latestSuperAdminReport,
    );
  }
}

class DailyReportMailerNotifier extends Notifier<DailyReportMailerState> {
  Timer? _timer;

  bool get _allowBackgroundTimer =>
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  DailyReportMailerState build() {
    ref.onDispose(() => _timer?.cancel());
    final now = DateTime.now();
    final nextRun = computeNextElevenFiftyNinePm(now);
    if (_allowBackgroundTimer) {
      _armTimer(nextRun, now);
    }
    return DailyReportMailerState(
      autoScheduleEnabled: true,
      nextScheduledRun: nextRun,
    );
  }

  void _armTimer(DateTime nextRun, DateTime now) {
    _timer?.cancel();
    final delay = nextRun.difference(now);
    if (delay.isNegative) return;
    _timer = Timer(delay, () async {
      await _runInternalDispatch(triggerType: 'Auto 11:59 PM');
      final after = DateTime.now();
      final upcoming = computeNextElevenFiftyNinePm(after);
      state = state.copyWith(nextScheduledRun: upcoming);
      if (state.autoScheduleEnabled && _allowBackgroundTimer) {
        _armTimer(upcoming, after);
      }
    });
  }

  void toggleAutoSchedule(bool enabled) {
    final now = DateTime.now();
    final nextRun = computeNextElevenFiftyNinePm(now);
    if (enabled && _allowBackgroundTimer) {
      _armTimer(nextRun, now);
    } else {
      _timer?.cancel();
      _timer = null;
    }
    state = state.copyWith(
      autoScheduleEnabled: enabled,
      nextScheduledRun: nextRun,
    );
  }

  /// Generates & prepares isolated Processing-only PDF reports + mail payloads
  /// for every registered institution. Restricted to [AdminRole.superAdmin].
  Future<List<DailyReportDispatchItem>> dispatchDailyProcessingReports({
    required AdminRole? byRole,
    DateTime? at,
  }) async {
    if (byRole != AdminRole.superAdmin) return const [];
    return _runInternalDispatch(triggerType: 'Manual Dispatch', at: at);
  }

  Future<List<DailyReportDispatchItem>> _runInternalDispatch({
    required String triggerType,
    DateTime? at,
  }) async {
    final now = at ?? DateTime.now();
    state = state.copyWith(isDispatching: true);

    final admissions = ref.read(admissionsProvider);
    final dateTag = DateFormat('yyyyMMdd').format(now);
    final humanDate = DateFormat('dd MMM yyyy').format(now);
    final batch = <DailyReportDispatchItem>[];

    for (final inst in admissions.institutions) {
      final scoped = AdmissionExportService.processingRecordsForInstitution(
        institution: inst,
        allRecords: admissions.records,
      );
      final pdfBytes = await AdmissionExportService.buildInstitutionProcessingPdfBytes(
        institution: inst,
        allRecords: admissions.records,
        senderEmail: kDailyReportSenderEmail,
        reportDate: now,
      );
      final totalComments = scoped.fold<int>(
        0,
        (sum, r) => sum + r.processingComments.length,
      );
      final pdfFileName =
          'MKC_${inst.shortCode}_Processing_Report_$dateTag.pdf';
      final emailSubject =
          'MKC Daily Processing Admissions Report ($humanDate) - ${inst.shortCode}';
      final emailBody = _buildInstitutionEmailBody(
        inst: inst,
        scopedRecords: scoped,
        humanDate: humanDate,
        pdfFileName: pdfFileName,
      );

      batch.add(
        DailyReportDispatchItem(
          id: 'mail-${inst.id}-${now.microsecondsSinceEpoch}',
          institutionId: inst.id,
          institutionName: inst.name,
          institutionShortCode: inst.shortCode,
          recipientEmail: inst.email,
          senderEmail: kDailyReportSenderEmail,
          dispatchedAt: now,
          processingCount: scoped.length,
          commentCount: totalComments,
          pdfFileName: pdfFileName,
          pdfBytes: pdfBytes,
          emailSubject: emailSubject,
          emailBody: emailBody,
          triggerType: triggerType,
        ),
      );
    }

    final superReport = await _buildSuperAdminDispatchItem(
      admissions: admissions,
      now: now,
      dateTag: dateTag,
      humanDate: humanDate,
      triggerType: triggerType,
    );

    final mergedLogs = [...batch, ...state.dispatchLogs].take(60).toList();
    state = state.copyWith(
      isDispatching: false,
      lastRunAt: now,
      dispatchLogs: mergedLogs,
      latestSuperAdminReport: superReport,
    );
    return batch;
  }

  /// Generates & stores the Super Admin Daily Summary PDF & email draft
  /// covering Institution statuses/enquiries and Admission Admin daily & total enquiry counts.
  Future<SuperAdminDailyDispatchItem?> dispatchSuperAdminDailyReport({
    required AdminRole? byRole,
    DateTime? at,
  }) async {
    if (byRole != AdminRole.superAdmin) return null;
    final now = at ?? DateTime.now();
    state = state.copyWith(isDispatching: true);
    final superReport = await _buildSuperAdminDispatchItem(
      admissions: ref.read(admissionsProvider),
      now: now,
      dateTag: DateFormat('yyyyMMdd').format(now),
      humanDate: DateFormat('dd MMM yyyy').format(now),
      triggerType: 'Manual Dispatch',
    );
    state = state.copyWith(
      isDispatching: false,
      lastRunAt: now,
      latestSuperAdminReport: superReport,
    );
    return superReport;
  }

  Future<SuperAdminDailyDispatchItem> _buildSuperAdminDispatchItem({
    required AdmissionsState admissions,
    required DateTime now,
    required String dateTag,
    required String humanDate,
    required String triggerType,
  }) async {
    final summary = AdmissionExportService.buildSuperAdminDailySummaryData(
      records: admissions.records,
      institutions: admissions.institutions,
      admissionAdmins: admissions.admissionAdmins,
      reportDate: now,
    );
    final pdfFileName = 'MKC_SuperAdmin_Daily_Summary_$dateTag.pdf';
    final pdfBytes =
        await AdmissionExportService.buildSuperAdminDailyReportPdfBytes(
      summary: summary,
      senderEmail: kDailyReportSenderEmail,
      recipientEmail: kSuperAdminReportRecipientEmail,
    );

    final body = StringBuffer()
      ..writeln('From: $kDailyReportSenderEmail')
      ..writeln('To: $kSuperAdminReportRecipientEmail')
      ..writeln('Subject Date: $humanDate (Daily Summary at 11:59 PM)')
      ..writeln('Attachment PDF: $pdfFileName')
      ..writeln('')
      ..writeln(
        'OVERALL ENQUIRIES: Daily=${summary.dailyEnquiries} | Total=${summary.totalEnquiries} | Completed=${summary.completedCount} | Processing=${summary.processingCount} | Denied=${summary.deniedCount}',
      )
      ..writeln('')
      ..writeln('FROM INSTITUTIONS (Status & Enquiries):');

    for (final inst in summary.institutionRows) {
      body.writeln(
        '- ${inst.institutionName} (${inst.shortCode}): Total=${inst.totalEnquiries} (Daily=${inst.dailyEnquiries}) | Completed=${inst.completedCount} | Processing=${inst.processingCount} | Denied=${inst.deniedCount}',
      );
    }

    body
      ..writeln('')
      ..writeln('FROM ADMISSION ADMINS (Daily & Total Enquiry Counts):');

    for (final admin in summary.admissionAdminRows) {
      body.writeln(
        '- ${admin.name} (${admin.email}): Daily Enquiries=${admin.dailyEnquiries} | Total Enquiries=${admin.totalEnquiries} (Completed=${admin.completedCount}, Processing=${admin.processingCount}, Denied=${admin.deniedCount})',
      );
    }

    return SuperAdminDailyDispatchItem(
      id: 'super-mail-${now.microsecondsSinceEpoch}',
      senderEmail: kDailyReportSenderEmail,
      recipientEmail: kSuperAdminReportRecipientEmail,
      dispatchedAt: now,
      summary: summary,
      pdfFileName: pdfFileName,
      pdfBytes: pdfBytes,
      emailSubject: 'MKC Super Admin Daily Admission & Institution Status Report ($humanDate)',
      emailBody: body.toString(),
      triggerType: triggerType,
    );
  }

  String _buildInstitutionEmailBody({
    required InstitutionItem inst,
    required List<AdmissionRecord> scopedRecords,
    required String humanDate,
    required String pdfFileName,
  }) {
    final buffer = StringBuffer()
      ..writeln('From: $kDailyReportSenderEmail')
      ..writeln('To: ${inst.email}')
      ..writeln('Institution: ${inst.name} (${inst.shortCode})')
      ..writeln('Date: $humanDate (11:59 PM Daily Processing Report)')
      ..writeln('Attachment PDF: $pdfFileName')
      ..writeln('')
      ..writeln('Processing Admissions Count: ${scopedRecords.length}')
      ..writeln('Scope: Only admissions currently in Processing status for ${inst.name}.')
      ..writeln('');

    if (scopedRecords.isEmpty) {
      buffer.writeln('No admissions are currently in Processing status today.');
    } else {
      for (var i = 0; i < scopedRecords.length; i++) {
        final rec = scopedRecords[i];
        final comments = AdmissionExportService.formatProcessingCommentsSummary(rec)
            .replaceAll('\n', ' | ');
        buffer
          ..writeln(
            '${i + 1}. ${rec.admissionId} | ${rec.studentName} | ${rec.courseName} | Status: Processing',
          )
          ..writeln('   Comments: $comments');
      }
    }
    return buffer.toString();
  }
}

final dailyReportMailerProvider =
    NotifierProvider<DailyReportMailerNotifier, DailyReportMailerState>(
  DailyReportMailerNotifier.new,
);
