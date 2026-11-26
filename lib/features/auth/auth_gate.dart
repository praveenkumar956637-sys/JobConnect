import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/error_state.dart';
import '../../core/widgets/loading_view.dart';
import '../../services/auth_service.dart';
import '../../services/providers.dart';
import '../../services/role_service.dart';
import '../admin/dashboard/admin_home_screen.dart';
import '../user/user_shell.dart';
import 'login_screen.dart';

/// The single entry point after the splash screen. It decides what to show:
/// loading, login, user home, admin dashboard, or an error.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authService = ref.read(authServiceProvider);
    final roleService = ref.read(roleServiceProvider);

    return StreamBuilder<User?>(
      stream: authService.idTokenChanges,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: ErrorState(
              message: 'We could not check your sign-in status. Restart the app and try again.',
              onRetry: authService.signOut,
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: LoadingView(message: 'Checking your session...'),
          );
        }

        final user = snapshot.data;
        if (user == null) {
          return LoginScreen(authService: authService);
        }

        return _SignedInRouter(
          key: ValueKey(user.uid),
          user: user,
          authService: authService,
          roleService: roleService,
        );
      },
    );
  }
}

class _SignedInRouter extends StatefulWidget {
  const _SignedInRouter({
    super.key,
    required this.user,
    required this.authService,
    required this.roleService,
  });

  final User user;
  final AuthService authService;
  final RoleService roleService;

  @override
  State<_SignedInRouter> createState() => _SignedInRouterState();
}

class _SignedInRouterState extends State<_SignedInRouter> {
  late Future<AppRole> _roleFuture;

  @override
  void initState() {
    super.initState();
    _roleFuture = widget.roleService.getRole(widget.user);
  }

  void _retry() {
    setState(() {
      _roleFuture = widget.roleService.getRole(widget.user);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppRole>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: LoadingView(message: 'Verifying your account...'),
          );
        }

        final role = snapshot.data;
        if (snapshot.hasError || role == null) {
          // Role check failed: deny access instead of guessing.
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ErrorState(
                      message: 'We could not verify your account. Check your connection and try again.',
                      onRetry: _retry,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TextButton(
                      onPressed: widget.authService.signOut,
                      child: const Text('Sign out'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final email = widget.user.email ?? 'your account';
        switch (role) {
          case AppRole.admin:
            return AdminHomeScreen(
              email: email,
              onSignOut: widget.authService.signOut,
            );
          case AppRole.user:
            return UserShell(
              email: email,
              onSignOut: widget.authService.signOut,
            );
        }
      },
    );
  }
}
