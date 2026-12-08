import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/admin_role.dart';
import '../services/supabase_service.dart';
import '../state/admissions_provider.dart';
import '../state/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'mkc_logo.dart';
import 'profile_avatar.dart';

class MkcNavItem {
  final String label;
  final IconData icon;

  const MkcNavItem({required this.label, required this.icon});
}

/// Shared responsive workspace shell supporting both the floating sky-to-royal-blue
/// wave rail (default) and the deep midnight navy labeled dock rail ([useMidnightRail]).
class MkcWorkspaceShell extends ConsumerStatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelectTab;
  final List<MkcNavItem> navItems;
  final List<Widget> pages;
  final String logoutRoute;
  final String defaultDisplayName;
  final List<Widget> extraAppBarActions;
  final bool useMidnightRail;

  const MkcWorkspaceShell({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
    required this.navItems,
    required this.pages,
    required this.logoutRoute,
    this.defaultDisplayName = 'Admin',
    this.extraAppBarActions = const [],
    this.useMidnightRail = false,
  });

  @override
  ConsumerState<MkcWorkspaceShell> createState() => _MkcWorkspaceShellState();
}

class _MkcWorkspaceShellState extends ConsumerState<MkcWorkspaceShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slideCtrl;
  late Animation<Offset> _slideAnim;
  late Set<int> _visitedTabs;
  DateTime? _lastTabSyncAt;

  void _handleTabSelected(int index) {
    widget.onSelectTab(index);
    if (!MkcSupabaseService.isEnabled) return;
    final now = DateTime.now();
    if (_lastTabSyncAt == null ||
        now.difference(_lastTabSyncAt!) >= const Duration(seconds: 2)) {
      _lastTabSyncAt = now;
      final role = ref.read(authSessionProvider)?.role;
      unawaited(ref.read(admissionsProvider.notifier).syncFromSupabase(role: role));
    }
  }

  @override
  void initState() {
    super.initState();
    _visitedTabs = {widget.selectedIndex};
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
      value: 1.0,
    );
    _slideAnim = const AlwaysStoppedAnimation(Offset.zero);
  }

  @override
  void didUpdateWidget(covariant MkcWorkspaceShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pages.length != oldWidget.pages.length ||
        widget.logoutRoute != oldWidget.logoutRoute) {
      _visitedTabs = {widget.selectedIndex};
      return;
    }
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      _visitedTabs.add(widget.selectedIndex);
      final forward = widget.selectedIndex > oldWidget.selectedIndex;
      _slideAnim = Tween<Offset>(
        begin: Offset(forward ? 0.025 : -0.025, 0),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic),
      );
      _slideCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthSession?>(authSessionProvider, (prev, next) {
      if (prev != null && next == null && mounted) {
        final reason = ref.read(accessRevokedNoticeProvider);
        if (reason != null && reason.isNotEmpty) {
          ref.read(accessRevokedNoticeProvider.notifier).state = null;
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(
              SnackBar(
                content: Text(reason),
                backgroundColor: AppColors.statusDenied,
              ),
            );
        }
        context.go(widget.logoutRoute);
      }
    });

    final session = ref.watch(authSessionProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final surfaceColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final profileBytes = session?.profileImageBytes;
    final displayName = session?.displayName ?? widget.defaultDisplayName;
    final hideTopBarOnWideDashboard = isWide && widget.selectedIndex == 0;
    final profileIdx = widget.navItems.length - 1;
    final selectedIndex = widget.selectedIndex;
    final useMidnightRail = widget.useMidnightRail;
    final navItems = widget.navItems;
    final pages = widget.pages;
    final onSelectTab = _handleTabSelected;
    final logoutRoute = widget.logoutRoute;
    final signedInstitution = session?.institution;

    return Scaffold(
      appBar: hideTopBarOnWideDashboard
          ? null
          : AppBar(
              toolbarHeight: 68,
              title: signedInstitution != null
                  ? _InstitutionAppBarBrand(institution: signedInstitution)
                  : const MkcLogo(crestSize: 42),
              actions: [
                ...widget.extraAppBarActions,
                const SizedBox(width: 8),
              ],
            ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            final animatedContent = SlideTransition(
              position: _slideAnim,
              child: IndexedStack(
                index: selectedIndex,
                sizing: StackFit.expand,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    _visitedTabs.contains(i)
                        ? RepaintBoundary(child: pages[i])
                        : const SizedBox.shrink(),
                ],
              ),
            );

            if (!isWide) return animatedContent;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RepaintBoundary(
                  child: Container(
                    width: useMidnightRail ? 90 : 84,
                    margin: useMidnightRail
                        ? EdgeInsets.zero
                        : const EdgeInsets.fromLTRB(16, 10, 8, 16),
                    decoration: BoxDecoration(
                      borderRadius: useMidnightRail
                          ? const BorderRadius.only(
                              topRight: Radius.circular(24),
                              bottomRight: Radius.circular(24),
                            )
                          : BorderRadius.circular(24),
                      gradient: useMidnightRail
                          ? const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Color(0xFF0A1D42),
                                Color(0xFF0E295B),
                                Color(0xFF091A3A),
                              ],
                            )
                          : const LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [
                                Color(0xFF38BDF8),
                                Color(0xFF1D9BF0),
                                Color(0xFF0E74FF),
                                Color(0xFF093AF3),
                              ],
                              stops: [0.0, 0.30, 0.65, 1.0],
                            ),
                      boxShadow: [
                        BoxShadow(
                          color: (useMidnightRail
                                  ? const Color(0xFF0A1D42)
                                  : const Color(0xFF0475F6))
                              .withValues(alpha: 0.20),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: useMidnightRail
                          ? const BorderRadius.only(
                              topRight: Radius.circular(24),
                              bottomRight: Radius.circular(24),
                            )
                          : BorderRadius.circular(24),
                      child: Stack(
                        children: [
                          if (!useMidnightRail)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(painter: _SidebarWavePainter()),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
                            child: Column(
                              children: [
                                if (useMidnightRail) ...[
                                  Image.asset(
                                    'assets/images/admission_emblem_sm.png',
                                    height: 36,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.medium,
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                for (var i = 0; i < navItems.length; i++) ...[
                                  _RailButton(
                                    icon: navItems[i].icon,
                                    label: navItems[i].label,
                                    selected: selectedIndex == i,
                                    useMidnightRail: useMidnightRail,
                                    avatarBytes:
                                        !useMidnightRail && i == profileIdx ? profileBytes : null,
                                    displayName: displayName,
                                    onTap: () => onSelectTab(i),
                                  ),
                                  SizedBox(height: useMidnightRail ? 10 : 12),
                                ],
                                const Spacer(),
                                Tooltip(
                                  message: 'Logout',
                                  child: InkWell(
                                    onTap: () {
                                      ref.read(authSessionProvider.notifier).signOut();
                                      context.go(logoutRoute);
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: useMidnightRail
                                        ? Container(
                                            width: 64,
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 10,
                                              horizontal: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.08),
                                              borderRadius: BorderRadius.circular(14),
                                              border: Border.all(
                                                color: Colors.white.withValues(alpha: 0.16),
                                              ),
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.logout_rounded,
                                                  color: Colors.white,
                                                  size: 19,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'Logout',
                                                  style: AppTypography.medium(
                                                    size: 10,
                                                    color: Colors.white.withValues(alpha: 0.9),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : Padding(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 6,
                                              horizontal: 4,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white.withValues(alpha: 0.22),
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Text(
                                                    'Logout',
                                                    style: AppTypography.semiBold(
                                                      size: 10,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                const Icon(
                                                  Icons.logout_rounded,
                                                  color: Colors.white,
                                                  size: 21,
                                                ),
                                              ],
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(child: animatedContent),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : Container(
              decoration: BoxDecoration(
                color: surfaceColor,
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: NavigationBar(
                selectedIndex: selectedIndex,
                backgroundColor: surfaceColor,
                indicatorColor: AppColors.royalBlue.withValues(alpha: 0.14),
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return AppTypography.semiBold(
                    size: 11.5,
                    color: selected ? AppColors.royalBlue : primaryText.withValues(alpha: 0.6),
                  );
                }),
                onDestinationSelected: onSelectTab,
                destinations: [
                  for (var i = 0; i < navItems.length; i++)
                    NavigationDestination(
                      icon: i == profileIdx && profileBytes != null
                          ? ProfileAvatar(
                              radius: 12,
                              displayName: displayName,
                              imageBytes: profileBytes,
                            )
                          : Icon(navItems[i].icon),
                      selectedIcon: i == profileIdx && profileBytes != null
                          ? Container(
                              padding: const EdgeInsets.all(1.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.royalBlue, width: 1.5),
                              ),
                              child: ProfileAvatar(
                                radius: 11,
                                displayName: displayName,
                                imageBytes: profileBytes,
                              ),
                            )
                          : Icon(navItems[i].icon, color: AppColors.royalBlue),
                      label: navItems[i].label,
                    ),
                ],
              ),
            ),
    );
  }
}

class _RailButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool useMidnightRail;
  final Uint8List? avatarBytes;
  final String displayName;
  final VoidCallback onTap;

  const _RailButton({
    required this.icon,
    required this.label,
    required this.selected,
    this.useMidnightRail = false,
    this.avatarBytes,
    this.displayName = 'MK',
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (useMidnightRail) {
      return Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 76,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF0E74FF) : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0E74FF).withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 21,
                  color: selected ? Colors.white : Colors.white.withValues(alpha: 0.78),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.medium(
                      size: 10,
                      color: selected ? Colors.white : Colors.white.withValues(alpha: 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: selected ? Colors.white.withValues(alpha: 0.26) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: selected
                ? Border.all(color: Colors.white.withValues(alpha: 0.35), width: 1)
                : null,
          ),
          child: avatarBytes != null
              ? Center(
                  child: Container(
                    padding: EdgeInsets.all(selected ? 1.5 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: selected ? 0.95 : 0.65),
                        width: 1.5,
                      ),
                    ),
                    child: ProfileAvatar(
                      radius: 14,
                      displayName: displayName,
                      imageBytes: avatarBytes,
                    ),
                  ),
                )
              : Icon(
                  icon,
                  size: 22,
                  color: selected ? Colors.white : Colors.white.withValues(alpha: 0.82),
                ),
        ),
      ),
    );
  }
}

class _SidebarWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    final wave1 = Path()
      ..moveTo(0, h * 0.28)
      ..quadraticBezierTo(w * 0.85, h * 0.18, w, h * 0.36)
      ..lineTo(w, h * 0.62)
      ..quadraticBezierTo(w * 0.25, h * 0.50, 0, h * 0.68)
      ..close();
    canvas.drawPath(wave1, p1);

    final p2 = Paint()
      ..color = const Color(0xFF60CFFF).withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    final wave2 = Path()
      ..moveTo(w, h * 0.56)
      ..quadraticBezierTo(w * 0.15, h * 0.66, 0, h * 0.82)
      ..lineTo(0, h)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(wave2, p2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _InstitutionAppBarBrand extends StatelessWidget {
  final InstitutionBranding institution;

  const _InstitutionAppBarBrand({required this.institution});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.darkTextPrimary : AppColors.deepNavy;
    final secondaryText =
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: institution.crestColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: institution.crestColor.withValues(alpha: 0.28),
            ),
          ),
          child: Center(
            child: Text(
              institution.shortCode,
              style: AppTypography.extraBold(
                size: 11.5,
                color: institution.crestColor,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                institution.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bold(
                  size: 14.5,
                  color: primaryText,
                  height: 1.15,
                ),
              ),
              Text(
                'Markaz Knowledge City',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.regular(
                  size: 11,
                  color: secondaryText,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
