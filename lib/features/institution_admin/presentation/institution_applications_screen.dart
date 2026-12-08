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
import '../../admission_admin/presentation/admission_detail_screen.dart';
import '../../admission_admin/presentation/widgets/download_sheet.dart';
import 'widgets/status_decision_sheet.dart';

class InstitutionApplicationsScreen extends ConsumerStatefulWidget {
  const InstitutionApplicationsScreen({super.key});

  @override
  ConsumerState<InstitutionApplicationsScreen> createState() =>
      _InstitutionApplicationsScreenState();
}

class _InstitutionApplicationsScreenState
    extends ConsumerState<InstitutionApplicationsScreen> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl =
        TextEditingController(text: ref.read(institutionRecordsFilterProvider).search);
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

  Future<void> _openFilterSheet(RecordsFilterState filterState) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var tempStatus = filterState.statusFilter;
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
                      Text('Filter Applications', style: AppTypography.bold(size: 18)),
                      TextButton(
                        onPressed: () {
                          ref.read(institutionRecordsFilterProvider.notifier).resetAll();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Reset All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Date Range', style: AppTypography.semiBold(size: 13.5)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: DateFilterPreset.values.map((preset) {
                      final active = tempDate == preset;
                      return ChoiceChip(
                        label: Text(preset.label),
                        selected: active,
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
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: tempFrom,
                                firstDate: DateTime(2024),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (picked != null) setSheetState(() => tempFrom = picked);
                            },
                            icon: const Icon(Icons.date_range_rounded, size: 16),
                            label: Text('From: ${DateFormat('dd MMM yy').format(tempFrom)}'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: tempTo,
                                firstDate: DateTime(2024),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (picked != null) setSheetState(() => tempTo = picked);
                            },
                            icon: const Icon(Icons.date_range_rounded, size: 16),
                            label: Text('To: ${DateFormat('dd MMM yy').format(tempTo)}'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text('Application Status', style: AppTypography.semiBold(size: 13.5)),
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
                          label: Text(
                            s == AdmissionStatus.processing
                                ? 'Pending Review'
                                : '${s.name[0].toUpperCase()}${s.name.substring(1)}',
                          ),
                          selected: tempStatus == s,
                          onSelected: (_) => setSheetState(() => tempStatus = s),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        ref.read(institutionRecordsFilterProvider.notifier).applyFilters(
                              status: tempStatus,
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
    final filterState = ref.watch(institutionRecordsFilterProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final fallbackInst =
        state.institutions.isNotEmpty ? state.institutions.first : null;
    final instId = session?.institution?.id ?? fallbackInst?.id ?? '';
    final instName =
        session?.institution?.name ?? fallbackInst?.name ?? 'Institution';
    final instRecords = state.records
        .where((r) => r.institutionId == instId)
        .toList();

    if (_searchCtrl.text != filterState.search) {
      _searchCtrl.value = TextEditingValue(
        text: filterState.search,
        selection: TextSelection.collapsed(offset: filterState.search.length),
      );
    }

    final instCourses = state.coursesForInstitution(instId);
    final filtered = filterAndSortAdmissions(
      instRecords,
      filterState,
      viewerRole: AdminRole.institutionAdmin,
    );
    final exportable = filtered
        .where((r) => r.isVisibleTo(AdminRole.institutionAdmin))
        .toList();
    final courseGroups = _groupRecordsByCourse(instCourses, filtered);
    final dailyDueCount = state
        .dailyProcessingCommentsDueFor(
          role: AdminRole.institutionAdmin,
          institutionId: instId,
        )
        .length;
    final hasActiveFilter = filterState.statusFilter != null ||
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
                onChanged: (v) =>
                    ref.read(institutionRecordsFilterProvider.notifier).setSearch(v),
                decoration: InputDecoration(
                  hintText: 'Search $instName enquiries...',
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _openFilterSheet(filterState),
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
                      onPressed: () =>
                          ref.read(institutionRecordsFilterProvider.notifier).resetAll(),
                      child: const Text('Clear'),
                    ),
                  ],
                  const SizedBox(width: 8),
                  PopupMenuButton<RecordSort>(
                    initialValue: filterState.sort,
                    onSelected: (v) =>
                        ref.read(institutionRecordsFilterProvider.notifier).setSort(v),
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
                  FilledButton.icon(
                    onPressed: () => showDownloadSheet(
                      context,
                      records: exportable,
                      downloadedBy: session?.displayName ?? instName,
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
                  roleLabel: 'Institution Admin',
                  onReviewTap: () => showDailyProcessingNotificationsSheet(
                    context: context,
                    actorRole: AdminRole.institutionAdmin,
                    actorInstitutionId: instId,
                    actorName: session?.displayName ?? instName,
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
                        'No assigned applications match your filters.',
                        style: AppTypography.medium(size: 14, color: secondaryText),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          ref.read(institutionRecordsFilterProvider.notifier).resetAll();
                        },
                        child: const Text('Reset All Filters'),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: courseGroups.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 18),
                  itemBuilder: (_, groupIdx) {
                    final group = courseGroups[groupIdx];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkInputFill
                                : const Color(0xFFF1F5FD),
                            borderRadius: BorderRadius.circular(12),
                            border: Border(
                              left: BorderSide(
                                color: AppColors.royalBlue,
                                width: 4,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.menu_book_rounded,
                                size: 17,
                                color: AppColors.royalBlue,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  group.courseName,
                                  style: AppTypography.bold(
                                    size: 14.5,
                                    color: primaryText,
                                  ),
                                ),
                              ),
                              if (group.subtitle != null) ...[
                                Text(
                                  group.subtitle!,
                                  style: AppTypography.medium(
                                    size: 11.5,
                                    color: secondaryText,
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.royalBlue
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${group.records.length}',
                                  style: AppTypography.bold(
                                    size: 11.5,
                                    color: AppColors.royalBlue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...List.generate(group.records.length, (itemIdx) {
                          final rec = group.records[itemIdx];
                          if (!rec.isVisibleTo(AdminRole.institutionAdmin)) {
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom: itemIdx == group.records.length - 1
                                    ? 0
                                    : 10,
                              ),
                              child: HiddenAdmissionNoticeCard(
                                record: rec,
                                showInstitution: false,
                              ),
                            );
                          }
                          final canContact =
                              rec.status == AdmissionStatus.processing;
                          final canUpdateStatus =
                              rec.status != AdmissionStatus.completed ||
                                  session?.role == AdminRole.superAdmin;

                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: itemIdx == group.records.length - 1
                                  ? 0
                                  : 10,
                            ),
                            child: SoftCard(
                              padding: const EdgeInsets.all(16),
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
                                  SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.deepNavy
                                                    .withValues(alpha: 0.08),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '${itemIdx + 1}.',
                                                style: AppTypography.bold(
                                                  size: 11.5,
                                                  color: primaryText,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.royalBlue
                                                    .withValues(alpha: 0.1),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                rec.admissionId,
                                                style: AppTypography.semiBold(
                                                  size: 11.5,
                                                  color: AppColors.royalBlue,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            StatusBadge(status: rec.status),
                                            if (rec.status ==
                                                AdmissionStatus.processing)
                                              DailyCommentStatusBadge(
                                                record: rec,
                                                viewerRole:
                                                    AdminRole.institutionAdmin,
                                              ),
                                            if (rec.status ==
                                                AdmissionStatus.processing)
                                              _InstPillButton(
                                                icon: Icons.comment_outlined,
                                                label: 'Daily Comment',
                                                textColor:
                                                    AppColors.admissionYellowDark,
                                                isDark: isDark,
                                                onTap: () =>
                                                    showDailyProcessingCommentSheet(
                                                  context: context,
                                                  record: rec,
                                                  actorRole: AdminRole
                                                      .institutionAdmin,
                                                  actorInstitutionId: instId,
                                                  actorName:
                                                      session?.displayName ??
                                                          instName,
                                                ),
                                              ),
                                            if (canUpdateStatus)
                                              _InstPillButton(
                                                icon: Icons.fact_check_outlined,
                                                label: 'Update Status',
                                                textColor: AppColors.royalBlue,
                                                isDark: isDark,
                                                onTap: () =>
                                                    showStatusDecisionSheet(
                                                  context: context,
                                                  ref: ref,
                                                  record: rec,
                                                  actorRole: session?.role,
                                                  actorInstitutionId: instId,
                                                  actorName:
                                                      session?.displayName ??
                                                          instName,
                                                ),
                                              )
                                            else
                                              Tooltip(
                                                message:
                                                    'Completed admissions can only be edited by Super Admin',
                                                child: _InstPillButton(
                                                  icon:
                                                      Icons.lock_outline_rounded,
                                                  label: 'Locked',
                                                  textColor: secondaryText,
                                                  isDark: isDark,
                                                  onTap: null,
                                                ),
                                              ),
                                            _InstPillButton(
                                              icon: Icons.download_rounded,
                                              label: 'Download',
                                              textColor: primaryText,
                                              isDark: isDark,
                                              onTap: () => showDownloadSheet(
                                                context,
                                                records: [rec],
                                                downloadedBy:
                                                    session?.displayName ??
                                                        instName,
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
                                    style: AppTypography.bold(
                                      size: 16,
                                      color: primaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${rec.place}, ${rec.state} • ${rec.courseName}',
                                    style: AppTypography.medium(
                                      size: 12.5,
                                      color: secondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Entered by ${rec.handledByName} • ${DateFormat('dd MMM yyyy').format(rec.createdAt)}',
                                    style: AppTypography.regular(
                                      size: 11.5,
                                      color: secondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: FilledButton.icon(
                                          onPressed: canContact
                                              ? () => _callOrMessage(
                                                    context,
                                                    Uri(
                                                      scheme: 'tel',
                                                      path: rec.phoneNumber,
                                                    ),
                                                    'Calling ${rec.studentName}',
                                                  )
                                              : null,
                                          icon: const Icon(
                                            Icons.call_rounded,
                                            size: 15,
                                          ),
                                          label: const Text('Call Student'),
                                          style: FilledButton.styleFrom(
                                            backgroundColor:
                                                AppColors.royalBlue,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 9,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(11),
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
                                                    Uri(
                                                      scheme: 'sms',
                                                      path: rec.phoneNumber,
                                                    ),
                                                    'Messaging ${rec.studentName}',
                                                  )
                                              : null,
                                          icon: const Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 15,
                                          ),
                                          label: const Text('Message'),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 9,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(11),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _InstPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color textColor;
  final bool isDark;
  final VoidCallback? onTap;

  const _InstPillButton({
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
            Text(label, style: AppTypography.semiBold(size: 11, color: textColor)),
          ],
        ),
      ),
    );
  }
}

class _CourseEnquiryGroup {
  final String courseName;
  final String? subtitle;
  final List<AdmissionRecord> records;

  const _CourseEnquiryGroup({
    required this.courseName,
    this.subtitle,
    required this.records,
  });
}

List<_CourseEnquiryGroup> _groupRecordsByCourse(
  List<CourseItem> courses,
  List<AdmissionRecord> records,
) {
  final byCourseLower = <String, List<AdmissionRecord>>{};
  for (final rec in records) {
    final key = rec.courseName.trim().toLowerCase();
    byCourseLower.putIfAbsent(key, () => []).add(rec);
  }

  final groups = <_CourseEnquiryGroup>[];
  final handledKeys = <String>{};

  for (final course in courses) {
    final key = course.name.trim().toLowerCase();
    final matched = byCourseLower[key];
    if (matched != null && matched.isNotEmpty && handledKeys.add(key)) {
      groups.add(
        _CourseEnquiryGroup(
          courseName: course.name,
          subtitle: '${course.category.label} • ${course.code}',
          records: matched,
        ),
      );
    }
  }

  for (final rec in records) {
    final name = rec.courseName.trim().isEmpty ? 'General Course' : rec.courseName.trim();
    final key = rec.courseName.trim().toLowerCase();
    if (handledKeys.add(key)) {
      groups.add(
        _CourseEnquiryGroup(
          courseName: name,
          records: byCourseLower[key] ?? [rec],
        ),
      );
    }
  }

  return groups;
}
