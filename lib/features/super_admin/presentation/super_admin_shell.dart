import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/widgets/mkc_workspace_shell.dart';
import '../../../../core/widgets/status_badge.dart';
import 'super_admissions_screen.dart';
import 'super_dashboard_screen.dart';
import 'super_institutions_screen.dart';
import 'super_profile_screen.dart';
import 'super_reports_screen.dart';

/// Super Admin workspace using the Midnight Navy 5-tab docked rail:
/// Home, Admissions, Institutions, Reports, Settings.
class SuperAdminShell extends ConsumerStatefulWidget {
  const SuperAdminShell({super.key});

  @override
  ConsumerState<SuperAdminShell> createState() => _SuperAdminShellState();
}

class _SuperAdminShellState extends ConsumerState<SuperAdminShell> {
  int _tabIndex = 0;

  void _openAdmissionsWithPreset({
    AdmissionStatus? status,
    String? institutionId,
    DateFilterPreset datePreset = DateFilterPreset.all,
  }) {
    ref.read(superRecordsFilterProvider.notifier).applyDashboardPreset(
          status: status,
          institutionId: institutionId,
          datePreset: datePreset,
        );
    setState(() => _tabIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      SuperDashboardScreen(
        onOpenInstitutions: () => setState(() => _tabIndex = 2),
        onOpenSettings: () => setState(() => _tabIndex = 4),
        onOpenAdmissions: _openAdmissionsWithPreset,
      ),
      const SuperAdmissionsScreen(),
      SuperInstitutionsScreen(
        onOpenInstitutionAdmissions: (instId) =>
            _openAdmissionsWithPreset(institutionId: instId),
      ),
      SuperReportsScreen(
        onOpenAdmissions: _openAdmissionsWithPreset,
      ),
      SuperProfileScreen(
        onOpenInstitutions: () => setState(() => _tabIndex = 2),
        onOpenAdmissions: () => _openAdmissionsWithPreset(),
      ),
    ];

    const navItems = [
      MkcNavItem(label: 'Home', icon: Icons.home_rounded),
      MkcNavItem(label: 'Admissions', icon: Icons.fact_check_rounded),
      MkcNavItem(label: 'Institutions', icon: Icons.apartment_rounded),
      MkcNavItem(label: 'Reports', icon: Icons.bar_chart_rounded),
      MkcNavItem(label: 'Settings', icon: Icons.settings_rounded),
    ];

    return MkcWorkspaceShell(
      selectedIndex: _tabIndex,
      onSelectTab: (idx) => setState(() => _tabIndex = idx),
      navItems: navItems,
      pages: pages,
      logoutRoute: '/login/super',
      defaultDisplayName: 'Super Admin',
      useMidnightRail: true,
    );
  }
}
