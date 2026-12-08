import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/soft_card.dart';

class FollowUpsScreen extends ConsumerStatefulWidget {
  const FollowUpsScreen({super.key});

  @override
  ConsumerState<FollowUpsScreen> createState() => _FollowUpsScreenState();
}

class _FollowUpsScreenState extends ConsumerState<FollowUpsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _openScheduleDialog() async {
    final records =
        ref.read(admissionsProvider).recordsVisibleTo(AdminRole.admissionAdmin);
    if (records.isEmpty) return;

    AdmissionRecord selected = records.first;
    DateTime dueDate = DateTime.now();
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Schedule Follow-up'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<AdmissionRecord>(
                initialValue: selected,
                isExpanded: true,
                items: records
                    .map(
                      (r) => DropdownMenuItem(
                        value: r,
                        child: Text(
                          '${r.studentName} (${r.admissionId})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selected = v);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_rounded, color: AppColors.royalBlue),
                title: Text(DateFormat('EEE, dd MMM yyyy').format(dueDate)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: dueDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 7)),
                    lastDate: DateTime.now().add(const Duration(days: 120)),
                  );
                  if (picked != null) {
                    setDialogState(() => dueDate = picked);
                  }
                },
              ),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Follow-up Notes',
                  hintText: 'Call parent regarding documents...',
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
                      admissionId: selected.admissionId,
                      studentName: selected.studentName,
                      dueDate: dueDate,
                      notes: notesCtrl.text,
                    );
                Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final visibleIds = state
        .recordsVisibleTo(AdminRole.admissionAdmin)
        .map((r) => r.admissionId)
        .toSet();
    final dailyProcessingDue = state.dailyProcessingCommentsDueFor(
      role: AdminRole.admissionAdmin,
    );
    final followUps =
        state.followUps.where((f) => visibleIds.contains(f.admissionId)).toList();
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59);

    final todayDue = followUps
        .where((f) => !f.isCompleted && !f.dueDate.isBefore(todayStart) && !f.dueDate.isAfter(todayEnd))
        .toList();
    final overdue = followUps
        .where((f) => !f.isCompleted && f.dueDate.isBefore(todayStart))
        .toList();
    final completed = followUps.where((f) => f.isCompleted).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Follow-up Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: "Today's Due (${todayDue.length})"),
            Tab(text: 'Overdue (${overdue.length})'),
            Tab(text: 'Completed (${completed.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openScheduleDialog,
        backgroundColor: AppColors.royalBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_alert_rounded),
        label: const Text('Schedule'),
      ),
      body: Column(
        children: [
          if (dailyProcessingDue.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: DailyDueReminderBanner(
                dueCount: dailyProcessingDue.length,
                roleLabel: 'Admission Admin',
                onReviewTap: () => showDailyProcessingNotificationsSheet(
                  context: context,
                  actorRole: AdminRole.admissionAdmin,
                  actorInstitutionId: null,
                  actorName: session?.displayName ?? 'Admission Admin',
                ),
              ),
            ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _FollowUpList(items: todayDue, isOverdue: false),
                _FollowUpList(items: overdue, isOverdue: true),
                _FollowUpList(items: completed, isOverdue: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FollowUpList extends ConsumerWidget {
  final List<FollowUpItem> items;
  final bool isOverdue;

  const _FollowUpList({required this.items, required this.isOverdue});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    if (items.isEmpty) {
      return Center(
        child: Text(
          'No follow-up tasks in this list.',
          style: AppTypography.medium(size: 14, color: secondaryText),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, idx) {
        final item = items[idx];
        return SoftCard(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (item.isCompleted
                          ? AppColors.statusCompleted
                          : isOverdue
                              ? AppColors.statusDenied
                              : AppColors.statusProcessing)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  item.isCompleted
                      ? Icons.check_circle_rounded
                      : isOverdue
                          ? Icons.warning_amber_rounded
                          : Icons.notifications_active_rounded,
                  color: item.isCompleted
                      ? AppColors.statusCompleted
                      : isOverdue
                          ? AppColors.statusDenied
                          : AppColors.statusProcessing,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.studentName,
                      style: AppTypography.bold(size: 15, color: primaryText),
                    ),
                    Text(
                      '${item.admissionId} • Due ${DateFormat('dd MMM yyyy').format(item.dueDate)}',
                      style: AppTypography.medium(size: 12, color: secondaryText),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.notes,
                      style: AppTypography.regular(size: 13, color: primaryText),
                    ),
                  ],
                ),
              ),
              if (!item.isCompleted)
                IconButton(
                  onPressed: () {
                    ref.read(admissionsProvider.notifier).markFollowUpCompleted(item.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Marked follow-up for ${item.studentName} completed'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline_rounded, color: AppColors.statusCompleted),
                  tooltip: 'Mark Completed',
                ),
            ],
          ),
        );
      },
    );
  }
}
