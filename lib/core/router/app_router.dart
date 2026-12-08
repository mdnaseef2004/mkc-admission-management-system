import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/admission_admin/presentation/admission_admin_shell.dart';
import '../../features/auth/presentation/admission_admin_login_screen.dart';
import '../../features/auth/presentation/institution_admin_login_screen.dart';
import '../../features/auth/presentation/role_selector_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/super_admin_login_screen.dart';
import '../../features/institution_admin/presentation/institution_admin_shell.dart';
import '../../features/super_admin/presentation/super_admin_shell.dart';
import '../models/admin_role.dart';
import '../services/supabase_service.dart';
import '../state/auth_provider.dart';
import '../theme/app_colors.dart';

CustomTransitionPage<void> _smoothRoutePage(
  GoRouterState state,
  Widget child,
) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 180),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.05, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/portal',
        pageBuilder: (context, state) =>
            _smoothRoutePage(state, const RoleSelectorScreen()),
      ),
      GoRoute(
        path: '/login/admission',
        pageBuilder: (context, state) =>
            _smoothRoutePage(state, const AdmissionAdminLoginScreen()),
      ),
      GoRoute(
        path: '/login/institution',
        pageBuilder: (context, state) =>
            _smoothRoutePage(state, const InstitutionAdminLoginScreen()),
      ),
      GoRoute(
        path: '/login/super',
        pageBuilder: (context, state) =>
            _smoothRoutePage(state, const SuperAdminLoginScreen()),
      ),
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) =>
            _smoothRoutePage(state, const _AuthenticatedHomeGate()),
      ),
    ],
  );
});

class _AuthenticatedHomeGate extends ConsumerStatefulWidget {
  const _AuthenticatedHomeGate();

  @override
  ConsumerState<_AuthenticatedHomeGate> createState() =>
      _AuthenticatedHomeGateState();
}

class _AuthenticatedHomeGateState
    extends ConsumerState<_AuthenticatedHomeGate> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(authSessionProvider) == null) {
      _checking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _restoreOrRedirect());
    }
  }

  Future<void> _restoreOrRedirect() async {
    if (!mounted) return;
    final restored = MkcSupabaseService.isEnabled
        ? await ref
            .read(authSessionProvider.notifier)
            .restoreSupabaseSessionIfNeeded()
        : false;
    if (!mounted) return;
    if (!restored && ref.read(authSessionProvider) == null) {
      context.go('/portal');
      return;
    }
    setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    if (session != null) {
      return switch (session.role) {
        AdminRole.admissionAdmin => const AdmissionAdminShell(),
        AdminRole.institutionAdmin => const InstitutionAdminShell(),
        AdminRole.superAdmin => const SuperAdminShell(),
      };
    }

    return Scaffold(
      body: Center(
        child: _checking
            ? const CircularProgressIndicator(color: AppColors.royalBlue)
            : TextButton(
                onPressed: () => context.go('/portal'),
                child: const Text('Return to Portal'),
              ),
      ),
    );
  }
}
