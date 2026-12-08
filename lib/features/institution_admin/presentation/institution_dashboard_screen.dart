import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/models/admission_models.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/pastel_wave_kpi_card.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../admission_admin/presentation/admission_detail_screen.dart';
import '../../admission_admin/presentation/widgets/admission_activity_sections.dart';
import '../../admission_admin/presentation/widgets/admission_charts.dart';
import 'widgets/status_decision_sheet.dart';

class InstitutionDashboardScreen extends ConsumerWidget {
  final VoidCallback onOpenCourses;
  final VoidCallback onOpenSettings;
  final void Function({AdmissionStatus? status, DateFilterPreset datePreset})
      onOpenApplications;

  const InstitutionDashboardScreen({
    super.key,
    required this.onOpenCourses,
    required this.onOpenSettings,
    required this.onOpenApplications,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final fallbackInst =
        state.institutions.isNotEmpty ? state.institutions.first : null;
    final instId = session?.institution?.id ?? fallbackInst?.id ?? '';
    final matchedInst = state.institutions.cast<InstitutionItem?>().firstWhere(
          (i) => i?.id == instId,
          orElse: () => null,
        );
    final instName =
        matchedInst?.name ?? session?.institution?.name ?? fallbackInst?.name ?? 'Institution';
    final instCode =
        matchedInst?.shortCode ?? session?.institution?.shortCode ?? fallbackInst?.shortCode ?? 'MKC';
    final instColor = matchedInst?.crestColor ??
        session?.institution?.crestColor ??
        fallbackInst?.crestColor ??
        AppColors.royalBlue;

    final allInstRecords = state.records
        .where((r) => r.institutionId == instId)
        .toList();
    final instRecords = state
        .recordsVisibleTo(AdminRole.institutionAdmin)
        .where((r) => r.institutionId == instId)
        .toList();
    final instCourses = state.coursesForInstitution(instId);

    final totalCount = allInstRecords.length;
    final completedCount =
        allInstRecords.where((r) => r.status == AdmissionStatus.completed).length;
    final processingCount =
        allInstRecords.where((r) => r.status == AdmissionStatus.processing).length;
    final deniedCount =
        allInstRecords.where((r) => r.status == AdmissionStatus.denied).length;
    final now = DateTime.now();
    final todayCount = allInstRecords
        .where((r) =>
            r.createdAt.year == now.year &&
            r.createdAt.month == now.month &&
            r.createdAt.day == now.day)
        .length;

    final pendingQueue =
        instRecords.where((r) => r.status == AdmissionStatus.processing).take(3).toList();
    final dailyDueRecords = state.dailyProcessingCommentsDueFor(
      role: AdminRole.institutionAdmin,
      institutionId: instId,
    );
    final recentRecords = instRecords.take(4).toList();

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [AppColors.darkBackground, AppColors.darkBackground]
              : const [Color(0xFFF3F8FF), Color(0xFFF6F9FE), Color(0xFFEEF4FF)],
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Soft sky-blue wavy hero header flush to the top edge (zero empty space above)
            _InstitutionHeroBanner(
              instName: instName,
              instCode: instCode,
              instColor: instColor,
              pendingCount: dailyDueRecords.length,
              profileBytes: session?.profileImageBytes,
              displayName: session?.displayName ?? instName,
              onBellTap: () => showDailyProcessingNotificationsSheet(
                context: context,
                actorRole: AdminRole.institutionAdmin,
                actorInstitutionId: instId,
                actorName: session?.displayName ?? instName,
              ),
              onProfileTap: onOpenSettings,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

            // 6 Soft Pastel Glossy Wave KPI Cards (3x2 on desktop/tablet, 2x3 on mobile)
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final crossAxisCount = width >= 600 ? 3 : 2;
                const spacing = 14.0;
                final tileWidth =
                    ((width - spacing * (crossAxisCount - 1)) / crossAxisCount)
                        .floorToDouble();

                final cards = [
                  PastelWaveKpiCard(
                    width: tileWidth,
                    title: 'Total Assigned',
                    value: '$totalCount',
                    icon: Icons.groups_rounded,
                    accentColor: const Color(0xFF2563EB),
                    gradientColors: isDark
                        ? const [Color(0xFF1A2A4A), Color(0xFF1E3661)]
                        : const [Color(0xFFDDEBFF), Color(0xFFB5D2FF)],
                    onTap: () => onOpenApplications(
                      status: null,
                      datePreset: DateFilterPreset.all,
                    ),
                  ),
                  PastelWaveKpiCard(
                    width: tileWidth,
                    title: 'Completed',
                    value: '$completedCount',
                    icon: Icons.check_rounded,
                    accentColor: AppColors.statusCompleted,
                    gradientColors: isDark
                        ? const [Color(0xFF12362B), Color(0xFF174738)]
                        : const [Color(0xFFD8F7E7), Color(0xFFA9EDC9)],
                    onTap: () => onOpenApplications(
                      status: AdmissionStatus.completed,
                      datePreset: DateFilterPreset.all,
                    ),
                  ),
                  PastelWaveKpiCard(
                    width: tileWidth,
                    title: 'Pending Review',
                    value: '$processingCount',
                    icon: Icons.hourglass_bottom_rounded,
                    accentColor: const Color(0xFFF59E0B),
                    gradientColors: isDark
                        ? const [Color(0xFF3E2914), Color(0xFF4F3418)]
                        : const [Color(0xFFFFEAD2), Color(0xFFFFCE9B)],
                    onTap: () => onOpenApplications(
                      status: AdmissionStatus.processing,
                      datePreset: DateFilterPreset.all,
                    ),
                  ),
                  PastelWaveKpiCard(
                    width: tileWidth,
                    title: 'Denied',
                    value: '$deniedCount',
                    icon: Icons.close_rounded,
                    accentColor: AppColors.statusDenied,
                    gradientColors: isDark
                        ? const [Color(0xFF431C26), Color(0xFF562330)]
                        : const [Color(0xFFFFE0E3), Color(0xFFFFB6BE)],
                    onTap: () => onOpenApplications(
                      status: AdmissionStatus.denied,
                      datePreset: DateFilterPreset.all,
                    ),
                  ),
                  PastelWaveKpiCard(
                    width: tileWidth,
                    title: "Today's Entries",
                    value: '$todayCount',
                    icon: Icons.calendar_today_rounded,
                    accentColor: const Color(0xFF0EA5E9),
                    gradientColors: isDark
                        ? const [Color(0xFF143248), Color(0xFF19425E)]
                        : const [Color(0xFFD8F4FF), Color(0xFFACE3FF)],
                    onTap: () => onOpenApplications(
                      status: null,
                      datePreset: DateFilterPreset.today,
                    ),
                  ),
                  PastelWaveKpiCard(
                    width: tileWidth,
                    title: 'Offered Courses',
                    value: '${instCourses.length}',
                    icon: Icons.menu_book_rounded,
                    accentColor: AppColors.violet,
                    gradientColors: isDark
                        ? const [Color(0xFF2B1F4A), Color(0xFF3A2863)]
                        : const [Color(0xFFEDE2FF), Color(0xFFD5BEFF)],
                    onTap: onOpenCourses,
                  ),
                ];

                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: cards,
                );
              },
            ),
            const SizedBox(height: 18),

            // Charts Row: Smooth Area+Line Intake Trend + Status Mix Donut
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 780) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: MonthlyCapsuleChartCard(
                          records: allInstRecords,
                          useAreaLineChart: true,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 5,
                        child: StatusDonutChartCard(
                          completed: completedCount,
                          processing: processingCount,
                          denied: deniedCount,
                          compact: true,
                        ),
                      ),
                    ],
                  );
                }
                return Column(
                  children: [
                    MonthlyCapsuleChartCard(
                      records: allInstRecords,
                      useAreaLineChart: true,
                      compact: true,
                    ),
                    const SizedBox(height: 14),
                    StatusDonutChartCard(
                      completed: completedCount,
                      processing: processingCount,
                      denied: deniedCount,
                      compact: true,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),

            // Daily Processing Comment Due Banner
            if (dailyDueRecords.isNotEmpty) ...[
              DailyDueReminderBanner(
                dueCount: dailyDueRecords.length,
                roleLabel: 'Institution Admin',
                onReviewTap: () => showDailyProcessingNotificationsSheet(
                  context: context,
                  actorRole: AdminRole.institutionAdmin,
                  actorInstitutionId: instId,
                  actorName: session?.displayName ?? instName,
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Processing Admissions Card (full width, matching Admission Admin layout)
            ProcessingAdmissionsCard(
              records: pendingQueue,
              viewerRole: AdminRole.institutionAdmin,
              emptyText: 'All assigned enquiries for $instCode have been reviewed.',
              onViewAll: () => onOpenApplications(
                status: AdmissionStatus.processing,
                datePreset: DateFilterPreset.all,
              ),
              onCallTap: (rec) => launchRecordPhoneCall(context, rec),
              onDailyCommentTap: (rec) => showDailyProcessingCommentSheet(
                context: context,
                record: rec,
                actorRole: AdminRole.institutionAdmin,
                actorInstitutionId: instId,
                actorName: session?.displayName ?? instName,
              ),
              onRecordTap: (rec) => showStatusDecisionSheet(
                context: context,
                ref: ref,
                record: rec,
                actorRole: session?.role,
                actorInstitutionId: instId,
                actorName: session?.displayName ?? instName,
              ),
            ),
            const SizedBox(height: 20),

            // Recent Admissions (full width list of individual tiles)
            RecentAdmissionsSection(
              records: recentRecords,
              emptyText: 'No admission enquiries assigned to $instName yet.',
              onViewAll: () => onOpenApplications(
                status: null,
                datePreset: DateFilterPreset.all,
              ),
              onCallTap: (rec) => launchRecordPhoneCall(context, rec),
              onCommentTap: (rec) {
                if (rec.status == AdmissionStatus.processing) {
                  showDailyProcessingCommentSheet(
                    context: context,
                    record: rec,
                    actorRole: AdminRole.institutionAdmin,
                    actorInstitutionId: instId,
                    actorName: session?.displayName ?? instName,
                  );
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AdmissionDetailScreen(admissionId: rec.admissionId),
                    ),
                  );
                }
              },
            ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstitutionHeroBanner extends StatelessWidget {
  final String instName;
  final String instCode;
  final Color instColor;
  final int pendingCount;
  final dynamic profileBytes;
  final String displayName;
  final VoidCallback onBellTap;
  final VoidCallback onProfileTap;

  const _InstitutionHeroBanner({
    required this.instName,
    required this.instCode,
    required this.instColor,
    required this.pendingCount,
    required this.profileBytes,
    required this.displayName,
    required this.onBellTap,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final width = MediaQuery.sizeOf(context).width;
    final showArt = width >= 720;

    const headerRadius = BorderRadius.only(
      bottomLeft: Radius.circular(24),
      bottomRight: Radius.circular(24),
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: headerRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF13203A), AppColors.darkSurface]
              : const [Color(0xFFE9F2FF), Color(0xFFF5F9FF), Color(0xFFE3EEFF)],
        ),
      ),
      child: ClipRRect(
        borderRadius: headerRadius,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _HeroWavePainter(isDark: isDark)),
              ),
            ),
            if (showArt)
              Positioned(
                right: 120,
                bottom: 0,
                child: IgnorePointer(
                  child: SizedBox(
                    width: 224,
                    height: 92,
                    child: CustomPaint(painter: _HeroCapArtPainter()),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 20, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: width < 560 ? 44 : 52,
                    height: width < 560 ? 44 : 52,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: instColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: instColor.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        instCode,
                        style: AppTypography.extraBold(
                          size: width < 560 ? 12.5 : 14,
                          color: instColor,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Hello, $instName',
                          style: AppTypography.bold(
                            size: width < 560 ? 19 : 23,
                            color: primaryText,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Review assigned enquiries & manage courses for $instCode.',
                          style: AppTypography.regular(
                            size: 13,
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          InkWell(
                            onTap: onBellTap,
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkSurface
                                    : Colors.white.withValues(alpha: 0.92),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.deepNavy.withValues(alpha: 0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.notifications_none_rounded,
                                size: 20,
                                color: primaryText,
                              ),
                            ),
                          ),
                          if (pendingCount > 0)
                            Positioned(
                              right: -1,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5.5,
                                  vertical: 2,
                                ),
                                decoration: const BoxDecoration(
                                  color: AppColors.statusDenied,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '$pendingCount',
                                  style: AppTypography.bold(
                                    size: 10,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Tooltip(
                        message: 'Profile & Settings',
                        child: InkWell(
                          onTap: onProfileTap,
                          customBorder: const CircleBorder(),
                          child: ProfileAvatar(
                            radius: 21,
                            displayName: displayName,
                            imageBytes: profileBytes,
                            backgroundColor: isDark
                                ? AppColors.darkSurface
                                : Colors.white.withValues(alpha: 0.94),
                            foregroundColor: AppColors.royalBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroWavePainter extends CustomPainter {
  final bool isDark;

  _HeroWavePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = (isDark ? AppColors.royalBlue : const Color(0xFF9EC5FF))
          .withValues(alpha: 0.22);
    final path1 = Path()
      ..moveTo(size.width * 0.46, 0)
      ..quadraticBezierTo(size.width * 0.68, size.height * 0.65, size.width, size.height * 0.38)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path1, p1);
  }

  @override
  bool shouldRepaint(covariant _HeroWavePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _HeroCapArtPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.52;
    final baseY = size.height - 6;

    final leafPaint = Paint()..color = const Color(0xFF8CC5FF).withValues(alpha: 0.72);
    canvas.save();
    canvas.translate(cx - 56, baseY - 26);
    canvas.rotate(-0.45);
    canvas.drawOval(const Rect.fromLTWH(-12, -24, 22, 42), leafPaint);
    canvas.restore();
    canvas.save();
    canvas.translate(cx + 58, baseY - 26);
    canvas.rotate(0.45);
    canvas.drawOval(const Rect.fromLTWH(-10, -24, 22, 42), leafPaint);
    canvas.restore();

    // Stacked books
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 42, baseY - 14, 84, 10),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF2563EB),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 38, baseY - 24, 76, 10),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFF59E0B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 34, baseY - 34, 68, 10),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFDBEAFE),
    );

    // Graduation cap above stacked books
    final capPath = Path()
      ..moveTo(cx, baseY - 76)
      ..lineTo(cx + 42, baseY - 58)
      ..lineTo(cx, baseY - 40)
      ..lineTo(cx - 42, baseY - 58)
      ..close();
    canvas.drawPath(capPath, Paint()..color = const Color(0xFF1E3A5F));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 20, baseY - 48, 40, 14),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF294A75),
    );
    // Tassel
    canvas.drawLine(
      Offset(cx + 28, baseY - 54),
      Offset(cx + 30, baseY - 36),
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..strokeWidth = 2.2,
    );
    canvas.drawCircle(
      Offset(cx + 30, baseY - 34),
      3,
      Paint()..color = const Color(0xFFF59E0B),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
