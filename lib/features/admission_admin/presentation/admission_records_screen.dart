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
import '../../../../core/widgets/hidden_admission_card.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import 'add_admission_screen.dart';
import 'admission_detail_screen.dart';
import 'widgets/download_sheet.dart';

class AdmissionRecordsScreen extends ConsumerStatefulWidget {
  const AdmissionRecordsScreen({super.key});

  @override
  ConsumerState<AdmissionRecordsScreen> createState() => _AdmissionRecordsScreenState();
}

class _AdmissionRecordsScreenState extends ConsumerState<AdmissionRecordsScreen> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: ref.read(recordsFilterProvider).search);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _callOrMessage(BuildContext context, Uri uri, String label) async {
    try {
      final ok = await launchUrl(uri);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label: ${uri.path}')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label: ${uri.path}')),
        );
      }
    }
  }

  Future<void> _openFilterSheet(
    List<InstitutionItem> institutions,
    RecordsFilterState filterState,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var tempStatus = filterState.statusFilter;
        var tempInst = filterState.institutionFilter;
        var tempDate = filterState.datePreset;
        var tempFrom = filterState.fromDate ?? DateTime.now().subtract(const Duration(days: 7));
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
                      Text('FILTER', style: AppTypography.bold(size: 17)),
                      TextButton(
                        onPressed: () {
                          setSheetState(() {
                            tempStatus = null;
                            tempInst = null;
                            tempDate = DateFilterPreset.all;
                          });
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text('Date Filter', style: AppTypography.medium(size: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: DateFilterPreset.values.map((preset) {
                      return ChoiceChip(
                        label: Text(preset.label),
                        selected: tempDate == preset,
                        onSelected: (_) => setSheetState(() => tempDate = preset),
                      );
                    }).toList(),
                  ),
                  if (tempDate == DateFilterPreset.dateToDate) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: tempFrom,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(DateTime.now().year + 2),
                              );
                              if (d != null) setSheetState(() => tempFrom = d);
                            },
                            icon: const Icon(Icons.date_range_rounded, size: 16),
                            label: Text('From: ${DateFormat('dd MMM yy').format(tempFrom)}'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: tempTo,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(DateTime.now().year + 2),
                              );
                              if (d != null) setSheetState(() => tempTo = d);
                            },
                            icon: const Icon(Icons.date_range_rounded, size: 16),
                            label: Text('To: ${DateFormat('dd MMM yy').format(tempTo)}'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text('Admission Status', style: AppTypography.medium(size: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: tempStatus == null,
                        onSelected: (_) => setSheetState(() => tempStatus = null),
                      ),
                      ...AdmissionStatus.values.map(
                        (st) => ChoiceChip(
                          label: Text(st.name[0].toUpperCase() + st.name.substring(1)),
                          selected: tempStatus == st,
                          onSelected: (_) => setSheetState(() => tempStatus = st),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('Institution', style: AppTypography.medium(size: 13)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String?>(
                    initialValue: tempInst,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: null, child: Text('All Institutions')),
                      ...institutions.map(
                        (inst) => DropdownMenuItem(
                          value: inst.id,
                          child: Text(inst.name, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                    onChanged: (v) => setSheetState(() => tempInst = v),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        ref.read(recordsFilterProvider.notifier).applyFilters(
                              status: tempStatus,
                              institutionId: tempInst,
                              datePreset: tempDate,
                              fromDate: tempFrom,
                              toDate: tempTo,
                            );
                        Navigator.pop(ctx);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.royalBlue,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
    final state = ref.watch(admissionsProvider);
    final filterState = ref.watch(recordsFilterProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    if (_searchCtrl.text != filterState.search) {
      _searchCtrl.value = TextEditingValue(
        text: filterState.search,
        selection: TextSelection.collapsed(offset: filterState.search.length),
      );
    }

    final filtered = filterAndSortAdmissions(
      state.records,
      filterState,
      viewerRole: AdminRole.admissionAdmin,
    );
    final exportable = filtered
        .where((r) => r.isVisibleTo(AdminRole.admissionAdmin))
        .toList();

    final dailyDueCount = state
        .dailyProcessingCommentsDueFor(role: AdminRole.admissionAdmin)
        .length;
    final hasActiveFilter = filterState.statusFilter != null ||
        filterState.institutionFilter != null ||
        filterState.datePreset != DateFilterPreset.all;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => ref.read(recordsFilterProvider.notifier).setSearch(v),
                decoration: const InputDecoration(
                  hintText: 'Search ID, student, place, course or phone...',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openFilterSheet(state.institutions, filterState),
                    icon: const Icon(Icons.tune_rounded, size: 17),
                    label: Text(
                      hasActiveFilter ? 'Filter (${filtered.length})' : 'Filter',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: hasActiveFilter ? AppColors.royalBlue : null,
                      side: hasActiveFilter
                          ? const BorderSide(color: AppColors.royalBlue)
                          : null,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  if (hasActiveFilter) ...[
                    const SizedBox(width: 6),
                    TextButton(
                      onPressed: () => ref.read(recordsFilterProvider.notifier).resetAll(),
                      child: const Text('Clear'),
                    ),
                  ],
                  const SizedBox(width: 8),
                  PopupMenuButton<RecordSort>(
                    initialValue: filterState.sort,
                    onSelected: (v) => ref.read(recordsFilterProvider.notifier).setSort(v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: RecordSort.newest, child: Text('Newest First')),
                      PopupMenuItem(value: RecordSort.oldest, child: Text('Oldest First')),
                      PopupMenuItem(value: RecordSort.nameAZ, child: Text('Name A–Z')),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.sort_rounded, size: 17),
                          const SizedBox(width: 5),
                          Text('Sort', style: AppTypography.medium(size: 13)),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  // Single bulk DOWNLOAD button for filtered dataset
                  FilledButton.icon(
                    onPressed: () => showDownloadSheet(
                      context,
                      records: exportable,
                      downloadedBy: session?.displayName ?? 'Admission Admin',
                      includeAdmissionAdminBreakdown: true,
                    ),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text('DOWNLOAD'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.deepNavy,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              if (dailyDueCount > 0) ...[
                const SizedBox(height: 10),
                DailyDueReminderBanner(
                  dueCount: dailyDueCount,
                  roleLabel: 'Admission Admin',
                  onReviewTap: () => showDailyProcessingNotificationsSheet(
                    context: context,
                    actorRole: AdminRole.admissionAdmin,
                    actorInstitutionId: null,
                    actorName: session?.displayName ?? 'Admission Admin',
                  ),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'No admission records match your selected filters.',
                        style: AppTypography.medium(size: 14, color: secondaryText),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(recordsFilterProvider.notifier).resetAll();
                        },
                        child: const Text('Reset All Filters'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final rec = filtered[idx];
                    if (!rec.isVisibleTo(AdminRole.admissionAdmin)) {
                      return HiddenAdmissionNoticeCard(
                        record: rec,
                        showInstitution: true,
                      );
                    }
                    final canContact = rec.status == AdmissionStatus.processing;
                    final canEdit = rec.canBeEditedBy(session?.role);

                    return SoftCard(
                      padding: const EdgeInsets.all(16),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AdmissionDetailScreen(admissionId: rec.admissionId),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.royalBlue.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    rec.admissionId,
                                    style: AppTypography.semiBold(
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
                                    StatusBadge(status: rec.status),
                                    if (rec.status == AdmissionStatus.processing)
                                      DailyCommentStatusBadge(
                                        record: rec,
                                        viewerRole: AdminRole.admissionAdmin,
                                      ),
                                    if (rec.status == AdmissionStatus.processing)
                                      _CardActionPill(
                                        icon: Icons.comment_outlined,
                                        label: 'Daily Comment',
                                        textColor: AppColors.admissionYellowDark,
                                        isDark: isDark,
                                        onTap: () => showDailyProcessingCommentSheet(
                                          context: context,
                                          record: rec,
                                          actorRole: AdminRole.admissionAdmin,
                                          actorInstitutionId: null,
                                          actorName:
                                              session?.displayName ?? 'Admission Admin',
                                        ),
                                      ),
                                    if (canEdit)
                                      _CardActionPill(
                                        icon: Icons.edit_outlined,
                                        label: 'Edit',
                                        textColor: AppColors.royalBlue,
                                        isDark: isDark,
                                        onTap: () => Navigator.of(context).push(
                                          MaterialPageRoute<void>(
                                            builder: (_) => EditAdmissionScreen(record: rec),
                                          ),
                                        ),
                                      )
                                    else
                                      Tooltip(
                                        message: 'Completed admissions can only be edited by Super Admin',
                                        child: _CardActionPill(
                                          icon: Icons.lock_outline_rounded,
                                          label: 'Locked',
                                          textColor: secondaryText,
                                          isDark: isDark,
                                          onTap: null,
                                        ),
                                      ),
                                    _CardActionPill(
                                      icon: Icons.download_rounded,
                                      label: 'Download',
                                      textColor: primaryText,
                                      isDark: isDark,
                                      onTap: () => showDownloadSheet(
                                        context,
                                        records: [rec],
                                        downloadedBy: session?.displayName ?? 'Admission Admin',
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            rec.studentName,
                            style: AppTypography.bold(size: 16, color: primaryText),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${rec.place}, ${rec.state} • ${rec.courseName}',
                            style: AppTypography.medium(size: 12.5, color: secondaryText),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${rec.institutionName} • Handled by ${rec.handledByName} • ${DateFormat('dd MMM yyyy').format(rec.createdAt)}',
                            style: AppTypography.regular(size: 11.5, color: secondaryText),
                          ),
                          const SizedBox(height: 12),
                          // Part 4 Calling Rules: Active on Processing, Disabled on Completed / Denied
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: canContact
                                      ? () => _callOrMessage(
                                            context,
                                            Uri(scheme: 'tel', path: rec.phoneNumber),
                                            'Calling ${rec.studentName}',
                                          )
                                      : null,
                                  icon: const Icon(Icons.call_rounded, size: 15),
                                  label: const Text('Call'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.royalBlue,
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: canContact
                                      ? () => _callOrMessage(
                                            context,
                                            Uri(scheme: 'sms', path: rec.phoneNumber),
                                            'Messaging ${rec.studentName}',
                                          )
                                      : null,
                                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 15),
                                  label: const Text('Message'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filledTonal(
                                onPressed: canContact
                                    ? () => _callOrMessage(
                                          context,
                                          Uri(scheme: 'tel', path: rec.institutionPhone),
                                          'Calling ${rec.institutionName}',
                                        )
                                    : null,
                                icon: const Icon(Icons.apartment_rounded, size: 18),
                                tooltip: 'Call Institution',
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CardActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color textColor;
  final bool isDark;
  final VoidCallback? onTap;

  const _CardActionPill({
    required this.icon,
    required this.label,
    required this.textColor,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkInputFill : AppColors.lightBackground,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.semiBold(size: 11, color: textColor),
            ),
          ],
        ),
      ),
    );
  }
}
