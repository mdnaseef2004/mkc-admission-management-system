import 'dart:convert';
import 'package:excel/excel.dart' as xl;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../../core/models/admin_role.dart';
import '../../../core/models/admission_models.dart';
import '../../../core/widgets/status_badge.dart';
import 'export_saver.dart';

class InstitutionEnquiryBreakdown {
  final String institutionName;
  final int totalEnquiries;
  final int completed;
  final int processing;
  final int denied;

  const InstitutionEnquiryBreakdown({
    required this.institutionName,
    required this.totalEnquiries,
    required this.completed,
    required this.processing,
    required this.denied,
  });
}

class AdmissionAdminEnquiryBreakdown {
  final String adminName;
  final int dailyEnquiries;
  final int totalEnquiries;
  final int completed;
  final int processing;
  final int denied;

  const AdmissionAdminEnquiryBreakdown({
    required this.adminName,
    required this.dailyEnquiries,
    required this.totalEnquiries,
    required this.completed,
    required this.processing,
    required this.denied,
  });
}

class InstitutionCourseExportRow {
  final String institutionName;
  final String shortCode;
  final String institutionLockStatus;
  final String courseName;
  final String courseCode;
  final String category;
  final String courseLockStatus;
  final bool hasCourse;

  const InstitutionCourseExportRow({
    required this.institutionName,
    required this.shortCode,
    required this.institutionLockStatus,
    required this.courseName,
    required this.courseCode,
    required this.category,
    required this.courseLockStatus,
    required this.hasCourse,
  });
}

class InstitutionReportCourseRow {
  final String institutionName;
  final String courseName;
  final int totalEnquiries;
  final int completed;
  final int onProcessing;
  final int declined;

  const InstitutionReportCourseRow({
    required this.institutionName,
    required this.courseName,
    required this.totalEnquiries,
    required this.completed,
    required this.onProcessing,
    required this.declined,
  });
}

class InstitutionReportTotalRow {
  final String institutionName;
  final int totalEnquiries;
  final int completed;
  final int onProcessing;
  final int declined;

  const InstitutionReportTotalRow({
    required this.institutionName,
    required this.totalEnquiries,
    required this.completed,
    required this.onProcessing,
    required this.declined,
  });
}

class AllInstitutionReportData {
  final int totalEnquiries;
  final int completed;
  final int onProcessing;
  final int declined;
  final List<InstitutionReportTotalRow> institutionRows;
  final List<InstitutionReportCourseRow> courseRows;

  const AllInstitutionReportData({
    required this.totalEnquiries,
    required this.completed,
    required this.onProcessing,
    required this.declined,
    required this.institutionRows,
    required this.courseRows,
  });
}

enum ExportFormat { excel, csv, googleSheets, pdf }

class SuperAdminDailyInstitutionRow {
  final String institutionId;
  final String institutionName;
  final String shortCode;
  final String email;
  final bool isActive;
  final int dailyEnquiries;
  final int totalEnquiries;
  final int completedCount;
  final int processingCount;
  final int deniedCount;

  const SuperAdminDailyInstitutionRow({
    required this.institutionId,
    required this.institutionName,
    required this.shortCode,
    required this.email,
    required this.isActive,
    required this.dailyEnquiries,
    required this.totalEnquiries,
    required this.completedCount,
    required this.processingCount,
    required this.deniedCount,
  });
}

class SuperAdminDailyAdmissionAdminRow {
  final String adminId;
  final String name;
  final String email;
  final bool isActive;
  final int dailyEnquiries;
  final int totalEnquiries;
  final int completedCount;
  final int processingCount;
  final int deniedCount;

  const SuperAdminDailyAdmissionAdminRow({
    required this.adminId,
    required this.name,
    required this.email,
    required this.isActive,
    required this.dailyEnquiries,
    required this.totalEnquiries,
    required this.completedCount,
    required this.processingCount,
    required this.deniedCount,
  });
}

class SuperAdminDailySummaryData {
  final DateTime reportDate;
  final int dailyEnquiries;
  final int totalEnquiries;
  final int completedCount;
  final int processingCount;
  final int deniedCount;
  final List<SuperAdminDailyInstitutionRow> institutionRows;
  final List<SuperAdminDailyAdmissionAdminRow> admissionAdminRows;

  const SuperAdminDailySummaryData({
    required this.reportDate,
    required this.dailyEnquiries,
    required this.totalEnquiries,
    required this.completedCount,
    required this.processingCount,
    required this.deniedCount,
    required this.institutionRows,
    required this.admissionAdminRows,
  });
}

class AdmissionExportService {
  static const List<String> _headers = [
    'S.No',
    'Name',
    'Place',
    'State',
    'Course',
    'Phone Number',
    'Institution Name',
    'Handled By',
    'Status',
  ];

  static String _statusLabel(AdmissionStatus status) => switch (status) {
        AdmissionStatus.completed => 'Completed',
        AdmissionStatus.processing => 'Processing',
        AdmissionStatus.denied => 'Denied',
      };

  static ({int total, int completed, int processing, int denied}) _summary(
    List<AdmissionRecord> records,
  ) {
    return (
      total: records.length,
      completed: records.where((r) => r.status == AdmissionStatus.completed).length,
      processing: records.where((r) => r.status == AdmissionStatus.processing).length,
      denied: records.where((r) => r.status == AdmissionStatus.denied).length,
    );
  }

  static bool matchesAdmissionAdmin(
    AdmissionRecord rec,
    AdmissionAdminAccount admin,
  ) {
    final handledId = rec.handledById.trim().toLowerCase();
    final handledName = rec.handledByName.trim().toLowerCase();
    return handledId == admin.id.trim().toLowerCase() ||
        handledId == admin.email.trim().toLowerCase() ||
        handledName == admin.name.trim().toLowerCase();
  }

  static List<AdmissionAdminEnquiryBreakdown> buildAdmissionAdminEnquirySummary(
    List<AdmissionRecord> records, {
    String? scopeAdmissionAdminName,
    DateTime? reportDate,
  }) {
    final targetDate = reportDate ?? DateTime.now();
    final normalizedScope = scopeAdmissionAdminName?.trim() ?? '';
    if (records.isEmpty) {
      if (normalizedScope.isEmpty) {
        return const [];
      }
      return [
        AdmissionAdminEnquiryBreakdown(
          adminName: normalizedScope,
          dailyEnquiries: 0,
          totalEnquiries: 0,
          completed: 0,
          processing: 0,
          denied: 0,
        ),
      ];
    }

    final grouped = <String, List<AdmissionRecord>>{};
    for (final r in records) {
      final name = r.handledByName.trim().isEmpty
          ? (normalizedScope.isEmpty ? 'Admission Admin' : normalizedScope)
          : r.handledByName.trim();
      grouped.putIfAbsent(name, () => []).add(r);
    }

    final rows = grouped.entries.map((entry) {
      final s = _summary(entry.value);
      final todayCount = entry.value
          .where((r) => AdmissionRecord.isSameCalendarDay(r.createdAt, targetDate))
          .length;
      return AdmissionAdminEnquiryBreakdown(
        adminName: entry.key,
        dailyEnquiries: todayCount,
        totalEnquiries: s.total,
        completed: s.completed,
        processing: s.processing,
        denied: s.denied,
      );
    }).toList();

    rows.sort((a, b) {
      final byCount = b.totalEnquiries.compareTo(a.totalEnquiries);
      if (byCount != 0) return byCount;
      return a.adminName.toLowerCase().compareTo(b.adminName.toLowerCase());
    });
    return rows;
  }

  static List<InstitutionEnquiryBreakdown> buildInstitutionEnquirySummary(
    List<AdmissionRecord> records, {
    String? scopeInstitutionName,
  }) {
    final normalizedScope = scopeInstitutionName?.trim() ?? '';
    if (records.isEmpty) {
      if (normalizedScope.isEmpty) {
        return const [];
      }
      return [
        InstitutionEnquiryBreakdown(
          institutionName: normalizedScope,
          totalEnquiries: 0,
          completed: 0,
          processing: 0,
          denied: 0,
        ),
      ];
    }

    final grouped = <String, List<AdmissionRecord>>{};
    for (final r in records) {
      final name = r.institutionName.trim().isEmpty
          ? 'Unassigned Institution'
          : r.institutionName.trim();
      grouped.putIfAbsent(name, () => []).add(r);
    }

    final rows = grouped.entries.map((entry) {
      final s = _summary(entry.value);
      return InstitutionEnquiryBreakdown(
        institutionName: entry.key,
        totalEnquiries: s.total,
        completed: s.completed,
        processing: s.processing,
        denied: s.denied,
      );
    }).toList();

    rows.sort((a, b) {
      final byCount = b.totalEnquiries.compareTo(a.totalEnquiries);
      if (byCount != 0) return byCount;
      return a.institutionName.toLowerCase().compareTo(b.institutionName.toLowerCase());
    });
    return rows;
  }

  static String? _resolveScopeLabel(
    List<AdmissionRecord> records, {
    String? scopeInstitutionName,
  }) {
    final explicit = scopeInstitutionName?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;
    final distinct = records
        .map((r) => r.institutionName.trim())
        .where((name) => name.isNotEmpty)
        .toSet();
    if (distinct.length == 1) {
      return distinct.first;
    }
    return null;
  }

  static String _sanitizeFileToken(String raw) {
    final cleaned = raw
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (cleaned.isEmpty) return 'Institution';
    return cleaned.length > 32 ? cleaned.substring(0, 32) : cleaned;
  }

  static Future<String> exportRecords({
    required List<AdmissionRecord> records,
    required ExportFormat format,
    required String downloadedBy,
    String? scopeInstitutionName,
    String? scopeAdmissionAdminName,
    bool includeAdmissionAdminBreakdown = false,
    List<InstitutionItem>? institutions,
    List<CourseItem>? courses,
    List<AdmissionAdminAccount>? admissionAdmins,
  }) async {
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final scopeAdmin = scopeAdmissionAdminName?.trim() ?? '';
    final scopeLabel = _resolveScopeLabel(
      records,
      scopeInstitutionName: scopeInstitutionName,
    );
    final showAdminMode =
        includeAdmissionAdminBreakdown || scopeAdmin.isNotEmpty;
    final hasInstHierarchy =
        institutions != null && courses != null && !showAdminMode;
    final filePrefix = records.length == 1 && !hasInstHierarchy && !showAdminMode
        ? 'MKC_${records.first.admissionId}'
        : scopeAdmin.isNotEmpty
            ? 'MKC_Admin_${_sanitizeFileToken(scopeAdmin)}_Report'
            : includeAdmissionAdminBreakdown
                ? 'MKC_Admission_Admin_Report'
                : scopeLabel != null
                    ? 'MKC_${_sanitizeFileToken(scopeLabel)}_Admission_Report'
                    : 'MKC_Admission_Report';
    switch (format) {
      case ExportFormat.excel:
        final bytes = showAdminMode
            ? buildAdmissionAdminHierarchyExcelBytes(
                records: records,
                admissionAdmins: admissionAdmins,
                scopeAdmissionAdminName: scopeAdmissionAdminName,
              )
            : hasInstHierarchy
                ? buildAllInstitutionReportExcelBytes(
                    institutions: institutions,
                    courses: courses,
                    records: records,
                  )
                : buildExcelBytes(records);
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.xlsx',
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      case ExportFormat.csv:
        final csvStr = showAdminMode
            ? buildAdmissionAdminHierarchyCsvString(
                records: records,
                admissionAdmins: admissionAdmins,
                scopeAdmissionAdminName: scopeAdmissionAdminName,
              )
            : hasInstHierarchy
                ? buildAllInstitutionReportCsvString(
                    institutions: institutions,
                    courses: courses,
                    records: records,
                  )
                : buildCsvString(records);
        final bytes = Uint8List.fromList(utf8.encode(csvStr));
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.csv',
          mimeType: 'text/csv;charset=utf-8;',
        );
      case ExportFormat.googleSheets:
        // UTF-8 BOM ensures seamless open in Google Sheets & Excel
        final csvStr = showAdminMode
            ? buildAdmissionAdminHierarchyCsvString(
                records: records,
                admissionAdmins: admissionAdmins,
                scopeAdmissionAdminName: scopeAdmissionAdminName,
              )
            : hasInstHierarchy
                ? buildAllInstitutionReportCsvString(
                    institutions: institutions,
                    courses: courses,
                    records: records,
                  )
                : buildCsvString(records);
        final bom = [0xEF, 0xBB, 0xBF];
        final bytes = Uint8List.fromList([...bom, ...utf8.encode(csvStr)]);
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_GoogleSheets_$stamp.csv',
          mimeType: 'text/csv;charset=utf-8;',
        );
      case ExportFormat.pdf:
        final bytes = await buildPdfBytes(
          records: records,
          downloadedBy: downloadedBy,
          scopeInstitutionName: scopeInstitutionName,
          scopeAdmissionAdminName: scopeAdmissionAdminName,
          includeAdmissionAdminBreakdown: includeAdmissionAdminBreakdown,
          institutions: institutions,
          courses: courses,
          admissionAdmins: admissionAdmins,
        );
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.pdf',
          mimeType: 'application/pdf',
        );
    }
  }

  static String buildCsvString(List<AdmissionRecord> records) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final s = _summary(records);
    final lines = <String>[
      _headers.map(esc).join(','),
      for (var i = 0; i < records.length; i++)
        [
          '${i + 1}',
          records[i].studentName,
          records[i].place,
          records[i].state,
          records[i].courseName,
          records[i].phoneNumber,
          records[i].institutionName,
          records[i].handledByName,
          _statusLabel(records[i].status),
        ].map(esc).join(','),
      '',
      'Total Admissions,${s.total}',
      'Completed,${s.completed}',
      'Processing,${s.processing}',
      'Denied,${s.denied}',
    ];
    return lines.join('\n');
  }

  static Uint8List buildExcelBytes(List<AdmissionRecord> records) {
    final excel = xl.Excel.createExcel();
    final sheet = excel['MKC Admissions'];
    excel.setDefaultSheet('MKC Admissions');

    sheet.appendRow(_headers.map((h) => xl.TextCellValue(h)).toList());
    for (var i = 0; i < records.length; i++) {
      final r = records[i];
      sheet.appendRow([
        xl.IntCellValue(i + 1),
        xl.TextCellValue(r.studentName),
        xl.TextCellValue(r.place),
        xl.TextCellValue(r.state),
        xl.TextCellValue(r.courseName),
        xl.TextCellValue(r.phoneNumber),
        xl.TextCellValue(r.institutionName),
        xl.TextCellValue(r.handledByName),
        xl.TextCellValue(_statusLabel(r.status)),
      ]);
    }

    final s = _summary(records);
    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([xl.TextCellValue('Total Admissions'), xl.IntCellValue(s.total)]);
    sheet.appendRow([xl.TextCellValue('Completed'), xl.IntCellValue(s.completed)]);
    sheet.appendRow([xl.TextCellValue('Processing'), xl.IntCellValue(s.processing)]);
    sheet.appendRow([xl.TextCellValue('Denied'), xl.IntCellValue(s.denied)]);

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  static PdfColor _resolveInstitutionAccentPdfColor({
    required String institutionKey,
    InstitutionItem? matchedInstitution,
    required Map<String, int> colorCache,
    required Set<int> usedColors,
  }) {
    final cached = colorCache[institutionKey];
    if (cached != null) return PdfColor.fromInt(cached);

    int colorInt = matchedInstitution?.crestColor.toARGB32() ??
        _fallbackPdfAccentHexes.first;
    if (!usedColors.add(colorInt)) {
      for (final candidate in _fallbackPdfAccentHexes) {
        if (usedColors.add(candidate)) {
          colorInt = candidate;
          break;
        }
      }
    }
    colorCache[institutionKey] = colorInt;
    return PdfColor.fromInt(colorInt);
  }

  static List<AdmissionAdminAccount> _resolveAdmissionAdminsForExport({
    required List<AdmissionRecord> records,
    List<AdmissionAdminAccount>? admissionAdmins,
    String? scopeAdmissionAdminName,
  }) {
    if (admissionAdmins != null && admissionAdmins.isNotEmpty) {
      return admissionAdmins;
    }
    final normalizedScope = scopeAdmissionAdminName?.trim() ?? '';
    if (records.isEmpty) {
      if (normalizedScope.isEmpty) return const [];
      return [
        AdmissionAdminAccount(
          id: 'scope-admin',
          name: normalizedScope,
          email: '',
          phoneNumber: '',
          password: '',
        ),
      ];
    }
    final groupedNames = <String, String>{};
    for (final r in records) {
      final name = r.handledByName.trim().isEmpty
          ? (normalizedScope.isEmpty ? 'Admission Admin' : normalizedScope)
          : r.handledByName.trim();
      groupedNames.putIfAbsent(name.toLowerCase(), () => name);
    }
    var i = 0;
    return groupedNames.values
        .map(
          (name) => AdmissionAdminAccount(
            id: 'derived-${i++}',
            name: name,
            email: '',
            phoneNumber: '',
            password: '',
          ),
        )
        .toList();
  }

  static List<pw.Widget> _buildInstitutionHierarchyPdfWidgets({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
    required List<AdmissionAdminAccount> admins,
  }) {
    final redBorder = PdfColor.fromHex('#DC2626');
    final redHeaderFill = PdfColor.fromHex('#FEE2E2');
    final redSoftFill = PdfColor.fromHex('#FEF2F2');
    final redTableBorder = pw.TableBorder.all(color: redBorder, width: 0.9);
    const black = PdfColors.black;

    final widgets = <pw.Widget>[
      pw.SizedBox(height: 12),
      pw.Divider(color: redBorder, thickness: 1.0),
      pw.SizedBox(height: 10),
      pw.Text(
        'Table 01: Admission Admin Summary (${admins.length})',
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: black,
        ),
      ),
      pw.SizedBox(height: 6),
      pw.TableHelper.fromTextArray(
        headers: const [
          '#',
          'Admission Admin Name',
          'Total Enquiry',
          'Completed',
          'Processing',
          'Denied',
        ],
        headerStyle: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: black,
        ),
        headerDecoration: pw.BoxDecoration(color: redHeaderFill),
        oddRowDecoration: pw.BoxDecoration(color: redSoftFill),
        cellStyle: const pw.TextStyle(fontSize: 8.5, color: black),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5.5),
        border: redTableBorder,
        data: List.generate(admins.length, (i) {
          final admin = admins[i];
          final adminRecs = admins.length == 1 && admin.id == 'scope-admin'
              ? records
              : records
                  .where((r) => matchesAdmissionAdmin(r, admin))
                  .toList();
          final admSum = _summary(adminRecs);
          return [
            '${i + 1}',
            _pdfSafeText(admin.name),
            '${admSum.total}',
            '${admSum.completed}',
            '${admSum.processing}',
            '${admSum.denied}',
          ];
        }),
      ),
      pw.SizedBox(height: 12),
      pw.Divider(color: redBorder, thickness: 1.0),
      pw.SizedBox(height: 10),
      pw.Text(
        'Table 02: Institutions Summary (${institutions.length})',
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: black,
        ),
      ),
      pw.SizedBox(height: 6),
      pw.TableHelper.fromTextArray(
        headers: const [
          '#',
          'Institution Name',
          'Number of Courses',
          'Total Enquiry',
          'Completed',
          'Processing',
          'Denied',
        ],
        headerStyle: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: black,
        ),
        headerDecoration: pw.BoxDecoration(color: redHeaderFill),
        oddRowDecoration: pw.BoxDecoration(color: redSoftFill),
        cellStyle: const pw.TextStyle(fontSize: 8.5, color: black),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        border: redTableBorder,
        data: List.generate(institutions.length, (i) {
          final inst = institutions[i];
          final instCourses =
              courses.where((c) => c.institutionId == inst.id).toList();
          final instRecords =
              records.where((r) => r.institutionId == inst.id).toList();
          final sum = _summary(instRecords);
          return [
            '${i + 1}',
            _pdfSafeText(inst.name),
            '${instCourses.length}',
            '${sum.total}',
            '${sum.completed}',
            '${sum.processing}',
            '${sum.denied}',
          ];
        }),
      ),
      pw.SizedBox(height: 12),
      pw.Divider(color: redBorder, thickness: 1.0),
      pw.SizedBox(height: 10),
    ];

    final matchedInstIds = <String>{for (final inst in institutions) inst.id};

    for (var idx = 0; idx < institutions.length; idx++) {
      final inst = institutions[idx];
      final instRecords =
          records.where((r) => r.institutionId == inst.id).toList();
      final instSum = _summary(instRecords);
      final registeredCourses =
          courses.where((c) => c.institutionId == inst.id).toList();

      final courseMap = <String, CourseItem?>{};
      for (final c in registeredCourses) {
        courseMap[c.name.trim().toLowerCase()] = c;
      }
      final courseNames = <String>[];
      final seenLower = <String>{};
      for (final c in registeredCourses) {
        final key = c.name.trim().toLowerCase();
        if (key.isNotEmpty && seenLower.add(key)) {
          courseNames.add(c.name.trim());
        }
      }
      for (final r in instRecords) {
        final key = r.courseName.trim().toLowerCase();
        if (key.isNotEmpty && seenLower.add(key)) {
          courseNames.add(r.courseName.trim());
        }
      }

      if (idx > 0) {
        widgets.addAll([
          pw.SizedBox(height: 10),
          pw.Divider(color: redBorder, thickness: 1.0),
          pw.SizedBox(height: 10),
        ]);
      }

      widgets.add(
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 9,
          ),
          decoration: pw.BoxDecoration(
            color: redSoftFill,
            border: pw.Border.all(color: redBorder, width: 1.0),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${idx + 1}. ${_pdfSafeText(inst.name)}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                        color: black,
                      ),
                    ),
                    pw.Text(
                      'Number of Courses: ${courseNames.length} | Total Enquiry: ${instSum.total} | Completed: ${instSum.completed} | Processing: ${instSum.processing} | Denied: ${instSum.denied}',
                      style: const pw.TextStyle(
                        fontSize: 8.5,
                        color: black,
                      ),
                    ),
                  ],
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: pw.BoxDecoration(
                  color: redHeaderFill,
                  border: pw.Border.all(color: redBorder, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  '${courseNames.length} Courses',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: black,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      widgets.add(pw.SizedBox(height: 6));
      if (courseNames.isEmpty) {
        widgets.add(
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: redBorder, width: 0.9),
            ),
            child: pw.Text(
              'No courses configured for ${_pdfSafeText(inst.name)} yet.',
              style: const pw.TextStyle(fontSize: 9, color: black),
            ),
          ),
        );
      } else {
        widgets.add(
          pw.TableHelper.fromTextArray(
            headers: const [
              '#',
              'Course Name',
              'Total Enquiry',
              'Completed',
              'Processing',
              'Denied',
              'Course Lock',
            ],
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: black,
            ),
            headerDecoration: pw.BoxDecoration(color: redHeaderFill),
            oddRowDecoration: pw.BoxDecoration(color: redSoftFill),
            cellStyle: const pw.TextStyle(fontSize: 8.5, color: black),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 5,
            ),
            border: redTableBorder,
            data: List.generate(courseNames.length, (cIdx) {
              final cname = courseNames[cIdx];
              final matchedCourse = courseMap[cname.toLowerCase()];
              final courseRecs = instRecords
                  .where(
                    (r) =>
                        r.courseName.trim().toLowerCase() ==
                        cname.toLowerCase(),
                  )
                  .toList();
              final cs = _summary(courseRecs);
              final lockLabel = matchedCourse == null
                  ? 'Active'
                  : (matchedCourse.enquiriesOpen ? 'Unlocked' : 'Locked');
              return [
                '${cIdx + 1}',
                _pdfSafeText(cname),
                '${cs.total}',
                '${cs.completed}',
                '${cs.processing}',
                '${cs.denied}',
                lockLabel,
              ];
            }),
          ),
        );
      }

      widgets.addAll([
        pw.SizedBox(height: 10),
        pw.Divider(color: redBorder, thickness: 0.9),
        pw.SizedBox(height: 8),
        pw.Text(
          'Enquiry Data - ${_pdfSafeText(inst.name)} (${instRecords.length})',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: black,
          ),
        ),
        pw.SizedBox(height: 6),
      ]);

      if (instRecords.isEmpty) {
        widgets.add(
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: redSoftFill,
              border: pw.Border.all(color: redBorder, width: 0.9),
            ),
            child: pw.Text(
              'No student enquiry records found for ${_pdfSafeText(inst.name)}.',
              style: const pw.TextStyle(fontSize: 8.5, color: black),
            ),
          ),
        );
      } else {
        widgets.add(
          pw.TableHelper.fromTextArray(
            headers: const [
              'S.No',
              'Admission ID',
              'Student Name',
              'Place',
              'State',
              'Course',
              'Phone Number',
              'Handled By',
              'Date',
              'Status',
            ],
            headerStyle: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: black,
            ),
            headerDecoration: pw.BoxDecoration(color: redHeaderFill),
            oddRowDecoration: pw.BoxDecoration(color: redSoftFill),
            cellStyle: const pw.TextStyle(fontSize: 8, color: black),
            cellPadding: const pw.EdgeInsets.symmetric(
              horizontal: 5.5,
              vertical: 4.5,
            ),
            border: redTableBorder,
            data: List.generate(instRecords.length, (rIdx) {
              final r = instRecords[rIdx];
              return [
                '${rIdx + 1}',
                _pdfSafeText(r.admissionId),
                _pdfSafeText(r.studentName),
                _pdfSafeText(r.place),
                _pdfSafeText(r.state),
                _pdfSafeText(r.courseName),
                _pdfSafeText(r.phoneNumber),
                _pdfSafeText(r.handledByName),
                DateFormat('dd MMM yyyy').format(r.createdAt),
                _statusLabel(r.status),
              ];
            }),
          ),
        );
      }
      widgets.add(pw.SizedBox(height: 8));
    }

    final unmatchedRecords = records
        .where((r) => !matchedInstIds.contains(r.institutionId))
        .toList();
    if (unmatchedRecords.isNotEmpty) {
      widgets.addAll([
        pw.SizedBox(height: 10),
        pw.Divider(color: redBorder, thickness: 1.0),
        pw.SizedBox(height: 8),
        pw.Text(
          'Other Enquiry Records (${unmatchedRecords.length})',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: black,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: const [
            'S.No',
            'Admission ID',
            'Student Name',
            'Institution Name',
            'Course',
            'Phone Number',
            'Handled By',
            'Date',
            'Status',
          ],
          headerStyle: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: black,
          ),
          headerDecoration: pw.BoxDecoration(color: redHeaderFill),
          oddRowDecoration: pw.BoxDecoration(color: redSoftFill),
          cellStyle: const pw.TextStyle(fontSize: 8, color: black),
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 5.5,
            vertical: 4.5,
          ),
          border: redTableBorder,
          data: List.generate(unmatchedRecords.length, (rIdx) {
            final r = unmatchedRecords[rIdx];
            return [
              '${rIdx + 1}',
              _pdfSafeText(r.admissionId),
              _pdfSafeText(r.studentName),
              _pdfSafeText(r.institutionName),
              _pdfSafeText(r.courseName),
              _pdfSafeText(r.phoneNumber),
              _pdfSafeText(r.handledByName),
              DateFormat('dd MMM yyyy').format(r.createdAt),
              _statusLabel(r.status),
            ];
          }),
        ),
      ]);
    }

    return widgets;
  }

  static List<pw.Widget> _buildAdmissionAdminHierarchyPdfWidgets({
    required List<AdmissionAdminAccount> admins,
    required List<AdmissionRecord> records,
    List<InstitutionItem>? institutions,
  }) {
    final instLookup = <String, InstitutionItem>{
      for (final inst in institutions ?? const <InstitutionItem>[])
        inst.id: inst,
    };
    final widgets = <pw.Widget>[
      pw.SizedBox(height: 18),
      pw.Text(
        'Table 01: Admission Admin Summary (${admins.length})',
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColor.fromHex('#14213D'),
        ),
      ),
      pw.SizedBox(height: 8),
      pw.TableHelper.fromTextArray(
        headers: const [
          '#',
          'Name of Admin',
          'Total Enquiry',
          'Total Completed',
          'Denied',
          'In Process',
        ],
        headerStyle: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#5B21B6')),
        oddRowDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#F8FAFC')),
        cellStyle: const pw.TextStyle(fontSize: 8.5),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        border: pw.TableBorder.all(
          color: PdfColor.fromHex('#94A3B8'),
          width: 0.75,
        ),
        data: List.generate(admins.length, (i) {
          final admin = admins[i];
          final adminRecs = admins.length == 1 && admin.id == 'scope-admin'
              ? records
              : records
                  .where((r) => matchesAdmissionAdmin(r, admin))
                  .toList();
          final s = _summary(adminRecs);
          return [
            '${i + 1}',
            _pdfSafeText(admin.name),
            '${s.total}',
            '${s.completed}',
            '${s.denied}',
            '${s.processing}',
          ];
        }),
      ),
      pw.SizedBox(height: 16),
      pw.Divider(color: PdfColor.fromHex('#CBD5E1'), thickness: 0.9),
      pw.SizedBox(height: 14),
      pw.Text(
        'Table 02: Admin-Wise Institution Enquiries',
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColor.fromHex('#14213D'),
        ),
      ),
      pw.SizedBox(height: 10),
    ];

    final usedColors = <int>{};
    final colorCache = <String, int>{};

    for (var adminIdx = 0; adminIdx < admins.length; adminIdx++) {
      final admin = admins[adminIdx];
      final adminRecs = admins.length == 1 && admin.id == 'scope-admin'
          ? records
          : records.where((r) => matchesAdmissionAdmin(r, admin)).toList();
      final admSum = _summary(adminRecs);

      // Group records by Institution under this Admin
      final instOrder = <String>[];
      final instRecMap = <String, List<AdmissionRecord>>{};
      final instNameMap = <String, String>{};
      for (final r in adminRecs) {
        final key = r.institutionId.isNotEmpty
            ? r.institutionId
            : r.institutionName.trim().toLowerCase();
        if (!instRecMap.containsKey(key)) {
          instOrder.add(key);
          instRecMap[key] = [];
          instNameMap[key] = r.institutionName.trim().isEmpty
              ? 'Unassigned Institution'
              : r.institutionName.trim();
        }
        instRecMap[key]!.add(r);
      }

      final totalInstHandled = instOrder.length;
      final adminAccent = PdfColor.fromHex('#5B21B6');
      final adminHeaderTint = _tintWithWhite(adminAccent, 0.10);

      if (adminIdx > 0) {
        widgets.addAll([
          pw.SizedBox(height: 14),
          pw.Divider(color: PdfColor.fromHex('#CBD5E1'), thickness: 1.0),
          pw.SizedBox(height: 14),
        ]);
      }

      widgets.add(
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 10,
          ),
          decoration: pw.BoxDecoration(
            color: adminHeaderTint,
            border: pw.Border(
              left: pw.BorderSide(color: adminAccent, width: 5),
              top: pw.BorderSide(color: adminAccent, width: 1),
              right: pw.BorderSide(color: adminAccent, width: 1),
              bottom: pw.BorderSide(color: adminAccent, width: 1),
            ),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                '${adminIdx + 1}. Admin Name: ${_pdfSafeText(admin.name)}',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#14213D'),
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'Total Enquiry: ${admSum.total} | Total Completed: ${admSum.completed} | Denied: ${admSum.denied} | In Process: ${admSum.processing} | Institutions: $totalInstHandled',
                style: pw.TextStyle(
                  fontSize: 8.5,
                  fontWeight: pw.FontWeight.bold,
                  color: adminAccent,
                ),
              ),
            ],
          ),
        ),
      );

      if (adminRecs.isEmpty) {
        widgets.add(
          pw.Container(
            width: double.infinity,
            margin: const pw.EdgeInsets.only(top: 10, bottom: 14),
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F8FAFC'),
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
            ),
            child: pw.Text(
              'No admission enquiries handled by ${_pdfSafeText(admin.name)} yet.',
              style: pw.TextStyle(
                fontSize: 9,
                color: PdfColor.fromHex('#64748B'),
              ),
            ),
          ),
        );
      } else {
        widgets.add(pw.SizedBox(height: 12));
        for (var instIdx = 0; instIdx < totalInstHandled; instIdx++) {
          final instKey = instOrder[instIdx];
          final instRecs = instRecMap[instKey]!;
          final instName = instNameMap[instKey]!;
          final instSum = _summary(instRecs);
          final instAccent = _resolveInstitutionAccentPdfColor(
            institutionKey: instKey,
            matchedInstitution: instLookup[instKey],
            colorCache: colorCache,
            usedColors: usedColors,
          );
          final instTint = _tintWithWhite(instAccent, 0.11);

          if (instIdx > 0) {
            widgets.addAll([
              pw.SizedBox(height: 10),
              pw.Divider(color: PdfColor.fromHex('#CBD5E1'), thickness: 0.75),
              pw.SizedBox(height: 10),
            ]);
          }

          widgets.add(
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
              decoration: pw.BoxDecoration(
                color: instTint,
                border: pw.Border(
                  left: pw.BorderSide(color: instAccent, width: 4),
                  top: pw.BorderSide(color: instAccent, width: 0.9),
                  right: pw.BorderSide(color: instAccent, width: 0.9),
                  bottom: pw.BorderSide(color: instAccent, width: 0.9),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Institution ${instIdx + 1} of $totalInstHandled: ${_pdfSafeText(instName)}',
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#14213D'),
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Total Enquiry: ${instSum.total} | Completed: ${instSum.completed} | Denied: ${instSum.denied} | In Process: ${instSum.processing}',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#475569'),
                    ),
                  ),
                ],
              ),
            ),
          );
          widgets.add(pw.SizedBox(height: 6));
          widgets.add(
            pw.TableHelper.fromTextArray(
              headers: const [
                '#',
                'Admission ID',
                'Student Name',
                'Course',
                'Place / State',
                'Phone Number',
                'Date',
                'Status',
              ],
              headerStyle: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: instAccent),
              oddRowDecoration: pw.BoxDecoration(
                color: _tintWithWhite(instAccent, 0.04),
              ),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 5.5,
              ),
              border: pw.TableBorder(
                top: pw.BorderSide(color: instAccent, width: 0.9),
                bottom: pw.BorderSide(color: instAccent, width: 0.9),
                left: pw.BorderSide(color: instAccent, width: 0.9),
                right: pw.BorderSide(color: instAccent, width: 0.9),
                horizontalInside: pw.BorderSide(
                  color: _tintWithWhite(instAccent, 0.48),
                  width: 0.65,
                ),
                verticalInside: pw.BorderSide(
                  color: _tintWithWhite(instAccent, 0.48),
                  width: 0.65,
                ),
              ),
              data: List.generate(instRecs.length, (rIdx) {
                final rec = instRecs[rIdx];
                return [
                  '${rIdx + 1}',
                  _pdfSafeText(rec.admissionId),
                  _pdfSafeText(rec.studentName),
                  _pdfSafeText(rec.courseName),
                  _pdfSafeText('${rec.place}, ${rec.state}'),
                  _pdfSafeText(rec.phoneNumber),
                  DateFormat('dd MMM yyyy').format(rec.createdAt),
                  _statusLabel(rec.status),
                ];
              }),
            ),
          );
          widgets.add(pw.SizedBox(height: 10));
        }
        widgets.add(pw.SizedBox(height: 8));
      }
    }

    return widgets;
  }

  static String buildAdmissionAdminHierarchyCsvString({
    required List<AdmissionRecord> records,
    List<AdmissionAdminAccount>? admissionAdmins,
    String? scopeAdmissionAdminName,
  }) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final admins = _resolveAdmissionAdminsForExport(
      records: records,
      admissionAdmins: admissionAdmins,
      scopeAdmissionAdminName: scopeAdmissionAdminName,
    );
    final s = _summary(records);
    final sb = StringBuffer();
    sb.writeln('Total Admission Admins,${admins.length}');
    sb.writeln('Total Enquiries,${s.total}');
    sb.writeln('Completed,${s.completed}');
    sb.writeln('Processing,${s.processing}');
    sb.writeln('Denied,${s.denied}');
    sb.writeln();

    // Table 01: Admin summary (Name only, no email)
    sb.writeln(esc('Table 01: Admission Admin Summary'));
    sb.writeln(
      ['#', 'Name of Admin', 'Total Enquiry', 'Total Completed', 'Denied', 'In Process']
          .map(esc)
          .join(','),
    );
    for (var i = 0; i < admins.length; i++) {
      final admin = admins[i];
      final admRecs = admins.length == 1 && admin.id == 'scope-admin'
          ? records
          : records.where((r) => matchesAdmissionAdmin(r, admin)).toList();
      final admSum = _summary(admRecs);
      sb.writeln(
        [
          '${i + 1}',
          esc(admin.name),
          '${admSum.total}',
          '${admSum.completed}',
          '${admSum.denied}',
          '${admSum.processing}',
        ].join(','),
      );
    }

    sb.writeln();
    sb.writeln(esc('Table 02: Admin-Wise Institution Enquiries'));
    for (var aIdx = 0; aIdx < admins.length; aIdx++) {
      final admin = admins[aIdx];
      final admRecs = admins.length == 1 && admin.id == 'scope-admin'
          ? records
          : records.where((r) => matchesAdmissionAdmin(r, admin)).toList();
      final admSum = _summary(admRecs);

      final instOrder = <String>[];
      final instRecMap = <String, List<AdmissionRecord>>{};
      final instNameMap = <String, String>{};
      for (final r in admRecs) {
        final key = r.institutionId.isNotEmpty
            ? r.institutionId
            : r.institutionName.trim().toLowerCase();
        if (!instRecMap.containsKey(key)) {
          instOrder.add(key);
          instRecMap[key] = [];
          instNameMap[key] = r.institutionName.trim().isEmpty
              ? 'Unassigned Institution'
              : r.institutionName.trim();
        }
        instRecMap[key]!.add(r);
      }

      sb.writeln();
      sb.writeln(
        [
          esc('Admin Name'),
          esc(admin.name),
          esc('Total Enquiry'),
          '${admSum.total}',
          esc('Completed'),
          '${admSum.completed}',
          esc('Denied'),
          '${admSum.denied}',
          esc('In Process'),
          '${admSum.processing}',
          esc('Total Institutions For Admin'),
          '${instOrder.length}',
        ].join(','),
      );
      if (admRecs.isEmpty) {
        sb.writeln(esc('No enquiries handled yet.'));
        continue;
      }

      for (final instKey in instOrder) {
        final instName = instNameMap[instKey]!;
        final instRecs = instRecMap[instKey]!;
        final instSum = _summary(instRecs);
        sb.writeln(
          [
            esc('Institution Name'),
            esc(instName),
            esc('Total Enquiry'),
            '${instSum.total}',
            esc('Completed'),
            '${instSum.completed}',
            esc('Denied'),
            '${instSum.denied}',
            esc('In Process'),
            '${instSum.processing}',
          ].join(','),
        );
        sb.writeln(
          [
            '#',
            'Admission ID',
            'Student Name',
            'Course',
            'Place / State',
            'Phone Number',
            'Date',
            'Status',
          ].map(esc).join(','),
        );
        for (var rIdx = 0; rIdx < instRecs.length; rIdx++) {
          final rec = instRecs[rIdx];
          sb.writeln(
            [
              '${rIdx + 1}',
              esc(rec.admissionId),
              esc(rec.studentName),
              esc(rec.courseName),
              esc('${rec.place}, ${rec.state}'),
              esc(rec.phoneNumber),
              esc(DateFormat('dd MMM yyyy').format(rec.createdAt)),
              esc(_statusLabel(rec.status)),
            ].join(','),
          );
        }
      }
    }
    return sb.toString();
  }

  static Uint8List buildAdmissionAdminHierarchyExcelBytes({
    required List<AdmissionRecord> records,
    List<AdmissionAdminAccount>? admissionAdmins,
    String? scopeAdmissionAdminName,
  }) {
    final excel = xl.Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];
    final admins = _resolveAdmissionAdminsForExport(
      records: records,
      admissionAdmins: admissionAdmins,
      scopeAdmissionAdminName: scopeAdmissionAdminName,
    );
    final s = _summary(records);

    sheet.appendRow([
      xl.TextCellValue('Total Admission Admins'),
      xl.IntCellValue(admins.length),
      xl.TextCellValue('Total Enquiries'),
      xl.IntCellValue(s.total),
      xl.TextCellValue('Completed'),
      xl.IntCellValue(s.completed),
      xl.TextCellValue('Processing'),
      xl.IntCellValue(s.processing),
      xl.TextCellValue('Denied'),
      xl.IntCellValue(s.denied),
    ]);
    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([xl.TextCellValue('Table 01: Admission Admin Summary')]);
    sheet.appendRow([
      xl.TextCellValue('#'),
      xl.TextCellValue('Name of Admin'),
      xl.TextCellValue('Total Enquiry'),
      xl.TextCellValue('Total Completed'),
      xl.TextCellValue('Denied'),
      xl.TextCellValue('In Process'),
    ]);
    for (var i = 0; i < admins.length; i++) {
      final admin = admins[i];
      final admRecs = admins.length == 1 && admin.id == 'scope-admin'
          ? records
          : records.where((r) => matchesAdmissionAdmin(r, admin)).toList();
      final admSum = _summary(admRecs);
      sheet.appendRow([
        xl.IntCellValue(i + 1),
        xl.TextCellValue(admin.name),
        xl.IntCellValue(admSum.total),
        xl.IntCellValue(admSum.completed),
        xl.IntCellValue(admSum.denied),
        xl.IntCellValue(admSum.processing),
      ]);
    }

    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([xl.TextCellValue('Table 02: Admin-Wise Institution Enquiries')]);
    for (final admin in admins) {
      final admRecs = admins.length == 1 && admin.id == 'scope-admin'
          ? records
          : records.where((r) => matchesAdmissionAdmin(r, admin)).toList();
      final admSum = _summary(admRecs);

      final instOrder = <String>[];
      final instRecMap = <String, List<AdmissionRecord>>{};
      final instNameMap = <String, String>{};
      for (final r in admRecs) {
        final key = r.institutionId.isNotEmpty
            ? r.institutionId
            : r.institutionName.trim().toLowerCase();
        if (!instRecMap.containsKey(key)) {
          instOrder.add(key);
          instRecMap[key] = [];
          instNameMap[key] = r.institutionName.trim().isEmpty
              ? 'Unassigned Institution'
              : r.institutionName.trim();
        }
        instRecMap[key]!.add(r);
      }

      sheet.appendRow([xl.TextCellValue('')]);
      sheet.appendRow([
        xl.TextCellValue('Admin Name'),
        xl.TextCellValue(admin.name),
        xl.TextCellValue('Total Enquiry'),
        xl.IntCellValue(admSum.total),
        xl.TextCellValue('Completed'),
        xl.IntCellValue(admSum.completed),
        xl.TextCellValue('Denied'),
        xl.IntCellValue(admSum.denied),
        xl.TextCellValue('In Process'),
        xl.IntCellValue(admSum.processing),
        xl.TextCellValue('Total Institutions For Admin'),
        xl.IntCellValue(instOrder.length),
      ]);
      if (admRecs.isEmpty) {
        sheet.appendRow([xl.TextCellValue('No enquiries handled yet.')]);
        continue;
      }

      for (final instKey in instOrder) {
        final instName = instNameMap[instKey]!;
        final instRecs = instRecMap[instKey]!;
        final instSum = _summary(instRecs);
        sheet.appendRow([
          xl.TextCellValue('Institution Name'),
          xl.TextCellValue(instName),
          xl.TextCellValue('Total Enquiry'),
          xl.IntCellValue(instSum.total),
          xl.TextCellValue('Completed'),
          xl.IntCellValue(instSum.completed),
          xl.TextCellValue('Denied'),
          xl.IntCellValue(instSum.denied),
          xl.TextCellValue('In Process'),
          xl.IntCellValue(instSum.processing),
        ]);
        sheet.appendRow([
          xl.TextCellValue('#'),
          xl.TextCellValue('Admission ID'),
          xl.TextCellValue('Student Name'),
          xl.TextCellValue('Course'),
          xl.TextCellValue('Place / State'),
          xl.TextCellValue('Phone Number'),
          xl.TextCellValue('Date'),
          xl.TextCellValue('Status'),
        ]);
        for (var rIdx = 0; rIdx < instRecs.length; rIdx++) {
          final rec = instRecs[rIdx];
          sheet.appendRow([
            xl.IntCellValue(rIdx + 1),
            xl.TextCellValue(rec.admissionId),
            xl.TextCellValue(rec.studentName),
            xl.TextCellValue(rec.courseName),
            xl.TextCellValue('${rec.place}, ${rec.state}'),
            xl.TextCellValue(rec.phoneNumber),
            xl.TextCellValue(DateFormat('dd MMM yyyy').format(rec.createdAt)),
            xl.TextCellValue(_statusLabel(rec.status)),
          ]);
        }
      }
    }
    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  static Future<Uint8List> buildPdfBytes({
    required List<AdmissionRecord> records,
    required String downloadedBy,
    String? scopeInstitutionName,
    String? scopeAdmissionAdminName,
    bool includeAdmissionAdminBreakdown = false,
    List<InstitutionItem>? institutions,
    List<CourseItem>? courses,
    List<AdmissionAdminAccount>? admissionAdmins,
  }) async {
    final doc = pw.Document();
    final now = DateTime.now();
    final s = _summary(records);
    final instBreakdown = buildInstitutionEnquirySummary(
      records,
      scopeInstitutionName: scopeInstitutionName,
    );
    final normalizedAdminScope = scopeAdmissionAdminName?.trim() ?? '';
    final showAdminSection =
        includeAdmissionAdminBreakdown || normalizedAdminScope.isNotEmpty;
    final hasInstHierarchy =
        institutions != null && courses != null && !showAdminSection;
    final resolvedAdmins = (showAdminSection || hasInstHierarchy)
        ? _resolveAdmissionAdminsForExport(
            records: records,
            admissionAdmins: admissionAdmins,
            scopeAdmissionAdminName: scopeAdmissionAdminName,
          )
        : const <AdmissionAdminAccount>[];
    final centralRedBorder = PdfColor.fromHex('#DC2626');
    final centralRedSoftFill = PdfColor.fromHex('#FEF2F2');
    final adminBreakdown = showAdminSection
        ? buildAdmissionAdminEnquirySummary(
            records,
            scopeAdmissionAdminName: scopeAdmissionAdminName,
            reportDate: now,
          )
        : const <AdmissionAdminEnquiryBreakdown>[];
    final todayTotal = records
        .where((r) => AdmissionRecord.isSameCalendarDay(r.createdAt, now))
        .length;
    final effectiveScope = _resolveScopeLabel(
      records,
      scopeInstitutionName: scopeInstitutionName,
    );
    final headerTitle = normalizedAdminScope.isNotEmpty
        ? 'MKC Admission Admin Report - $normalizedAdminScope'
        : includeAdmissionAdminBreakdown
            ? 'MKC Admission Admin Reports'
            : hasInstHierarchy && institutions.length == 1
                ? 'MKC Central Report - ${institutions.first.name}'
                : hasInstHierarchy
                    ? 'MKC Central All Records Report'
                    : effectiveScope != null
                        ? 'MKC Admission Report - $effectiveScope'
                        : 'MKC Admission Report';
    final headerSubtitle = normalizedAdminScope.isNotEmpty
        ? 'Markaz Knowledge City | Admission Admin Enquiries, Institutions & Courses'
        : includeAdmissionAdminBreakdown
            ? 'Markaz Knowledge City | ${resolvedAdmins.length} Admission Admin(s)'
            : hasInstHierarchy
                ? 'Markaz Knowledge City | ${institutions.length} Institution(s), Courses & Enquiries'
                : effectiveScope != null
                    ? 'Markaz Knowledge City | Institution Enquiries & Status Report'
                    : 'Markaz Knowledge City | ${instBreakdown.length} Institution(s)';
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(now);

    pw.MemoryImage? logoImage;
    for (final path in const [
      'assets/images/admission_emblem.png',
      'assets/images/admission_emblem_sm.png',
    ]) {
      try {
        final data = await rootBundle.load(path);
        logoImage = pw.MemoryImage(data.buffer.asUint8List());
        break;
      } catch (_) {
        logoImage = null;
      }
    }

    doc.addPage(
      pw.MultiPage(
        maxPages: 100,
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 34, height: 50),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _pdfSafeText(headerTitle),
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: hasInstHierarchy
                              ? PdfColors.black
                              : PdfColor.fromHex('#14213D'),
                        ),
                      ),
                      pw.Text(
                        _pdfSafeText(headerSubtitle),
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: hasInstHierarchy
                              ? PdfColors.black
                              : PdfColor.fromHex('#64748B'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Downloaded By: ${_pdfSafeText(downloadedBy)}',
                    style: pw.TextStyle(
                      fontSize: 10,
                      color: hasInstHierarchy ? PdfColors.black : null,
                    ),
                  ),
                  pw.Text(
                    'Download Date: $dateStr',
                    style: pw.TextStyle(
                      fontSize: 10,
                      color: hasInstHierarchy ? PdfColors.black : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: hasInstHierarchy
                  ? centralRedSoftFill
                  : PdfColor.fromHex('#F4F6FB'),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(
                color: hasInstHierarchy
                    ? centralRedBorder
                    : PdfColor.fromHex('#DCE3F2'),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                if (showAdminSection)
                  _pdfStat(
                    'Total Admission Admins',
                    '${resolvedAdmins.isNotEmpty ? resolvedAdmins.length : adminBreakdown.length}',
                  ),
                if (showAdminSection) _pdfStat('Today Enquiries', '$todayTotal'),
                _pdfStat(
                  'Total Enquiries',
                  '${s.total}',
                  valueColor: hasInstHierarchy ? PdfColors.black : null,
                  labelColor: hasInstHierarchy ? PdfColors.black : null,
                ),
                _pdfStat(
                  'Completed',
                  '${s.completed}',
                  valueColor: hasInstHierarchy ? PdfColors.black : null,
                  labelColor: hasInstHierarchy ? PdfColors.black : null,
                ),
                _pdfStat(
                  'Processing',
                  '${s.processing}',
                  valueColor: hasInstHierarchy ? PdfColors.black : null,
                  labelColor: hasInstHierarchy ? PdfColors.black : null,
                ),
                _pdfStat(
                  'Denied',
                  '${s.denied}',
                  valueColor: hasInstHierarchy ? PdfColors.black : null,
                  labelColor: hasInstHierarchy ? PdfColors.black : null,
                ),
                if (hasInstHierarchy)
                  _pdfStat(
                    'Total Institutions',
                    '${institutions.length}',
                    valueColor: PdfColors.black,
                    labelColor: PdfColors.black,
                  )
                else if (!showAdminSection && effectiveScope == null)
                  _pdfStat('Total Institutions', '${instBreakdown.length}'),
              ],
            ),
          ),
          if (showAdminSection)
            ..._buildAdmissionAdminHierarchyPdfWidgets(
              admins: resolvedAdmins,
              records: records,
              institutions: institutions,
            )
          else if (hasInstHierarchy) ...[
            ..._buildInstitutionHierarchyPdfWidgets(
              institutions: institutions,
              courses: courses,
              records: records,
              admins: resolvedAdmins,
            ),
          ] else ...[
            if (instBreakdown.isNotEmpty) ...[
              pw.SizedBox(height: 14),
              pw.Text(
                'Institution-Wise Enquiries & Status Summary',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromHex('#14213D'),
                ),
              ),
              pw.SizedBox(height: 6),
              pw.TableHelper.fromTextArray(
                headers: const [
                  '#',
                  'Institution',
                  'Total Enquiries',
                  'Completed',
                  'Processing',
                  'Denied',
                ],
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#315EFB'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.5),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 5,
                ),
                data: [
                  ...List.generate(instBreakdown.length, (i) {
                    final row = instBreakdown[i];
                    return [
                      '${i + 1}',
                      _pdfSafeText(row.institutionName),
                      '${row.totalEnquiries}',
                      '${row.completed}',
                      '${row.processing}',
                      '${row.denied}',
                    ];
                  }),
                  if (instBreakdown.length > 1)
                    [
                      '-',
                      'All Listed Institutions',
                      '${s.total}',
                      '${s.completed}',
                      '${s.processing}',
                      '${s.denied}',
                    ],
                ],
              ),
            ],
            pw.SizedBox(height: 14),
            pw.Text(
              'Student Enquiry Records (${records.length})',
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#14213D'),
              ),
            ),
            pw.SizedBox(height: 6),
            if (records.isEmpty)
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#F8FAFC'),
                  borderRadius: pw.BorderRadius.circular(6),
                  border: pw.Border.all(color: PdfColor.fromHex('#E2E8F0')),
                ),
                child: pw.Text(
                  'No individual student enquiry records match this institution report.',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromHex('#475569'),
                  ),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: _headers,
                headerStyle: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
                headerDecoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#14213D'),
                ),
                cellStyle: const pw.TextStyle(fontSize: 8.5),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 5,
                ),
                data: List.generate(records.length, (i) {
                  final r = records[i];
                  return [
                    '${i + 1}',
                    _pdfSafeText(r.studentName),
                    _pdfSafeText(r.place),
                    _pdfSafeText(r.state),
                    _pdfSafeText(r.courseName),
                    _pdfSafeText(r.phoneNumber),
                    _pdfSafeText(r.institutionName),
                    _pdfSafeText(r.handledByName),
                    _statusLabel(r.status),
                  ];
                }),
              ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _pdfStat(
    String label,
    String value, {
    PdfColor? valueColor,
    PdfColor? labelColor,
  }) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 14,
            fontWeight: pw.FontWeight.bold,
            color: valueColor ?? PdfColor.fromHex('#315EFB'),
          ),
        ),
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 9, color: labelColor),
        ),
      ],
    );
  }

  /// Strictly filters [allRecords] to [institution]-specific admissions currently in Processing status.
  static List<AdmissionRecord> processingRecordsForInstitution({
    required InstitutionItem institution,
    required List<AdmissionRecord> allRecords,
  }) {
    return allRecords
        .where(
          (r) =>
              r.institutionId == institution.id &&
              r.status == AdmissionStatus.processing &&
              r.isVisibleTo(AdminRole.institutionAdmin),
        )
        .toList();
  }

  /// Formats all processing comments & latest status note for [rec] cleanly for PDF & mail body.
  static String formatProcessingCommentsSummary(AdmissionRecord rec) {
    if (rec.processingComments.isNotEmpty) {
      return rec.processingComments
          .map(
            (c) =>
                '[${c.roleLabel} - ${DateFormat('dd MMM, hh:mm a').format(c.createdAt)}] ${c.authorName}: ${c.comment}',
          )
          .join('\n');
    }
    if (rec.statusHistory.isNotEmpty) {
      return 'Latest Note: ${rec.statusHistory.last.notes} (Daily comment pending)';
    }
    return 'Daily processing comment pending';
  }

  /// Generates a Processing-only PDF report scoped strictly to [institution] with status & comments.
  static Future<Uint8List> buildInstitutionProcessingPdfBytes({
    required InstitutionItem institution,
    required List<AdmissionRecord> allRecords,
    String senderEmail = 'admission@markazknowledgecity.com',
    DateTime? reportDate,
  }) async {
    final doc = pw.Document();
    final now = reportDate ?? DateTime.now();
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(now);
    final scoped = processingRecordsForInstitution(
      institution: institution,
      allRecords: allRecords,
    );

    pw.MemoryImage? logoImage;
    try {
      final data = await rootBundle.load('assets/images/admission_emblem.png');
      logoImage = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      logoImage = null;
    }

    doc.addPage(
      pw.MultiPage(
        maxPages: 100,
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 34, height: 50),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MKC Daily Processing Admissions Report',
                        style: pw.TextStyle(
                          fontSize: 17,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#14213D'),
                        ),
                      ),
                      pw.Text(
                        _pdfSafeText(
                          '${institution.name} (${institution.shortCode}) - Processing Status Only',
                        ),
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#315EFB'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'From: ${_pdfSafeText(senderEmail)}',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  pw.Text(
                    'To: ${_pdfSafeText(institution.email)}',
                    style: const pw.TextStyle(fontSize: 9.5),
                  ),
                  pw.Text('Schedule: Daily 11:59 PM ($dateStr)', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          if (scoped.isEmpty)
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F4F6FB'),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Text(
                _pdfSafeText(
                  'No admissions currently in Processing status for ${institution.name}.',
                ),
                style: const pw.TextStyle(fontSize: 10.5),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: const [
                'S.No',
                'Admission ID',
                'Student Name',
                'Course',
                'Phone',
                'Status',
                'Daily Processing Comments & Reasons',
              ],
              headerStyle: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#14213D')),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
              data: List.generate(scoped.length, (i) {
                final r = scoped[i];
                return [
                  '${i + 1}',
                  _pdfSafeText(r.admissionId),
                  _pdfSafeText(r.studentName),
                  _pdfSafeText(r.courseName),
                  _pdfSafeText(r.phoneNumber),
                  _statusLabel(r.status),
                  _pdfSafeText(formatProcessingCommentsSummary(r)),
                ];
              }),
            ),
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FEF3C7'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Text(
              _pdfSafeText(
                'Institution Scope: ${institution.name} only | Total Processing Admissions: ${scoped.length} | Completed & Denied admissions are excluded.',
              ),
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#92400E'),
              ),
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Computes Super Admin daily summary across all institutions (status & enquiries)
  /// and all Admission Admins (daily & cumulative total enquiry counts).
  static SuperAdminDailySummaryData buildSuperAdminDailySummaryData({
    required List<AdmissionRecord> records,
    required List<InstitutionItem> institutions,
    required List<AdmissionAdminAccount> admissionAdmins,
    DateTime? reportDate,
  }) {
    final targetDate = reportDate ?? DateTime.now();

    final institutionRows = institutions.map((inst) {
      final instRecords =
          records.where((r) => r.institutionId == inst.id).toList();
      final dailyCount = instRecords
          .where((r) => AdmissionRecord.isSameCalendarDay(r.createdAt, targetDate))
          .length;
      return SuperAdminDailyInstitutionRow(
        institutionId: inst.id,
        institutionName: inst.name,
        shortCode: inst.shortCode,
        email: inst.email,
        isActive: inst.isActive,
        dailyEnquiries: dailyCount,
        totalEnquiries: instRecords.length,
        completedCount: instRecords
            .where((r) => r.status == AdmissionStatus.completed)
            .length,
        processingCount: instRecords
            .where((r) => r.status == AdmissionStatus.processing)
            .length,
        deniedCount:
            instRecords.where((r) => r.status == AdmissionStatus.denied).length,
      );
    }).toList();

    final admissionAdminRows = admissionAdmins.map((admin) {
      final adminRecords =
          records.where((r) => matchesAdmissionAdmin(r, admin)).toList();
      final dailyCount = adminRecords
          .where((r) => AdmissionRecord.isSameCalendarDay(r.createdAt, targetDate))
          .length;
      return SuperAdminDailyAdmissionAdminRow(
        adminId: admin.id,
        name: admin.name,
        email: admin.email,
        isActive: admin.isActive,
        dailyEnquiries: dailyCount,
        totalEnquiries: adminRecords.length,
        completedCount: adminRecords
            .where((r) => r.status == AdmissionStatus.completed)
            .length,
        processingCount: adminRecords
            .where((r) => r.status == AdmissionStatus.processing)
            .length,
        deniedCount:
            adminRecords.where((r) => r.status == AdmissionStatus.denied).length,
      );
    }).toList();

    final dailyTotal = records
        .where((r) => AdmissionRecord.isSameCalendarDay(r.createdAt, targetDate))
        .length;

    return SuperAdminDailySummaryData(
      reportDate: targetDate,
      dailyEnquiries: dailyTotal,
      totalEnquiries: records.length,
      completedCount:
          records.where((r) => r.status == AdmissionStatus.completed).length,
      processingCount:
          records.where((r) => r.status == AdmissionStatus.processing).length,
      deniedCount:
          records.where((r) => r.status == AdmissionStatus.denied).length,
      institutionRows: institutionRows,
      admissionAdminRows: admissionAdminRows,
    );
  }

  /// Generates the Super Admin daily PDF covering Institution admission/enquiry status
  /// and Admission Admin daily + total enquiry counts.
  static Future<Uint8List> buildSuperAdminDailyReportPdfBytes({
    required SuperAdminDailySummaryData summary,
    String senderEmail = 'admission@markazknowledgecity.com',
    String recipientEmail = 'superadmin@mkc.edu',
  }) async {
    final doc = pw.Document();
    final dateStr =
        DateFormat('dd MMM yyyy, hh:mm a').format(summary.reportDate);

    pw.MemoryImage? logoImage;
    try {
      final data = await rootBundle.load('assets/images/admission_emblem.png');
      logoImage = pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      logoImage = null;
    }

    doc.addPage(
      pw.MultiPage(
        maxPages: 100,
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 34, height: 50),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MKC Super Admin Daily Admission & Institution Status Report',
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#14213D'),
                        ),
                      ),
                      pw.Text(
                        'Admission Admin Daily/Total Enquiry Counts & Institution Status Summary',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#315EFB'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('From: $senderEmail', style: const pw.TextStyle(fontSize: 9.5)),
                  pw.Text('To: $recipientEmail', style: const pw.TextStyle(fontSize: 9.5)),
                  pw.Text('Schedule: Daily 11:59 PM ($dateStr)', style: const pw.TextStyle(fontSize: 9)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F4F6FB'),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _pdfStat('Daily Enquiries', '${summary.dailyEnquiries}'),
                _pdfStat('Total Enquiries', '${summary.totalEnquiries}'),
                _pdfStat('Completed', '${summary.completedCount}'),
                _pdfStat('Processing', '${summary.processingCount}'),
                _pdfStat('Denied', '${summary.deniedCount}'),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            '1. Institution Status & Enquiry Summary',
            style: pw.TextStyle(
              fontSize: 11.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#14213D'),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Code',
              'Institution Name',
              'Email ID',
              'Access',
              'Daily Enquiries',
              'Total Enquiries',
              'Completed',
              'Processing',
              'Denied',
            ],
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#14213D')),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            data: summary.institutionRows
                .map(
                  (r) => [
                    _pdfSafeText(r.shortCode),
                    _pdfSafeText(r.institutionName),
                    _pdfSafeText(r.email),
                    r.isActive ? 'Enabled' : 'Disabled',
                    '${r.dailyEnquiries}',
                    '${r.totalEnquiries}',
                    '${r.completedCount}',
                    '${r.processingCount}',
                    '${r.deniedCount}',
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 14),
          pw.Text(
            '2. Admission Admin Daily & Total Enquiry Counts',
            style: pw.TextStyle(
              fontSize: 11.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#14213D'),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Admission Admin',
              'Email ID',
              'Access',
              'Daily Enquiries',
              'Total Enquiries',
              'Completed',
              'Processing',
              'Denied',
            ],
            headerStyle: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#315EFB')),
            cellStyle: const pw.TextStyle(fontSize: 8),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            data: summary.admissionAdminRows
                .map(
                  (r) => [
                    _pdfSafeText(r.name),
                    _pdfSafeText(r.email),
                    r.isActive ? 'Enabled' : 'Disabled',
                    '${r.dailyEnquiries}',
                    '${r.totalEnquiries}',
                    '${r.completedCount}',
                    '${r.processingCount}',
                    '${r.deniedCount}',
                  ],
                )
                .toList(),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static List<InstitutionCourseExportRow> buildInstitutionCourseRows({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
  }) {
    final rows = <InstitutionCourseExportRow>[];
    for (final inst in institutions) {
      final instLock = inst.canAddCourses ? 'Unlocked' : 'Locked';
      final instCourses =
          courses.where((c) => c.institutionId == inst.id).toList();
      if (instCourses.isEmpty) {
        rows.add(
          InstitutionCourseExportRow(
            institutionName: inst.name,
            shortCode: inst.shortCode,
            institutionLockStatus: instLock,
            courseName: 'No courses added',
            courseCode: '-',
            category: '-',
            courseLockStatus: instLock,
            hasCourse: false,
          ),
        );
        continue;
      }
      for (final course in instCourses) {
        rows.add(
          InstitutionCourseExportRow(
            institutionName: inst.name,
            shortCode: inst.shortCode,
            institutionLockStatus: instLock,
            courseName: course.name,
            courseCode: course.code,
            category: course.category.label,
            courseLockStatus: course.enquiriesOpen ? 'Unlocked' : 'Locked',
            hasCourse: true,
          ),
        );
      }
    }
    return rows;
  }

  static ({int totalCourses, int unlockedCourses, int lockedCourses})
      _institutionCourseStats(List<InstitutionCourseExportRow> rows) {
    final actualCourses = rows.where((r) => r.hasCourse).toList();
    final unlocked =
        actualCourses.where((r) => r.courseLockStatus == 'Unlocked').length;
    final locked =
        actualCourses.where((r) => r.courseLockStatus == 'Locked').length;
    return (
      totalCourses: actualCourses.length,
      unlockedCourses: unlocked,
      lockedCourses: locked,
    );
  }

  static const List<String> _institutionCoursesHeaders = [
    'S.No',
    'Institution Name',
    'Short Code',
    'Institution Courses Lock',
    'Course Name',
    'Course Code',
    'Category',
    'Course Lock Status',
  ];

  static String buildInstitutionCoursesCsvString({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
  }) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final rows = buildInstitutionCourseRows(
      institutions: institutions,
      courses: courses,
    );
    final stats = _institutionCourseStats(rows);
    final sb = StringBuffer();
    sb.writeln(_institutionCoursesHeaders.map(esc).join(','));
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      sb.writeln(
        [
          '${i + 1}',
          esc(row.institutionName),
          esc(row.shortCode),
          esc(row.institutionLockStatus),
          esc(row.courseName),
          esc(row.courseCode),
          esc(row.category),
          esc(row.courseLockStatus),
        ].join(','),
      );
    }
    sb.writeln();
    sb.writeln('Total Institutions,${institutions.length}');
    sb.writeln('Total Courses,${stats.totalCourses}');
    sb.writeln('Unlocked Courses,${stats.unlockedCourses}');
    sb.writeln('Locked Courses,${stats.lockedCourses}');
    return sb.toString();
  }

  static Uint8List buildInstitutionCoursesExcelBytes({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
  }) {
    final excel = xl.Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];
    sheet.appendRow(
      _institutionCoursesHeaders.map(xl.TextCellValue.new).toList(),
    );

    final rows = buildInstitutionCourseRows(
      institutions: institutions,
      courses: courses,
    );
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      sheet.appendRow([
        xl.IntCellValue(i + 1),
        xl.TextCellValue(row.institutionName),
        xl.TextCellValue(row.shortCode),
        xl.TextCellValue(row.institutionLockStatus),
        xl.TextCellValue(row.courseName),
        xl.TextCellValue(row.courseCode),
        xl.TextCellValue(row.category),
        xl.TextCellValue(row.courseLockStatus),
      ]);
    }

    final stats = _institutionCourseStats(rows);
    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([
      xl.TextCellValue('Total Institutions'),
      xl.IntCellValue(institutions.length),
    ]);
    sheet.appendRow([
      xl.TextCellValue('Total Courses'),
      xl.IntCellValue(stats.totalCourses),
    ]);
    sheet.appendRow([
      xl.TextCellValue('Unlocked Courses'),
      xl.IntCellValue(stats.unlockedCourses),
    ]);
    sheet.appendRow([
      xl.TextCellValue('Locked Courses'),
      xl.IntCellValue(stats.lockedCourses),
    ]);

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  static String _pdfSafeText(String input) => input
      .replaceAll(RegExp(r'[\u2010-\u2015\u2212]'), '-')
      .replaceAll('\u2022', '|')
      .replaceAll('\u2026', '...')
      .replaceAll('\u00A0', ' ')
      .replaceAll('\u2713', 'Yes')
      .replaceAll('\u2019', "'")
      .replaceAll('\u2018', "'")
      .replaceAll('\u201C', '"')
      .replaceAll('\u201D', '"')
      .replaceAll(RegExp(r'[^\x09\x0A\x0D\x20-\x7E]'), '-');

  static String _ordinalLabel(int number) {
    final mod100 = number % 100;
    if (mod100 >= 11 && mod100 <= 13) return '${number}th';
    return switch (number % 10) {
      1 => '${number}st',
      2 => '${number}nd',
      3 => '${number}rd',
      _ => '${number}th',
    };
  }

  static PdfColor _tintWithWhite(PdfColor base, double opacity) {
    final r = 1.0 - (1.0 - base.red) * opacity;
    final g = 1.0 - (1.0 - base.green) * opacity;
    final b = 1.0 - (1.0 - base.blue) * opacity;
    return PdfColor(r, g, b);
  }

  static const List<int> _fallbackPdfAccentHexes = [
    0xFF315EFB,
    0xFF10B981,
    0xFF8B5CF6,
    0xFF14213D,
    0xFF0284C7,
    0xFFD97706,
    0xFFE11D48,
    0xFF0D9488,
  ];

  static Future<Uint8List> buildInstitutionCoursesPdfBytes({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required String downloadedBy,
  }) async {
    final doc = pw.Document();
    final rows = buildInstitutionCourseRows(
      institutions: institutions,
      courses: courses,
    );
    final stats = _institutionCourseStats(rows);
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final singleInst = institutions.length == 1 ? institutions.first : null;

    pw.MemoryImage? logoImage;
    for (final assetPath in const [
      'assets/images/admission_emblem.png',
      'assets/images/admission_emblem_sm.png',
    ]) {
      try {
        final data = await rootBundle.load(assetPath);
        logoImage = pw.MemoryImage(data.buffer.asUint8List());
        break;
      } catch (_) {
        logoImage = null;
      }
    }

    final usedColors = <int>{};
    final instSections = <pw.Widget>[];

    for (var idx = 0; idx < institutions.length; idx++) {
      final inst = institutions[idx];
      var colorInt = inst.crestColor.toARGB32();
      if (!usedColors.add(colorInt)) {
        for (final candidate in _fallbackPdfAccentHexes) {
          if (usedColors.add(candidate)) {
            colorInt = candidate;
            break;
          }
        }
      }
      final accent = PdfColor.fromInt(colorInt);
      final headerTint = _tintWithWhite(accent, 0.12);
      final altRowTint = _tintWithWhite(accent, 0.04);
      final instCourses =
          courses.where((c) => c.institutionId == inst.id).toList();
      final ordinal = _ordinalLabel(idx + 1);

      instSections.add(
        pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 12),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: accent, width: 1.1),
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: pw.BoxDecoration(
                  color: headerTint,
                  border: pw.Border(
                    left: pw.BorderSide(color: accent, width: 5),
                    bottom: pw.BorderSide(color: accent, width: 0.7),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Expanded(
                      child: pw.Row(
                        children: [
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: pw.BoxDecoration(
                              color: accent,
                              borderRadius: pw.BorderRadius.circular(5),
                            ),
                            child: pw.Text(
                              _pdfSafeText(inst.shortCode),
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.white,
                              ),
                            ),
                          ),
                          pw.SizedBox(width: 9),
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  '$ordinal Institution: ${_pdfSafeText(inst.name)}',
                                  style: pw.TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColor.fromHex('#14213D'),
                                  ),
                                ),
                                pw.Text(
                                  'Number of Courses: ${instCourses.length} | Institution Lock: ${inst.canAddCourses ? 'Unlocked' : 'Locked'}',
                                  style: pw.TextStyle(
                                    fontSize: 8.5,
                                    color: PdfColor.fromHex('#475569'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius: pw.BorderRadius.circular(4),
                        border: pw.Border.all(color: accent, width: 0.8),
                      ),
                      child: pw.Text(
                        '${instCourses.length} Courses',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: accent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (instCourses.isEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(10),
                  child: pw.Text(
                    'No courses configured for ${_pdfSafeText(inst.shortCode)} yet.',
                    style: pw.TextStyle(
                      fontSize: 9,
                      color: PdfColor.fromHex('#64748B'),
                    ),
                  ),
                )
              else
                pw.TableHelper.fromTextArray(
                  headers: const [
                    '#',
                    'Name of Course',
                    'Course Code',
                    'Category',
                    'Course Lock Status',
                  ],
                  headerStyle: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.white,
                  ),
                  headerDecoration: pw.BoxDecoration(color: accent),
                  oddRowDecoration: pw.BoxDecoration(color: altRowTint),
                  cellStyle: const pw.TextStyle(fontSize: 8.5),
                  cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  border: pw.TableBorder(
                    horizontalInside: pw.BorderSide(
                      color: _tintWithWhite(accent, 0.22),
                      width: 0.5,
                    ),
                  ),
                  data: List.generate(instCourses.length, (i) {
                    final course = instCourses[i];
                    return [
                      '${i + 1}',
                      _pdfSafeText(course.name),
                      _pdfSafeText(course.code),
                      _pdfSafeText(course.category.label),
                      course.enquiriesOpen ? 'Unlocked' : 'Locked',
                    ];
                  }),
                ),
            ],
          ),
        ),
      );
    }

    doc.addPage(
      pw.MultiPage(
        maxPages: 100,
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 38, height: 54),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'MKC ADMISSION',
                        style: pw.TextStyle(
                          fontSize: 17,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#14213D'),
                        ),
                      ),
                      pw.Text(
                        singleInst != null
                            ? 'Markaz Knowledge City | ${_pdfSafeText(singleInst.name)} Courses'
                            : 'Markaz Knowledge City | Institutions & Courses Report',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromHex('#315EFB'),
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Downloaded By: ${_pdfSafeText(downloadedBy)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Download Date: $dateStr',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F4F6FB'),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColor.fromHex('#DCE3F2')),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _pdfStat('Total Institutions', '${institutions.length}'),
                _pdfStat('Total Courses', '${stats.totalCourses}'),
                _pdfStat('Unlocked Courses', '${stats.unlockedCourses}'),
                _pdfStat('Locked Courses', '${stats.lockedCourses}'),
              ],
            ),
          ),
          pw.SizedBox(height: 14),
          ...instSections,
        ],
      ),
    );

    return doc.save();
  }

  static Future<String> exportInstitutionCourses({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required ExportFormat format,
    required String downloadedBy,
  }) async {
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filePrefix = institutions.length == 1
        ? 'MKC_${_sanitizeFileToken(institutions.first.shortCode)}_Courses'
        : 'MKC_Institutions_Courses';

    switch (format) {
      case ExportFormat.excel:
        final bytes = buildInstitutionCoursesExcelBytes(
          institutions: institutions,
          courses: courses,
        );
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.xlsx',
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      case ExportFormat.csv:
        final csvStr = buildInstitutionCoursesCsvString(
          institutions: institutions,
          courses: courses,
        );
        return saveExportBytes(
          bytes: Uint8List.fromList(utf8.encode(csvStr)),
          fileName: '${filePrefix}_$stamp.csv',
          mimeType: 'text/csv;charset=utf-8;',
        );
      case ExportFormat.googleSheets:
        final csvStr = buildInstitutionCoursesCsvString(
          institutions: institutions,
          courses: courses,
        );
        final bom = [0xEF, 0xBB, 0xBF];
        return saveExportBytes(
          bytes: Uint8List.fromList([...bom, ...utf8.encode(csvStr)]),
          fileName: '${filePrefix}_GoogleSheets_$stamp.csv',
          mimeType: 'text/csv;charset=utf-8;',
        );
      case ExportFormat.pdf:
        final bytes = await buildInstitutionCoursesPdfBytes(
          institutions: institutions,
          courses: courses,
          downloadedBy: downloadedBy,
        );
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.pdf',
          mimeType: 'application/pdf',
        );
    }
  }

  static AllInstitutionReportData buildAllInstitutionReportData({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
  }) {
    final instIds = institutions.map((i) => i.id).toSet();
    final scopedRecords =
        records.where((r) => instIds.contains(r.institutionId)).toList();
    final overall = _summary(scopedRecords);

    final institutionRows = <InstitutionReportTotalRow>[];
    final courseRows = <InstitutionReportCourseRow>[];

    for (final inst in institutions) {
      final instRecords =
          scopedRecords.where((r) => r.institutionId == inst.id).toList();
      final instSummary = _summary(instRecords);
      institutionRows.add(
        InstitutionReportTotalRow(
          institutionName: inst.name,
          totalEnquiries: instSummary.total,
          completed: instSummary.completed,
          onProcessing: instSummary.processing,
          declined: instSummary.denied,
        ),
      );

      final courseNames = <String>[];
      final seenLower = <String>{};
      for (final c in courses.where((c) => c.institutionId == inst.id)) {
        final key = c.name.trim().toLowerCase();
        if (key.isNotEmpty && seenLower.add(key)) {
          courseNames.add(c.name.trim());
        }
      }
      for (final r in instRecords) {
        final key = r.courseName.trim().toLowerCase();
        if (key.isNotEmpty && seenLower.add(key)) {
          courseNames.add(r.courseName.trim());
        }
      }

      if (courseNames.isEmpty) {
        courseRows.add(
          InstitutionReportCourseRow(
            institutionName: inst.name,
            courseName: 'No courses added',
            totalEnquiries: 0,
            completed: 0,
            onProcessing: 0,
            declined: 0,
          ),
        );
        continue;
      }

      for (final courseName in courseNames) {
        final matched = instRecords
            .where(
              (r) =>
                  r.courseName.trim().toLowerCase() ==
                  courseName.toLowerCase(),
            )
            .toList();
        final s = _summary(matched);
        courseRows.add(
          InstitutionReportCourseRow(
            institutionName: inst.name,
            courseName: courseName,
            totalEnquiries: s.total,
            completed: s.completed,
            onProcessing: s.processing,
            declined: s.denied,
          ),
        );
      }
    }

    return AllInstitutionReportData(
      totalEnquiries: overall.total,
      completed: overall.completed,
      onProcessing: overall.processing,
      declined: overall.denied,
      institutionRows: institutionRows,
      courseRows: courseRows,
    );
  }

  static const List<String> _allInstitutionCourseHeaders = [
    'S.No',
    'Institution Name',
    'Course',
    'Total Enquiry',
    'Completed',
    'On Processing',
    'Declined',
  ];

  static String buildAllInstitutionReportCsvString({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
  }) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final data = buildAllInstitutionReportData(
      institutions: institutions,
      courses: courses,
      records: records,
    );
    final sb = StringBuffer();
    sb.writeln('Summary Metric,Count');
    sb.writeln('Total Enquiries,${data.totalEnquiries}');
    sb.writeln('On Processing,${data.onProcessing}');
    sb.writeln('Declined,${data.declined}');
    sb.writeln('Completed,${data.completed}');
    sb.writeln();
    sb.writeln(_allInstitutionCourseHeaders.map(esc).join(','));
    for (var i = 0; i < data.courseRows.length; i++) {
      final row = data.courseRows[i];
      sb.writeln(
        [
          '${i + 1}',
          esc(row.institutionName),
          esc(row.courseName),
          '${row.totalEnquiries}',
          '${row.completed}',
          '${row.onProcessing}',
          '${row.declined}',
        ].join(','),
      );
    }
    sb.writeln();
    sb.writeln(
      [
        'S.No',
        'Institution Name',
        'Total Enquiry',
        'Completed',
        'On Processing',
        'Declined',
      ].map(esc).join(','),
    );
    for (var i = 0; i < data.institutionRows.length; i++) {
      final row = data.institutionRows[i];
      sb.writeln(
        [
          '${i + 1}',
          esc(row.institutionName),
          '${row.totalEnquiries}',
          '${row.completed}',
          '${row.onProcessing}',
          '${row.declined}',
        ].join(','),
      );
    }
    return sb.toString();
  }

  static Uint8List buildAllInstitutionReportExcelBytes({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
  }) {
    final excel = xl.Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];
    final data = buildAllInstitutionReportData(
      institutions: institutions,
      courses: courses,
      records: records,
    );

    sheet.appendRow([
      xl.TextCellValue('Total Enquiries'),
      xl.IntCellValue(data.totalEnquiries),
      xl.TextCellValue('On Processing'),
      xl.IntCellValue(data.onProcessing),
      xl.TextCellValue('Declined'),
      xl.IntCellValue(data.declined),
      xl.TextCellValue('Completed'),
      xl.IntCellValue(data.completed),
    ]);
    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow(
      _allInstitutionCourseHeaders.map(xl.TextCellValue.new).toList(),
    );
    for (var i = 0; i < data.courseRows.length; i++) {
      final row = data.courseRows[i];
      sheet.appendRow([
        xl.IntCellValue(i + 1),
        xl.TextCellValue(row.institutionName),
        xl.TextCellValue(row.courseName),
        xl.IntCellValue(row.totalEnquiries),
        xl.IntCellValue(row.completed),
        xl.IntCellValue(row.onProcessing),
        xl.IntCellValue(row.declined),
      ]);
    }
    sheet.appendRow([xl.TextCellValue('')]);
    sheet.appendRow([
      xl.TextCellValue('S.No'),
      xl.TextCellValue('Institution Name'),
      xl.TextCellValue('Total Enquiry'),
      xl.TextCellValue('Completed'),
      xl.TextCellValue('On Processing'),
      xl.TextCellValue('Declined'),
    ]);
    for (var i = 0; i < data.institutionRows.length; i++) {
      final row = data.institutionRows[i];
      sheet.appendRow([
        xl.IntCellValue(i + 1),
        xl.TextCellValue(row.institutionName),
        xl.IntCellValue(row.totalEnquiries),
        xl.IntCellValue(row.completed),
        xl.IntCellValue(row.onProcessing),
        xl.IntCellValue(row.declined),
      ]);
    }

    final encoded = excel.encode();
    return Uint8List.fromList(encoded ?? const []);
  }

  static Future<Uint8List> buildAllInstitutionReportPdfBytes({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
    required String downloadedBy,
  }) async {
    final doc = pw.Document();
    final data = buildAllInstitutionReportData(
      institutions: institutions,
      courses: courses,
      records: records,
    );
    final dateStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final singleInst = institutions.length == 1 ? institutions.first : null;

    pw.MemoryImage? logoImage;
    try {
      final img = await rootBundle.load('assets/images/admission_emblem.png');
      logoImage = pw.MemoryImage(img.buffer.asUint8List());
    } catch (_) {
      logoImage = null;
    }

    doc.addPage(
      pw.MultiPage(
        maxPages: 100,
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Row(
                children: [
                  if (logoImage != null) ...[
                    pw.Image(logoImage, width: 34, height: 50),
                    pw.SizedBox(width: 12),
                  ],
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        _pdfSafeText(
                          singleInst != null
                              ? 'MKC Institution Report - ${singleInst.name}'
                              : 'MKC All Institution Report',
                        ),
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromHex('#14213D'),
                        ),
                      ),
                      pw.Text(
                        'Markaz Knowledge City | Institution & Course Enquiries Breakdown',
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromHex('#64748B'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Downloaded By: ${_pdfSafeText(downloadedBy)}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text(
                    'Download Date: $dateStr',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F4F6FB'),
              borderRadius: pw.BorderRadius.circular(8),
              border: pw.Border.all(color: PdfColor.fromHex('#DCE3F2')),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
              children: [
                _pdfStat('Total Enquiries', '${data.totalEnquiries}'),
                _pdfStat('On Processing', '${data.onProcessing}'),
                _pdfStat('Declined', '${data.declined}'),
                _pdfStat('Completed', '${data.completed}'),
                _pdfStat('Total Institutions', '${institutions.length}'),
              ],
            ),
          ),
          ..._buildInstitutionHierarchyPdfWidgets(
            institutions: institutions,
            courses: courses,
            records: records,
            admins: _resolveAdmissionAdminsForExport(records: records),
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<String> exportAllInstitutionReport({
    required List<InstitutionItem> institutions,
    required List<CourseItem> courses,
    required List<AdmissionRecord> records,
    required ExportFormat format,
    required String downloadedBy,
  }) async {
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final filePrefix = institutions.length == 1
        ? 'MKC_${_sanitizeFileToken(institutions.first.shortCode)}_Report'
        : 'MKC_All_Institution_Report';

    switch (format) {
      case ExportFormat.excel:
        final bytes = buildAllInstitutionReportExcelBytes(
          institutions: institutions,
          courses: courses,
          records: records,
        );
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.xlsx',
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );
      case ExportFormat.csv:
        final csvStr = buildAllInstitutionReportCsvString(
          institutions: institutions,
          courses: courses,
          records: records,
        );
        return saveExportBytes(
          bytes: Uint8List.fromList(utf8.encode(csvStr)),
          fileName: '${filePrefix}_$stamp.csv',
          mimeType: 'text/csv;charset=utf-8;',
        );
      case ExportFormat.googleSheets:
        final csvStr = buildAllInstitutionReportCsvString(
          institutions: institutions,
          courses: courses,
          records: records,
        );
        final bom = [0xEF, 0xBB, 0xBF];
        return saveExportBytes(
          bytes: Uint8List.fromList([...bom, ...utf8.encode(csvStr)]),
          fileName: '${filePrefix}_GoogleSheets_$stamp.csv',
          mimeType: 'text/csv;charset=utf-8;',
        );
      case ExportFormat.pdf:
        final bytes = await buildAllInstitutionReportPdfBytes(
          institutions: institutions,
          courses: courses,
          records: records,
          downloadedBy: downloadedBy,
        );
        return saveExportBytes(
          bytes: bytes,
          fileName: '${filePrefix}_$stamp.pdf',
          mimeType: 'application/pdf',
        );
    }
  }
}
