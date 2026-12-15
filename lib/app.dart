import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/theme.dart';
import 'features/auth/auth_gate.dart';
import 'features/root_shell.dart';
import 'features/streaks/streak_screen.dart';
import 'features/day/day_detail_screen.dart';
import 'features/settings/location_settings_screen.dart';
import 'features/settings/notification_settings_screen.dart';
import 'features/settings/calculation_settings_screen.dart';
import 'features/settings/goals_screen.dart';
import 'services/notification_service.dart';
import 'state/providers.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/streaks',
        builder: (context, state) => const StreakScreen(),
      ),
      GoRoute(
        path: '/',
        builder: (context, state) {
          final tab = state.uri.queryParameters['tab'];
          return RootShell(initialTab: _tabIndex(tab));
        },
      ),
      GoRoute(
        path: '/day/:date',
        builder: (context, state) =>
            DayDetailScreen(dateKey: state.pathParameters['date']!),
      ),
      GoRoute(
        path: '/settings/location',
        builder: (context, state) => const LocationSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/notifications',
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/settings/calculation',
        builder: (context, state) => const CalculationSettingsScreen(),
      ),
      GoRoute(
        path: '/goals',
        builder: (context, state) => const GoalsScreen(),
      ),
    ],
  );
});

int _tabIndex(String? tab) {
  switch (tab) {
    case 'calendar':
      return 1;
    case 'reports':
      return 2;
    case 'reflection':
      return 3;
    case 'settings':
      return 4;
    default:
      return 0;
  }
}

class SajdaApp extends ConsumerStatefulWidget {
  final String? initialPayload;
  const SajdaApp({super.key, this.initialPayload});

  @override
  ConsumerState<SajdaApp> createState() => _SajdaAppState();
}

class _SajdaAppState extends ConsumerState<SajdaApp> {
  @override
  void initState() {
    super.initState();
    // Route taps on notifications to the right screen.
    notificationTapStream.stream.listen(_handlePayload);
    if (widget.initialPayload != null) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => _handlePayload(widget.initialPayload!));
    }
  }

  void _handlePayload(String payload) {
    final router = ref.read(goRouterProvider);
    if (payload == NotificationService.reviewPayload) {
      router.go('/');
    } else if (payload.startsWith('open:day:')) {
      router.go('/day/${payload.substring('open:day:'.length)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'Sajda',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      routerConfig: router,
      builder: (context, child) => AuthGate(child: child!),
    );
  }
}
