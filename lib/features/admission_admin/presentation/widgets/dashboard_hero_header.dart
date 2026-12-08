import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/models/admin_role.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/profile_avatar.dart';
import '../../../../core/widgets/role_badge.dart';
import '../follow_ups_screen.dart';

/// Seamless top hero banner with soft sky-blue waves, vector education illustration,
/// notification bell badge, and primary CTA.
class DashboardHeroHeader extends ConsumerWidget {
  final AdminRole role;
  final String displayName;
  final String subtitle;
  final Uint8List? profileImageBytes;
  final int dueCount;
  final String actionLabel;
  final IconData actionIcon;
  final String alertTooltip;
  final VoidCallback onQuickAdd;
  final VoidCallback? onAlertTap;

  const DashboardHeroHeader({
    super.key,
    this.role = AdminRole.admissionAdmin,
    required this.displayName,
    this.subtitle = 'Here is your live MKC admission pipeline.',
    this.profileImageBytes,
    required this.dueCount,
    this.actionLabel = 'Quick Add',
    this.actionIcon = Icons.add_rounded,
    this.alertTooltip = 'Follow-ups & Alerts',
    required this.onQuickAdd,
    this.onAlertTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final width = MediaQuery.sizeOf(context).width;
    final showIllustration = width >= 720;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF131D34), AppColors.darkBackground]
              : [const Color(0xFFEAF3FF), const Color(0xFFF3F8FF), AppColors.lightBackground],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            // Soft diagonal wave accents
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _HeaderWavePainter(isDark: isDark),
                ),
              ),
            ),
            // Vector illustration positioned cleanly between title and right controls
            if (showIllustration)
              Positioned(
                right: 175,
                bottom: 4,
                child: IgnorePointer(
                  child: SizedBox(
                    width: 240,
                    height: 122,
                    child: CustomPaint(
                      painter: _EducationIllustrationPainter(),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
              child: width < 560
                  ? Column(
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
                              RoleBadge(role: role),
                              FilledButton.icon(
                                onPressed: onQuickAdd,
                                icon: Icon(actionIcon, size: 17),
                                label: Text(actionLabel),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.royalBlue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (profileImageBytes != null) ...[
                              ProfileAvatar(
                                radius: 20,
                                displayName: displayName,
                                imageBytes: profileImageBytes,
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hello, $displayName',
                                    style: AppTypography.bold(size: 21, color: primaryText),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    subtitle,
                                    style: AppTypography.regular(size: 12.5, color: secondaryText),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset(
                                    'assets/images/admission_emblem_sm.png',
                                    height: 28,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                  const SizedBox(width: 10),
                                  RoleBadge(role: role),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (profileImageBytes != null) ...[
                                    ProfileAvatar(
                                      radius: 22,
                                      displayName: displayName,
                                      imageBytes: profileImageBytes,
                                    ),
                                    const SizedBox(width: 12),
                                  ],
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Hello, $displayName',
                                          style: AppTypography.bold(size: 24, color: primaryText),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          subtitle,
                                          style: AppTypography.regular(
                                            size: 13,
                                            color: secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Top-right Utility Circles + Quick Action Pill
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _CircleUtilityButton(
                                  badgeCount: dueCount,
                                  icon: Icons.notifications_none_rounded,
                                  tooltip: alertTooltip,
                                  onTap: onAlertTap ??
                                      () => Navigator.of(context).push(
                                            MaterialPageRoute<void>(
                                              builder: (_) => const FollowUpsScreen(),
                                            ),
                                          ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: onQuickAdd,
                              icon: Icon(actionIcon, size: 18),
                              label: Text(actionLabel),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.royalBlue,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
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

class _CircleUtilityButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;

  const _CircleUtilityButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: isDark ? AppColors.darkSurface : Colors.white,
            shape: const CircleBorder(),
            elevation: 1,
            shadowColor: AppColors.deepNavy.withValues(alpha: 0.1),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(
                  icon,
                  size: 20,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.deepNavy,
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: const BoxDecoration(
                  color: AppColors.statusDenied,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$badgeCount',
                  style: AppTypography.bold(size: 9.5, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeaderWavePainter extends CustomPainter {
  final bool isDark;

  _HeaderWavePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final wave1 = Paint()
      ..color = AppColors.skyBlue.withValues(alpha: isDark ? 0.08 : 0.16);
    final p1 = Path()
      ..moveTo(size.width * 0.45, 0)
      ..quadraticBezierTo(size.width * 0.62, size.height * 0.55, size.width * 0.88, size.height)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(p1, wave1);

    final wave2 = Paint()
      ..color = AppColors.royalBlue.withValues(alpha: isDark ? 0.06 : 0.07);
    final p2 = Path()
      ..moveTo(size.width * 0.60, 0)
      ..quadraticBezierTo(size.width * 0.72, size.height * 0.48, size.width, size.height * 0.72)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(p2, wave2);
  }

  @override
  bool shouldRepaint(covariant _HeaderWavePainter old) => old.isDark != isDark;
}

/// Vector education illustration: open book + graduation cap + pencil cup + leaves.
class _EducationIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft mint-blue botanical leaves behind book
    final leafPaint = Paint()..color = const Color(0xFF9BD2E8).withValues(alpha: 0.75);
    canvas.save();
    canvas.translate(w * 0.20, h * 0.62);
    canvas.rotate(-0.45);
    canvas.drawOval(const Rect.fromLTWH(-10, -28, 20, 40), leafPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(w * 0.14, h * 0.72);
    canvas.rotate(-0.85);
    canvas.drawOval(const Rect.fromLTWH(-8, -22, 16, 32), leafPaint);
    canvas.restore();

    // Open book cover (Deep Navy)
    final coverPaint = Paint()..color = AppColors.deepNavy;
    final leftCover = Path()
      ..moveTo(w * 0.14, h * 0.84)
      ..lineTo(w * 0.46, h * 0.90)
      ..lineTo(w * 0.78, h * 0.84)
      ..lineTo(w * 0.78, h * 0.89)
      ..lineTo(w * 0.46, h * 0.95)
      ..lineTo(w * 0.14, h * 0.89)
      ..close();
    canvas.drawPath(leftCover, coverPaint);

    // Open book white pages
    final pagePaint = Paint()..color = Colors.white;
    final leftPage = Path()
      ..moveTo(w * 0.16, h * 0.82)
      ..quadraticBezierTo(w * 0.31, h * 0.68, w * 0.46, h * 0.80)
      ..lineTo(w * 0.46, h * 0.89)
      ..quadraticBezierTo(w * 0.31, h * 0.81, w * 0.16, h * 0.85)
      ..close();
    canvas.drawPath(leftPage, pagePaint);

    final rightPage = Path()
      ..moveTo(w * 0.46, h * 0.80)
      ..quadraticBezierTo(w * 0.61, h * 0.68, w * 0.76, h * 0.82)
      ..lineTo(w * 0.76, h * 0.85)
      ..quadraticBezierTo(w * 0.61, h * 0.81, w * 0.46, h * 0.89)
      ..close();
    canvas.drawPath(rightPage, pagePaint);

    // Subtle page lines
    final linePaint = Paint()
      ..color = const Color(0xFFCBD5E1)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(w * 0.22, h * 0.78), Offset(w * 0.41, h * 0.81), linePaint);
    canvas.drawLine(Offset(w * 0.51, h * 0.81), Offset(w * 0.70, h * 0.78), linePaint);

    // Graduation Cap resting on book
    final capDark = Paint()..color = const Color(0xFF1D2C4D);
    final capBase = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.38, h * 0.43, w * 0.16, h * 0.16),
      const Radius.circular(6),
    );
    canvas.drawRRect(capBase, capDark);

    final capTop = Path()
      ..moveTo(w * 0.46, h * 0.20)
      ..lineTo(w * 0.63, h * 0.35)
      ..lineTo(w * 0.46, h * 0.49)
      ..lineTo(w * 0.29, h * 0.35)
      ..close();
    canvas.drawPath(capTop, Paint()..color = const Color(0xFF283D6B));

    // Gold tassel
    final tasselPaint = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.58, h * 0.37), Offset(w * 0.58, h * 0.63), tasselPaint);
    canvas.drawCircle(Offset(w * 0.58, h * 0.65), 3.2, tasselPaint);

    // Pencil cup on small book
    final smallBook = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.78, h * 0.84, w * 0.18, h * 0.08),
      const Radius.circular(3),
    );
    canvas.drawRRect(smallBook, Paint()..color = const Color(0xFF93C5FD));

    // Pencils inside mug
    final pencil1 = Paint()
      ..color = const Color(0xFFF59E0B)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final pencil2 = Paint()
      ..color = const Color(0xFFE5484D)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final pencil3 = Paint()
      ..color = const Color(0xFF315EFB)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.83, h * 0.55), Offset(w * 0.85, h * 0.24), pencil1);
    canvas.drawLine(Offset(w * 0.87, h * 0.55), Offset(w * 0.87, h * 0.20), pencil2);
    canvas.drawLine(Offset(w * 0.91, h * 0.55), Offset(w * 0.90, h * 0.26), pencil3);

    // Blue Mug
    final mug = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.80, h * 0.52, w * 0.14, h * 0.32),
      const Radius.circular(6),
    );
    canvas.drawRRect(mug, Paint()..color = AppColors.royalBlue);
    canvas.drawArc(
      Rect.fromLTWH(w * 0.91, h * 0.58, w * 0.06, h * 0.16),
      -math.pi / 2,
      math.pi,
      false,
      Paint()
        ..color = AppColors.royalBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
