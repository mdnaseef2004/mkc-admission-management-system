import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/state/admissions_provider.dart';
import '../../../../core/widgets/mkc_workspace_shell.dart';
import '../../../../core/widgets/status_badge.dart';
import 'add_admission_screen.dart';
import 'admission_dashboard_screen.dart';
import 'admission_profile_screen.dart';
import 'admission_records_screen.dart';
import 'follow_ups_screen.dart';

/// Admission Admin workspace with Part 7 navigation: Home, Add Admission, Records, Profile.
class AdmissionAdminShell extends ConsumerStatefulWidget {
  const AdmissionAdminShell({super.key});

  @override
  ConsumerState<AdmissionAdminShell> createState() => _AdmissionAdminShellState();
}

class _AdmissionAdminShellState extends ConsumerState<AdmissionAdminShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdmissionDashboardScreen(
        onQuickAdd: () => setState(() => _tabIndex = 1),
        onOpenRecords: ({AdmissionStatus? status, DateFilterPreset datePreset = DateFilterPreset.all}) {
          ref.read(recordsFilterProvider.notifier).applyDashboardPreset(
                status: status,
                datePreset: datePreset,
              );
          setState(() => _tabIndex = 2);
        },
      ),
      AddAdmissionScreen(
        onSavedGoToDashboard: () => setState(() => _tabIndex = 0),
        onSavedGoToRecords: () => setState(() => _tabIndex = 2),
      ),
      const AdmissionRecordsScreen(),
      const AdmissionProfileScreen(),
    ];

    const navItems = [
      MkcNavItem(label: 'Home', icon: Icons.home_rounded),
      MkcNavItem(label: 'Add Admission', icon: Icons.person_add_alt_1_rounded),
      MkcNavItem(label: 'Records', icon: Icons.folder_shared_rounded),
      MkcNavItem(label: 'Profile', icon: Icons.person_rounded),
    ];

    return MkcWorkspaceShell(
      selectedIndex: _tabIndex,
      onSelectTab: (idx) => setState(() => _tabIndex = idx),
      navItems: navItems,
      pages: pages,
      logoutRoute: '/login/admission',
      defaultDisplayName: 'Amina Farooq',
      extraAppBarActions: [
        IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const FollowUpsScreen()),
          ),
          icon: const Icon(Icons.notifications_none_rounded),
          tooltip: 'Follow-ups & Reminders',
        ),
      ],
    );
  }
}
