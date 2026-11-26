import 'package:go_router/go_router.dart';

import '../features/auth/auth_gate.dart';
import '../features/auth/splash_screen.dart';

class AppRoutes {
  static const String splash = '/';
  static const String gate = '/gate';
}

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.gate,
      builder: (context, state) => const AuthGate(),
    ),
  ],
);
