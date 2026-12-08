import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/state/auth_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/pastel_wave_kpi_card.dart';
import '../../../../core/widgets/processing_comment_sheet.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../admission_admin/presentation/widgets/admission_activity_sections.dart';
import '../../admission_admin/presentation/widgets/admission_charts.dart';
import '../../institution_admin/presentation/widgets/status_decision_sheet.dart';
import 'super_admin_records_screen.dart';

class SuperDashboardScreen extends ConsumerWidget {
  final VoidCallback onOpenInstitutions;
  final VoidCallback onOpenSettings;
  final void Function({
    AdmissionStatus? status,
    String? institutionId,
    DateFilterPreset datePreset,
  }) onOpenAdmissions;

  const SuperDashboardScreen({
    super.key,
    required this.onOpenInstitutions,
    required this.onOpenSettings,
    required this.onOpenAdmissions,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(admissionsProvider);
    final session = ref.watch(authSessionProvider);
    final resetRequests = ref.watch(passwordResetRequestsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    final records = state.records;
    final institutions = state.institutions;

    final totalCount = records.length;
    final completedCount =
        records.where((r) => r.status == AdmissionStatus.completed).length;
    final processingCount =
        records.where((r) => r.status == AdmissionStatus.processing).length;
    final deniedCount =
        records.where((r) => r.status == AdmissionStatus.denied).length;

    final processingQueue = records
        .where((r) => r.status == AdmissionStatus.processing)
        .take(3)
        .toList();
    final recentRecords = records.take(4).toList();
    final alertCount = resetRequests.length + processingCount;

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
            _SuperHeroBanner(
              displayName: session?.displayName ?? 'Dr. Tariq Al-Mansoor',
              institutionCount: institutions.length,
              totalCount: totalCount,
              alertCount: alertCount,
              profileBytes: session?.profileImageBytes,
              onBellTap: onOpenSettings,
              onProfileTap: onOpenSettings,
              onOpenAdminRecords: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SuperAdminRecordsScreen(),
                ),
              ),
              onAddInstitution: onOpenInstitutions,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 6 Organization-Wide Glossy Pastel KPI Cards (3x2 desktop/tablet, 2x3 mobile)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final crossAxisCount = width >= 600 ? 3 : 2;
                      const spacing = 14.0;
                      final tileWidth =
                          ((width - spacing * (crossAxisCount - 1)) /
                                  crossAxisCount)
                              .floorToDouble();

                      final cards = [
                        PastelWaveKpiCard(
                          width: tileWidth,
                          title: 'Total Admissions',
                          value: '$totalCount',
                          icon: Icons.groups_rounded,
                          accentColor: const Color(0xFF2563EB),
                          gradientColors: isDark
                              ? const [Color(0xFF1A2A4A), Color(0xFF1E3661)]
                              : const [Color(0xFFDDEBFF), Color(0xFFB5D2FF)],
                          onTap: () => onOpenAdmissions(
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
                          onTap: () => onOpenAdmissions(
                            status: AdmissionStatus.completed,
                            datePreset: DateFilterPreset.all,
                          ),
                        ),
                        PastelWaveKpiCard(
                          width: tileWidth,
                          title: 'Processing',
                          value: '$processingCount',
                          icon: Icons.hourglass_bottom_rounded,
                          accentColor: const Color(0xFFF59E0B),
                          gradientColors: isDark
                              ? const [Color(0xFF3E2914), Color(0xFF4F3418)]
                              : const [Color(0xFFFFEAD2), Color(0xFFFFCE9B)],
                          onTap: () => onOpenAdmissions(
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
                          onTap: () => onOpenAdmissions(
                            status: AdmissionStatus.denied,
                            datePreset: DateFilterPreset.all,
                          ),
                        ),
                        PastelWaveKpiCard(
                          width: tileWidth,
                          title: 'Institutions',
                          value: '${institutions.length}',
                          icon: Icons.apartment_rounded,
                          accentColor: AppColors.violet,
                          gradientColors: isDark
                              ? const [Color(0xFF2B1F4A), Color(0xFF3A2863)]
                              : const [Color(0xFFEDE2FF), Color(0xFFD5BEFF)],
                          onTap: onOpenInstitutions,
                        ),
                        PastelWaveKpiCard(
                          width: tileWidth,
                          title: 'Admin Records',
                          value:
                              '${state.admissionAdmins.length + state.superAdmins.length + institutions.length}',
                          icon: Icons.manage_accounts_rounded,
                          accentColor: const Color(0xFF0EA5E9),
                          gradientColors: isDark
                              ? const [Color(0xFF143248), Color(0xFF19425E)]
                              : const [Color(0xFFD8F4FF), Color(0xFFACE3FF)],
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SuperAdminRecordsScreen(),
                            ),
                          ),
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

                  // Charts Row: System-wide Intake Trend + Status Mix Donut
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 780) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 6,
                              child: MonthlyCapsuleChartCard(
                                records: records,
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
                            records: records,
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

                  // Institution-Wise Summary Comparison Card
                  SoftCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.violet.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.apartment_rounded,
                                color: AppColors.violet,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Institution Performance',
                                    style: AppTypography.semiBold(
                                      size: 15.5,
                                      color: primaryText,
                                    ),
                                  ),
                                  Text(
                                    'Click an institution to filter its admissions',
                                    style: AppTypography.regular(
                                      size: 11.5,
                                      color: secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: onOpenInstitutions,
                              child: Text(
                                'Manage',
                                style: AppTypography.semiBold(
                                  size: 12.5,
                                  color: AppColors.royalBlue,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...institutions.map((inst) {
                          final matched = records
                              .where((r) => r.institutionId == inst.id)
                              .toList();
                          final done = matched
                              .where((r) => r.status == AdmissionStatus.completed)
                              .length;
                          final proc = matched
                              .where((r) => r.status == AdmissionStatus.processing)
                              .length;
                          final ratio = matched.isEmpty
                              ? 0.0
                              : (done / matched.length).clamp(0.0, 1.0);
                          final courseCount =
                              state.coursesForInstitution(inst.id).length;

                          return InkWell(
                            onTap: () => onOpenAdmissions(
                              institutionId: inst.id,
                              datePreset: DateFilterPreset.all,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              margin: const EdgeInsets.only(top: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkInputFill
                                    : const Color(0xFFF8FAFE),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: inst.crestColor.withValues(
                                            alpha: 0.14,
                                          ),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          inst.shortCode,
                                          style: AppTypography.bold(
                                            size: 11,
                                            color: inst.crestColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              crossAxisAlignment:
                                                  WrapCrossAlignment.center,
                                              children: [
                                                Text(
                                                  inst.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: AppTypography.semiBold(
                                                    size: 13,
                                                    color: primaryText,
                                                  ),
                                                ),
                                                AccessStatusBadge(
                                                  enabled: inst.isActive,
                                                  compact: true,
                                                ),
                                              ],
                                            ),
                                            Text(
                                              '$courseCount courses • $proc pending review',
                                              style: AppTypography.regular(
                                                size: 11.5,
                                                color: secondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '$done/${matched.length} done',
                                        style: AppTypography.semiBold(
                                          size: 12,
                                          color: primaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      minHeight: 5,
                                      value: ratio,
                                      backgroundColor: inst.crestColor
                                          .withValues(alpha: 0.12),
                                      valueColor: AlwaysStoppedAnimation(
                                        inst.crestColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Shared Processing Admissions (Super Admin can update/override directly)
                  ProcessingAdmissionsCard(
                    records: processingQueue,
                    viewerRole: AdminRole.superAdmin,
                    emptyText: 'All admissions across MKC have been reviewed.',
                    onViewAll: () => onOpenAdmissions(
                      status: AdmissionStatus.processing,
                      datePreset: DateFilterPreset.all,
                    ),
                    onDailyCommentTap: (rec) => showDailyProcessingCommentSheet(
                      context: context,
                      record: rec,
                      actorRole: AdminRole.superAdmin,
                      actorInstitutionId: null,
                      actorName: session?.displayName ?? 'Super Admin',
                    ),
                    onRecordTap: (rec) => showStatusDecisionSheet(
                      context: context,
                      ref: ref,
                      record: rec,
                      actorRole: session?.role,
                      actorInstitutionId: null,
                      actorName: session?.displayName ?? 'Super Admin',
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Recent Admissions across all institutions
                  RecentAdmissionsSection(
                    records: recentRecords,
                    emptyText: 'No admission enquiries recorded yet.',
                    onViewAll: () => onOpenAdmissions(
                      status: null,
                      datePreset: DateFilterPreset.all,
                    ),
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

class _SuperHeroBanner extends StatelessWidget {
  final String displayName;
  final int institutionCount;
  final int totalCount;
  final int alertCount;
  final dynamic profileBytes;
  final VoidCallback onBellTap;
  final VoidCallback onProfileTap;
  final VoidCallback onOpenAdminRecords;
  final VoidCallback onAddInstitution;

  const _SuperHeroBanner({
    required this.displayName,
    required this.institutionCount,
    required this.totalCount,
    required this.alertCount,
    required this.profileBytes,
    required this.onBellTap,
    required this.onProfileTap,
    required this.onOpenAdminRecords,
    required this.onAddInstitution,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final width = MediaQuery.sizeOf(context).width;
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
              ? [const Color(0xFF1A1636), AppColors.darkSurface]
              : const [Color(0xFFEDF2FF), Color(0xFFF6F9FF), Color(0xFFE6EEFF)],
        ),
      ),
      child: ClipRRect(
        borderRadius: headerRadius,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _SuperHeroWavePainter(isDark: isDark)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 20, 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 4,
                    height: width < 560 ? 46 : 54,
                    margin: const EdgeInsets.only(right: 14),
                    decoration: BoxDecoration(
                      color: AppColors.violet,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Hello, $displayName',
                          style: AppTypography.bold(
                            size: width < 560 ? 19 : 23,
                            color: primaryText,
                            height: 1.15,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Central MKC Oversight • $institutionCount institutions • $totalCount admissions.',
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
                      if (width >= 680) ...[
                        OutlinedButton.icon(
                          onPressed: onOpenAdminRecords,
                          icon: const Icon(
                            Icons.manage_accounts_rounded,
                            size: 16,
                          ),
                          label: const Text('Admin Records'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.violet,
                            backgroundColor: isDark
                                ? AppColors.darkSurface
                                : Colors.white.withValues(alpha: 0.92),
                            side: BorderSide(
                              color: AppColors.violet.withValues(alpha: 0.4),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: onAddInstitution,
                          icon: const Icon(Icons.add_business_rounded, size: 16),
                          label: const Text('Institutions'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.violet,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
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
                                    color: AppColors.deepNavy.withValues(
                                      alpha: 0.08,
                                    ),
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
                          if (alertCount > 0)
                            Positioned(
                              right: -1,
                              top: -2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5.5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.statusDenied,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  '$alertCount',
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
                      ProfileAvatar(
                        radius: 21,
                        displayName: displayName,
                        imageBytes: profileBytes,
                        backgroundColor: AppColors.superPurpleSoft,
                        foregroundColor: AppColors.violet,
                        onTap: onProfileTap,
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

class _SuperHeroWavePainter extends CustomPainter {
  final bool isDark;

  _SuperHeroWavePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final p1 = Paint()
      ..color = (isDark ? AppColors.violet : const Color(0xFFCBD9FF))
          .withValues(alpha: isDark ? 0.14 : 0.42)
      ..style = PaintingStyle.fill;
    final path1 = Path()
      ..moveTo(size.width * 0.42, 0)
      ..quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.56,
        size.width,
        size.height * 0.25,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path1, p1);
  }

  @override
  bool shouldRepaint(covariant _SuperHeroWavePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
