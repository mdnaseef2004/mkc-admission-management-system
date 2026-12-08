import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_kpi_grid.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/status_badge.dart';
import 'follow_ups_screen.dart';
import 'widgets/admission_activity_sections.dart';
import 'widgets/admission_charts.dart';
import 'widgets/dashboard_hero_header.dart';

class AdmissionDashboardScreen extends ConsumerWidget {
  final VoidCallback onQuickAdd;
  final void Function({AdmissionStatus? status, DateFilterPreset datePreset}) onOpenRecords;

  const AdmissionDashboardScreen({
    super.key,
    required this.onQuickAdd,
    required this.onOpenRecords,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);

    final allRecords = state.records;
    final visibleRecords = state.recordsVisibleTo(AdminRole.admissionAdmin);
    final visibleIds = visibleRecords.map((r) => r.admissionId).toSet();
    final now = DateTime.now();
    bool isSameDay(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;

    final totalCount = allRecords.length;
    final completedCount =
        allRecords.where((r) => r.status == AdmissionStatus.completed).length;
    final processingCount =
        allRecords.where((r) => r.status == AdmissionStatus.processing).length;
    final deniedCount =
        allRecords.where((r) => r.status == AdmissionStatus.denied).length;
    final todayCount = allRecords.where((r) => isSameDay(r.createdAt, now)).length;

    final followUpsDueList = state.followUps
        .where((f) =>
            !f.isCompleted &&
            visibleIds.contains(f.admissionId) &&
            !f.dueDate.isAfter(DateTime(now.year, now.month, now.day, 23, 59)))
        .toList();
    final dueTodayCount = followUpsDueList.length;
    final dailyProcessingDue = state.dailyProcessingCommentsDueFor(
      role: AdminRole.admissionAdmin,
    );

    final processingAdmissions = visibleRecords
        .where((r) => r.status == AdmissionStatus.processing)
        .take(4)
        .toList();
    final recentAdmissions = visibleRecords.take(4).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Seamless Reference Hero Banner
          DashboardHeroHeader(
            displayName: session?.displayName ?? 'Amina Farooq',
            profileImageBytes: session?.profileImageBytes,
            dueCount: dueTodayCount + dailyProcessingDue.length,
            onQuickAdd: onQuickAdd,
            onAlertTap: () => showDailyProcessingNotificationsSheet(
              context: context,
              actorRole: AdminRole.admissionAdmin,
              actorInstitutionId: null,
              actorName: session?.displayName ?? 'Amina Farooq',
              followUpsDue: followUpsDueList,
              onOpenFollowUps: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const FollowUpsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // 6 Vibrant Gradient KPI Cards (3x2 full-width rectangular boxes on Windows/tablet, 2x3 on mobile)
          ResponsiveKpiGrid(
            items: [
              GradientKpiItem(
                title: 'Total Entered',
                value: '$totalCount',
                icon: Icons.groups_rounded,
                iconColor: AppColors.royalBlue,
                colors: const [Color(0xFF0E74FF), Color(0xFF2563EB)],
                onTap: () => onOpenRecords(status: null, datePreset: DateFilterPreset.all),
              ),
              GradientKpiItem(
                title: 'Completed',
                value: '$completedCount',
                icon: Icons.check_rounded,
                iconColor: AppColors.statusCompleted,
                colors: const [Color(0xFF22C55E), Color(0xFF10B981)],
                onTap: () => onOpenRecords(
                  status: AdmissionStatus.completed,
                  datePreset: DateFilterPreset.all,
                ),
              ),
              GradientKpiItem(
                title: 'Processing',
                value: '$processingCount',
                icon: Icons.hourglass_bottom_rounded,
                iconColor: const Color(0xFFEA580C),
                colors: const [Color(0xFFFBBF24), Color(0xFFF97316)],
                onTap: () => onOpenRecords(
                  status: AdmissionStatus.processing,
                  datePreset: DateFilterPreset.all,
                ),
              ),
              GradientKpiItem(
                title: 'Denied',
                value: '$deniedCount',
                icon: Icons.close_rounded,
                iconColor: AppColors.statusDenied,
                colors: const [Color(0xFFFF5F57), Color(0xFFE11D48)],
                onTap: () => onOpenRecords(
                  status: AdmissionStatus.denied,
                  datePreset: DateFilterPreset.all,
                ),
              ),
              GradientKpiItem(
                title: "Today's Entries",
                value: '$todayCount',
                icon: Icons.calendar_today_rounded,
                iconColor: const Color(0xFF0284C7),
                colors: const [Color(0xFF56CCF2), Color(0xFF2F80ED)],
                onTap: () => onOpenRecords(
                  status: null,
                  datePreset: DateFilterPreset.today,
                ),
              ),
              GradientKpiItem(
                title: 'Follow-up Due',
                value: '$dueTodayCount',
                icon: Icons.notifications_rounded,
                iconColor: AppColors.violet,
                colors: const [Color(0xFFA78BFA), Color(0xFF6D28D9)],
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FollowUpsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Charts Row (Side-by-side on desktop/tablet, stacked on phone)
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 780) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 6, child: MonthlyCapsuleChartCard(records: allRecords)),
                    const SizedBox(width: 14),
                    Expanded(
                      flex: 5,
                      child: StatusDonutChartCard(
                        completed: completedCount,
                        processing: processingCount,
                        denied: deniedCount,
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  MonthlyCapsuleChartCard(records: allRecords),
                  const SizedBox(height: 14),
                  StatusDonutChartCard(
                    completed: completedCount,
                    processing: processingCount,
                    denied: deniedCount,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),

          // Daily Processing Comment Due Banner
          if (dailyProcessingDue.isNotEmpty) ...[
            DailyDueReminderBanner(
              dueCount: dailyProcessingDue.length,
              roleLabel: 'Admission Admin',
              onReviewTap: () => showDailyProcessingNotificationsSheet(
                context: context,
                actorRole: AdminRole.admissionAdmin,
                actorInstitutionId: null,
                actorName: session?.displayName ?? 'Amina Farooq',
                followUpsDue: followUpsDueList,
                onOpenFollowUps: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FollowUpsScreen()),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Processing Admissions Card
          ProcessingAdmissionsCard(
            records: processingAdmissions,
            viewerRole: AdminRole.admissionAdmin,
            onDailyCommentTap: (rec) => showDailyProcessingCommentSheet(
              context: context,
              record: rec,
              actorRole: AdminRole.admissionAdmin,
              actorInstitutionId: null,
              actorName: session?.displayName ?? 'Amina Farooq',
            ),
            onViewAll: () => onOpenRecords(
              status: AdmissionStatus.processing,
              datePreset: DateFilterPreset.all,
            ),
          ),
          const SizedBox(height: 18),

          // Recent Admissions
          RecentAdmissionsSection(
            records: recentAdmissions,
            onViewAll: () => onOpenRecords(
              status: null,
              datePreset: DateFilterPreset.all,
            ),
          ),
        ],
      ),
    );
  }
}
