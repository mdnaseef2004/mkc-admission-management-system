import 'package:flutter/material.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../services/export_service.dart';

Future<void> showDownloadSheet(
  BuildContext context, {
  required List<AdmissionRecord> records,
  required String downloadedBy,
  String? customSubtitle,
  String? scopeInstitutionName,
  String? scopeAdmissionAdminName,
  bool includeAdmissionAdminBreakdown = false,
  List<InstitutionItem>? institutions,
  List<CourseItem>? courses,
  List<AdmissionAdminAccount>? admissionAdmins,
}) {
  final isSingle = records.length == 1 && institutions == null;
  final singleRec = isSingle ? records.first : null;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _DownloadFormatSheet(
      title: isSingle ? 'DOWNLOAD STUDENT DATA' : 'DOWNLOAD',
      subtitle: customSubtitle ??
          (isSingle
              ? '${singleRec!.studentName} (${singleRec.admissionId})'
              : 'Export ${records.length} admission records.'),
      onExport: (format) => AdmissionExportService.exportRecords(
        records: records,
        format: format,
        downloadedBy: downloadedBy,
        scopeInstitutionName: scopeInstitutionName,
        scopeAdmissionAdminName: scopeAdmissionAdminName,
        includeAdmissionAdminBreakdown: includeAdmissionAdminBreakdown,
        institutions: institutions,
        courses: courses,
        admissionAdmins: admissionAdmins,
      ),
    ),
  );
}

Future<void> showInstitutionCoursesDownloadSheet(
  BuildContext context, {
  required List<InstitutionItem> institutions,
  required List<CourseItem> courses,
  required String downloadedBy,
}) {
  final singleInst = institutions.length == 1 ? institutions.first : null;
  final courseCount = singleInst != null
      ? courses.where((c) => c.institutionId == singleInst.id).length
      : courses.length;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _DownloadFormatSheet(
      title: 'DOWNLOAD INSTITUTIONS & COURSES',
      subtitle: singleInst != null
          ? 'Export ${singleInst.name} ($courseCount courses & lock status).'
          : 'Export all ${institutions.length} institutions, $courseCount courses & Locked/Unlocked status.',
      onExport: (format) => AdmissionExportService.exportInstitutionCourses(
        institutions: institutions,
        courses: courses,
        format: format,
        downloadedBy: downloadedBy,
      ),
    ),
  );
}

Future<void> showAllInstitutionsReportDownloadSheet(
  BuildContext context, {
  required List<InstitutionItem> institutions,
  required List<CourseItem> courses,
  required List<AdmissionRecord> records,
  required String downloadedBy,
}) {
  final singleInst = institutions.length == 1 ? institutions.first : null;

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _DownloadFormatSheet(
      title: 'DOWNLOAD ALL INSTITUTION REPORT',
      subtitle: singleInst != null
          ? 'Export ${singleInst.name} total enquiries, on processing, declined & course breakdown.'
          : 'Export all ${institutions.length} institutions with course-wise total enquiry, completed, on processing & declined.',
      onExport: (format) => AdmissionExportService.exportAllInstitutionReport(
        institutions: institutions,
        courses: courses,
        records: records,
        format: format,
        downloadedBy: downloadedBy,
      ),
    ),
  );
}

class _DownloadFormatSheet extends StatefulWidget {
  final String title;
  final String subtitle;
  final Future<String> Function(ExportFormat format) onExport;

  const _DownloadFormatSheet({
    required this.title,
    required this.subtitle,
    required this.onExport,
  });

  @override
  State<_DownloadFormatSheet> createState() => _DownloadFormatSheetState();
}

class _DownloadFormatSheetState extends State<_DownloadFormatSheet> {
  bool _busy = false;

  Future<void> _trigger(ExportFormat format) async {
    setState(() => _busy = true);
    final result = await widget.onExport(format);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result),
        backgroundColor: AppColors.statusCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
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
          Text(
            widget.title,
            style: AppTypography.bold(size: 18, color: primaryText),
          ),
          const SizedBox(height: 4),
          Text(
            widget.subtitle,
            style: AppTypography.regular(size: 13, color: secondaryText),
          ),
          const SizedBox(height: 16),
          if (_busy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            _FormatTile(
              icon: Icons.table_view_rounded,
              color: AppColors.statusCompleted,
              title: 'Excel',
              onTap: () => _trigger(ExportFormat.excel),
            ),
            const SizedBox(height: 8),
            _FormatTile(
              icon: Icons.description_outlined,
              color: AppColors.royalBlue,
              title: 'CSV',
              onTap: () => _trigger(ExportFormat.csv),
            ),
            const SizedBox(height: 8),
            _FormatTile(
              icon: Icons.grid_on_rounded,
              color: AppColors.statusProcessing,
              title: 'Sheets',
              onTap: () => _trigger(ExportFormat.googleSheets),
            ),
            const SizedBox(height: 8),
            _FormatTile(
              icon: Icons.picture_as_pdf_rounded,
              color: AppColors.statusDenied,
              title: 'PDF',
              onTap: () => _trigger(ExportFormat.pdf),
            ),
          ],
        ],
      ),
    );
  }
}

class _FormatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;

  const _FormatTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkInputFill : AppColors.lightBackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTypography.semiBold(size: 14, color: primaryText),
              ),
            ),
            const Icon(Icons.download_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}
