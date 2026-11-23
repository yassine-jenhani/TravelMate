import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/common/role_placeholder_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/welcome/welcome_screen.dart';

class AppRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // One landing route per interface
  static const home = '/home'; // traveler
  static const adminDashboard = '/admin'; // admin AND super admin
  static const providerDashboard = '/provider';

  // Admin area
  static const adminProviders = '/admin/providers'; // admin + super admin
  static const adminAdmins = '/admin/admins'; // super admin only

  /// Where each role lands after signing in (or when a session is restored).
  static String routeForRole(UserRole role) => switch (role) {
    UserRole.traveler => home,
    UserRole.admin || UserRole.superAdmin => adminDashboard,
    UserRole.destinationProvider => providerDashboard,
  };

  static final Map<String, WidgetBuilder> routes = {
    splash: (_) => const SplashScreen(),
    welcome: (_) => const WelcomeScreen(),
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    forgotPassword: (_) => const _Placeholder('Forgot password'),

    home: (_) => const RolePlaceholderScreen(
        title: 'Traveler Home', icon: Icons.home_rounded),
    providerDashboard: (_) => const RolePlaceholderScreen(
        title: 'Provider Dashboard', icon: Icons.storefront_rounded),

    adminDashboard: (_) => const AdminDashboardScreen(),
    adminProviders: (_) => const _Placeholder('Destination providers'),
    adminAdmins: (_) => const _Placeholder('Manage admins'),
  };
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.title);
  final String title;

  @override
  Widget build(BuildContext context) =>
      Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Text(title)));
}