import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../providers/auth_provider.dart';
import 'app_routes.dart';

/// Wraps every protected screen. It decides, live, what to show:
/// the screen, a loader, or a redirect.
class RouteGuard extends StatefulWidget {
  const RouteGuard({super.key, required this.routeName, required this.child});

  final String routeName;
  final Widget child;

  @override
  State<RouteGuard> createState() => _RouteGuardState();
}

class _RouteGuardState extends State<RouteGuard> {
  bool _redirecting = false;

  /// Replaces the whole navigation stack by [target] (only once).
  void _redirect(String target, {String? message}) {
    if (_redirecting) return;
    _redirecting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return; // another navigation already removed this route
      if (message != null) {
        // The app-level messenger keeps the SnackBar on the next screen.
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
      Navigator.of(context).pushNamedAndRemoveUntil(target, (_) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // 1. We don't know yet whether a session exists.
    if (auth.isInitializing) return const _GuardLoading();

    // 2. Not signed in (never, logged out, or forced out by a deactivation).
    if (!auth.isAuthenticated) {
      _redirect(AppRoutes.welcome, message: auth.errorMessage);
      return const _GuardLoading();
    }

    // 3. Signed in, but the profile (and therefore the role) isn't loaded.
    //    Never guess a role: offer to retry.
    if (auth.user == null) return const _ProfileErrorView();

    // 4. Signed in, but this role may not open this screen.
    if (!AppRoutes.canAccess(widget.routeName, auth.role)) {
      _redirect(
        AppRoutes.routeForRole(auth.role),
        message: "You don't have access to that page.",
      );
      return const _GuardLoading();
    }

    return widget.child;
  }
}

class _GuardLoading extends StatelessWidget {
  const _GuardLoading();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class _ProfileErrorView extends StatelessWidget {
  const _ProfileErrorView();

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded,
                  size: 64, color: AppColors.primary.withValues(alpha: 0.6)),
              const SizedBox(height: 16),
              const Text(
                'We could not load your profile.\nCheck your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: auth.refreshProfile,
                child: const Text('Retry'),
              ),
              TextButton(
                onPressed: auth.signOut, // the guard then goes to Welcome
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}