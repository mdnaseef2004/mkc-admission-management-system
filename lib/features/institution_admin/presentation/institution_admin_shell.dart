import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/widgets/mkc_workspace_shell.dart';
import '../../../../core/widgets/status_badge.dart';
import 'institution_applications_screen.dart';
import 'institution_courses_screen.dart';
import 'institution_dashboard_screen.dart';
import 'institution_profile_screen.dart';
import 'institution_reports_screen.dart';

/// Institution Admin workspace matching the 5-tab Midnight Navy rail layout:
/// Home, Enquiries, Courses, Reports, Settings.
class InstitutionAdminShell extends ConsumerStatefulWidget {
  const InstitutionAdminShell({super.key});

  @override
  ConsumerState<InstitutionAdminShell> createState() =>
      _InstitutionAdminShellState();
}

class _InstitutionAdminShellState extends ConsumerState<InstitutionAdminShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      InstitutionDashboardScreen(
        onOpenCourses: () => setState(() => _tabIndex = 2),
        onOpenSettings: () => setState(() => _tabIndex = 4),
        onOpenApplications: ({
          AdmissionStatus? status,
          DateFilterPreset datePreset = DateFilterPreset.all,
        }) {
          ref.read(institutionRecordsFilterProvider.notifier).applyDashboardPreset(
                status: status,
                datePreset: datePreset,
              );
          setState(() => _tabIndex = 1);
        },
      ),
      const InstitutionApplicationsScreen(),
      const InstitutionCoursesScreen(),
      InstitutionReportsScreen(
        onOpenApplications: ({
          AdmissionStatus? status,
          DateFilterPreset datePreset = DateFilterPreset.all,
        }) {
          ref.read(institutionRecordsFilterProvider.notifier).applyDashboardPreset(
                status: status,
                datePreset: datePreset,
              );
          setState(() => _tabIndex = 1);
        },
      ),
      InstitutionProfileScreen(
        onOpenCourses: () => setState(() => _tabIndex = 2),
      ),
    ];

    const navItems = [
      MkcNavItem(label: 'Home', icon: Icons.home_rounded),
      MkcNavItem(label: 'Enquiries', icon: Icons.groups_rounded),
      MkcNavItem(label: 'Courses', icon: Icons.menu_book_rounded),
      MkcNavItem(label: 'Reports', icon: Icons.bar_chart_rounded),
      MkcNavItem(label: 'Settings', icon: Icons.settings_rounded),
    ];

    return MkcWorkspaceShell(
      selectedIndex: _tabIndex,
      onSelectTab: (idx) => setState(() => _tabIndex = idx),
      navItems: navItems,
      pages: pages,
      logoutRoute: '/login/institution',
      defaultDisplayName: 'Institution Admin',
      useMidnightRail: true,
    );
  }
}
