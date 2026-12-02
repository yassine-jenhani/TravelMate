
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../providers/auth_provider.dart';
import 'app_routes.dart';

/// Wraps every protected screen.
/// It decides what to show: the screen, a loader, or a redirect.
class RouteGuard extends StatefulWidget {
  const RouteGuard({
    super.key,
    required this.routeName,
    required this.child,
  });

  final String routeName;
  final Widget child;

  @override
  State<RouteGuard> createState() => _RouteGuardState();
}

class _RouteGuardState extends State<RouteGuard> {
  static DateTime? _lastRedirect;

  bool _redirecting = false;

  /// Replaces the whole navigation stack by [target] (only once).
  void _redirect(String target, {String? message}) {
    if (_redirecting) return;
    _redirecting = true;

    // Prevent multiple guards from triggering redirects simultaneously.
    final now = DateTime.now();
    final last = _lastRedirect;

    if (last != null &&
        now.difference(last) < const Duration(milliseconds: 800)) {
      return;
    }

    _lastRedirect = now;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }

      Navigator.of(context, rootNavigator: true)
          .pushNamedAndRemoveUntil(target, (_) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // 1. Wait until authentication status is initialized.
    if (auth.isInitializing) {
      return const _GuardLoading();
    }

    // 2. User is not authenticated.
    if (!auth.isAuthenticated) {
      _redirect(
        AppRoutes.welcome,
        message: auth.errorMessage,
      );
      return const _GuardLoading();
    }

    // 3. User is authenticated, but profile is not loaded.
    if (auth.user == null) {
      return const _ProfileErrorView();
    }

    // 4. Check whether the user's role can access this screen.
    if (!AppRoutes.canAccess(widget.routeName, auth.role)) {
      _redirect(
        AppRoutes.routeForRole(auth.role),
        message: "You don't have access to that page.",
      );
      return const _GuardLoading();
    }

    // 5. Access granted.
    return widget.child;
  }
}

/// Loading screen displayed during authentication or redirection.
class _GuardLoading extends StatelessWidget {
  const _GuardLoading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

/// Displayed when the user's profile cannot be loaded.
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
              Icon(
                Icons.cloud_off_rounded,
                size: 64,
                color: AppColors.primary.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 16),
              const Text(
                'We could not load your profile.\n'
                    'Check your connection and try again.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: auth.refreshProfile,
                child: const Text('Retry'),
              ),
              TextButton(
                onPressed: auth.signOut,
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
