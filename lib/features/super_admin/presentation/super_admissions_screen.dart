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
import '../../admission_admin/presentation/add_admission_screen.dart';
import '../../admission_admin/presentation/admission_detail_screen.dart';
import '../../admission_admin/presentation/widgets/download_sheet.dart';
import '../../institution_admin/presentation/widgets/status_decision_sheet.dart';
import 'widgets/admin_credential_sheets.dart';

/// System-wide Admissions Manager exclusive to Super Admin.
/// Includes Completed-admission edit, status override, visibility control, and Super-Admin-only delete privileges.
class SuperAdmissionsScreen extends ConsumerStatefulWidget {
  const SuperAdmissionsScreen({super.key});

  @override
  ConsumerState<SuperAdmissionsScreen> createState() =>
      _SuperAdmissionsScreenState();
}

class _SuperAdmissionsScreenState extends ConsumerState<SuperAdmissionsScreen> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl =
        TextEditingController(text: ref.read(superRecordsFilterProvider).search);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _launchContact(Uri uri, String fallbackLabel) async {
    try {
      final ok = await launchUrl(uri);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fallbackLabel: ${uri.path}')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$fallbackLabel: ${uri.path}')),
        );
      }
    }
  }

  Future<void> _openFilterSheet(
    RecordsFilterState filterState,
    AdmissionsState appState,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var tempStatus = filterState.statusFilter;
        var tempInstId = filterState.institutionFilter;
        var tempDate = filterState.datePreset;
        var tempFrom =
            filterState.fromDate ?? DateTime.now().subtract(const Duration(days: 7));
        var tempTo = filterState.toDate ?? DateTime.now();
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return StatefulBuilder(
          builder: (ctx, setSheetState) => Container(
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
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Filter Admissions', style: AppTypography.bold(size: 18)),
                      TextButton(
                        onPressed: () {
                          ref.read(superRecordsFilterProvider.notifier).resetAll();
                          _searchCtrl.clear();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Institution', style: AppTypography.semiBold(size: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All Institutions'),
                        selected: tempInstId == null,
                        onSelected: (_) => setSheetState(() => tempInstId = null),
                      ),
                      ...appState.institutions.map(
                        (inst) => ChoiceChip(
                          label: Text(inst.shortCode),
                          selected: tempInstId == inst.id,
                          onSelected: (_) =>
                              setSheetState(() => tempInstId = inst.id),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Status', style: AppTypography.semiBold(size: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: tempStatus == null,
                        onSelected: (_) => setSheetState(() => tempStatus = null),
                      ),
                      ...AdmissionStatus.values.map(
                        (s) => ChoiceChip(
                          label: Text(s.label),
                          selected: tempStatus == s,
                          onSelected: (_) => setSheetState(() => tempStatus = s),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Date Range', style: AppTypography.semiBold(size: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: DateFilterPreset.values.map((preset) {
                      return ChoiceChip(
                        label: Text(preset.label),
                        selected: tempDate == preset,
                        onSelected: (_) async {
                          if (preset == DateFilterPreset.dateToDate) {
                            final range = await showDateRangePicker(
                              context: ctx,
                              firstDate: DateTime(2024),
                              lastDate: DateTime.now().add(const Duration(days: 1)),
                              initialDateRange:
                                  DateTimeRange(start: tempFrom, end: tempTo),
                            );
                            if (range != null) {
                              setSheetState(() {
                                tempDate = DateFilterPreset.dateToDate;
                                tempFrom = range.start;
                                tempTo = range.end;
                              });
                            }
                          } else {
                            setSheetState(() => tempDate = preset);
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        ref.read(superRecordsFilterProvider.notifier).applyFilters(
                              status: tempStatus,
                              institutionId: tempInstId,
                              datePreset: tempDate,
                              fromDate: tempFrom,
                              toDate: tempTo,
                            );
                        Navigator.pop(ctx);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Apply Filters'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = ref.watch(admissionsProvider);
    final filterState = ref.watch(superRecordsFilterProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final filtered = filterAndSortAdmissions(appState.records, filterState);
    final activeInst = filterState.institutionFilter == null
        ? null
        : appState.institutions.cast<InstitutionItem?>().firstWhere(
              (i) => i?.id == filterState.institutionFilter,
              orElse: () => null,
            );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'All MKC Admissions',
                        style: AppTypography.bold(size: 20, color: primaryText),
                      ),
                      Text(
                        activeInst == null
                            ? '${filtered.length} applications across ${appState.institutions.length} institutions'
                            : '${filtered.length} applications in ${activeInst.shortCode}',
                        style: AppTypography.regular(
                          size: 12.5,
                          color: secondaryText,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _openFilterSheet(filterState, appState),
                        icon: const Icon(Icons.tune_rounded, size: 17),
                        label: const Text('Filter'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: () => showDownloadSheet(
                          context,
                          records: filtered,
                          downloadedBy: session?.displayName ?? 'Super Admin',
                        ),
                        icon: const Icon(Icons.download_rounded, size: 17),
                        label: const Text('Export'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.royalBlue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) =>
                    ref.read(superRecordsFilterProvider.notifier).setSearch(v),
                decoration: InputDecoration(
                  hintText: 'Search by student, MKC ID, place, course, or phone...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            ref
                                .read(superRecordsFilterProvider.notifier)
                                .setSearch('');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: filterState.statusFilter == null,
                      onSelected: (_) => ref
                          .read(superRecordsFilterProvider.notifier)
                          .setStatus(null),
                    ),
                    const SizedBox(width: 8),
                    ...AdmissionStatus.values.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(s.label),
                          selected: filterState.statusFilter == s,
                          onSelected: (_) => ref
                              .read(superRecordsFilterProvider.notifier)
                              .setStatus(s),
                        ),
                      ),
                    ),
                    if (activeInst != null)
                      InputChip(
                        label: Text(activeInst.shortCode),
                        selected: true,
                        onDeleted: () => ref
                            .read(superRecordsFilterProvider.notifier)
                            .setInstitution(null),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search_off_rounded,
                        size: 46,
                        color: secondaryText,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No matching admissions found.',
                        style: AppTypography.semiBold(size: 15, color: primaryText),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final rec = filtered[index];
                    final isCompleted = rec.status == AdmissionStatus.completed;
                    final instPhone = appState.resolveInstitutionPhone(rec);
                    final adminPhone = appState.resolveAdmissionAdminPhone(rec);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SoftCard(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AdmissionDetailScreen(
                              admissionId: rec.admissionId,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        AppColors.royalBlue.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    rec.admissionId,
                                    style: AppTypography.bold(
                                      size: 11.5,
                                      color: AppColors.royalBlue,
                                    ),
                                  ),
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.violet
                                            .withValues(alpha: 0.10),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        rec.institutionName,
                                        style: AppTypography.medium(
                                          size: 11,
                                          color: AppColors.violet,
                                        ),
                                      ),
                                    ),
                                    if (rec.isHiddenAnywhere)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.statusDenied
                                              .withValues(alpha: 0.12),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          rec.hiddenAudienceLabel,
                                          style: AppTypography.semiBold(
                                            size: 10.5,
                                            color: AppColors.statusDenied,
                                          ),
                                        ),
                                      ),
                                    StatusBadge(status: rec.status),
                                    if (rec.status == AdmissionStatus.processing)
                                      DailyCommentStatusBadge(
                                        record: rec,
                                        viewerRole: AdminRole.superAdmin,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              rec.studentName,
                              style: AppTypography.bold(size: 15, color: primaryText),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${rec.courseName} • ${rec.place}, ${rec.district}',
                              style: AppTypography.regular(
                                size: 12.5,
                                color: secondaryText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Submitted ${DateFormat('dd MMM yyyy').format(rec.createdAt)}',
                                  style: AppTypography.medium(
                                    size: 11.5,
                                    color: secondaryText,
                                  ),
                                ),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (instPhone.trim().isNotEmpty)
                                      Tooltip(
                                        message: 'Call ${rec.institutionName}',
                                        child: OutlinedButton.icon(
                                          onPressed: () => _launchContact(
                                            Uri(scheme: 'tel', path: instPhone),
                                            'Call Institution (${rec.institutionName})',
                                          ),
                                          icon: const Icon(
                                            Icons.call_rounded,
                                            size: 15,
                                          ),
                                          label: const Text('Call Institution'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.royalBlue,
                                            side: BorderSide(
                                              color: AppColors.royalBlue
                                                  .withValues(alpha: 0.35),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            minimumSize: const Size(0, 32),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                    if (adminPhone.trim().isNotEmpty)
                                      Tooltip(
                                        message: 'Call ${rec.handledByName}',
                                        child: OutlinedButton.icon(
                                          onPressed: () => _launchContact(
                                            Uri(scheme: 'tel', path: adminPhone),
                                            'Call Admission Admin (${rec.handledByName})',
                                          ),
                                          icon: const Icon(
                                            Icons.support_agent_rounded,
                                            size: 15,
                                          ),
                                          label: const Text('Call Admission Admin'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: AppColors.deepNavy,
                                            side: BorderSide(
                                              color: AppColors.deepNavy
                                                  .withValues(alpha: 0.25),
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            minimumSize: const Size(0, 32),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          showVisibilityControlSheet(
                                        context: context,
                                        ref: ref,
                                        record: rec,
                                      ),
                                      icon: Icon(
                                        rec.isHiddenAnywhere
                                            ? Icons.visibility_rounded
                                            : Icons.visibility_off_outlined,
                                        size: 15,
                                      ),
                                      label: Text(
                                        rec.isHiddenAnywhere
                                            ? 'Hide / Unhide'
                                            : 'Hide',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: rec.isHiddenAnywhere
                                            ? AppColors.statusDenied
                                            : primaryText,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              EditAdmissionScreen(record: rec),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 15,
                                      ),
                                      label: Text(
                                        isCompleted ? 'Edit (Override)' : 'Edit',
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.violet,
                                        side: BorderSide(
                                          color: AppColors.violet
                                              .withValues(alpha: 0.4),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    FilledButton.icon(
                                      onPressed: () => showStatusDecisionSheet(
                                        context: context,
                                        ref: ref,
                                        record: rec,
                                        actorRole: AdminRole.superAdmin,
                                        actorInstitutionId: null,
                                        actorName:
                                            session?.displayName ?? 'Super Admin',
                                      ),
                                      icon: const Icon(
                                        Icons.fact_check_outlined,
                                        size: 15,
                                      ),
                                      label: const Text('Update Status'),
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.royalBlue,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => showDeleteAdmissionDialog(
                                        context: context,
                                        ref: ref,
                                        record: rec,
                                      ),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 15,
                                      ),
                                      label: const Text('Delete'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.statusDenied,
                                        side: BorderSide(
                                          color: AppColors.statusDenied
                                              .withValues(alpha: 0.45),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 6,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
