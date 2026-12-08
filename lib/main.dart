import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/router/app_router.dart';
import 'core/services/supabase_service.dart';
import 'core/state/auth_provider.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await MkcSupabaseService.initialize();
  final container = ProviderContainer();
  await container
      .read(authSessionProvider.notifier)
      .restoreSupabaseSessionIfNeeded()
      .timeout(const Duration(seconds: 8), onTimeout: () => false);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MkcAdmissionApp(),
    ),
  );
}

class MkcAdmissionApp extends ConsumerWidget {
  const MkcAdmissionApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MKC Admission',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      scrollBehavior: const _MkcSmoothScrollBehavior(),
      routerConfig: router,
    );
  }
}

class _MkcSmoothScrollBehavior extends MaterialScrollBehavior {
  const _MkcSmoothScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.invertedStylus,
      };
}
