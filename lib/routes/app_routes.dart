import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../screens/admin/add_admin_screen.dart';
import '../screens/admin/add_provider_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_details_screen.dart';
import '../screens/admin/manage_admins_screen.dart';
import '../screens/admin/manage_providers_screen.dart';
import '../screens/provider/destination_details_screen.dart';
import '../screens/provider/destination_form_screen.dart';
import '../screens/traveler/explore_screen.dart';
import '../screens/admin/admin_destination_details_screen.dart';
import '../screens/traveler/traveler_destination_details_screen.dart';
import '../routes/destination_route_args.dart';
import '../screens/admin/manage_destinations_screen.dart';
import '../screens/traveler/home_screen.dart';
import '../screens/provider/my_destinations_screen.dart';
import '../screens/admin/manage_travelers_screen.dart';
import '../screens/admin/provider_details_screen.dart';
import '../screens/admin/traveler_details_screen.dart';
import '../screens/common/profile_screen.dart';
import '../screens/auth/login_screen.dart';
import 'route_guard.dart';
import '../screens/auth/register_screen.dart';
import '../screens/common/role_placeholder_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/welcome/welcome_screen.dart';
import '../screens/auth/forgot_password_screen.dart';

class AppRoutes {
  // ---------- Public ----------
  static const splash = '/';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';

  // ---------- Traveler ----------
  static const home = '/home';
  static const myTrips = '/my-trips';
  static const myReservations = '/my-reservations';
  static const explore = '/explore';
  static const destinationDetails = '/destinations/details';

  // ---------- Provider ----------
  static const providerDashboard = '/provider';
  static const providerDestinations = '/provider/destinations';
  static const providerDestinationForm = '/provider/destinations/form'; // create or edit
  static const providerDestinationDetails = '/provider/destinations/details';
  static const providerActivities = '/provider/activities';
  static const providerReservations = '/provider/reservations';

  // ---------- Admin area (admin AND super admin share the dashboard) ----------
  static const adminDashboard = '/admin';
  static const adminTravelers = '/admin/travelers'; // admin + super admin
  static const adminTravelerDetails = '/admin/travelers/details'; // <-- 2. Added
  static const adminProviders = '/admin/providers'; // admin + super admin
  static const adminAdmins = '/admin/admins'; // super admin only
  static const adminAdminsNew = '/admin/admins/new'; // super admin only
  static const adminAdminDetails = '/admin/admins/details'; // super admin only
  static const adminProvidersNew = '/admin/providers/new'; // admin + super admin
  static const adminProviderDetails = '/admin/providers/details'; // admin + super admin
  static const adminDestinations = '/admin/destinations';
  static const adminDestinationDetails = '/admin/destinations/details';

  // ---------- Shared by several roles ----------
  static const notifications = '/notifications';
  static const profile = '/profile';
  static const settings = '/settings';
  static const help = '/help';

  // ---------- Who can open what (single source of truth) ----------
  static const _everyone = <UserRole>{
    UserRole.traveler,
    UserRole.destinationProvider,
    UserRole.admin,
    UserRole.superAdmin,
  };
  static const _admins = <UserRole>{UserRole.admin, UserRole.superAdmin};
  static const _superOnly = <UserRole>{UserRole.superAdmin};

  static const Map<String, Set<UserRole>> access = {
    home: {UserRole.traveler},
    myTrips: {UserRole.traveler},
    myReservations: {UserRole.traveler},

    providerDashboard: {UserRole.destinationProvider},
    providerDestinationForm: {UserRole.destinationProvider},
    providerDestinationDetails: {UserRole.destinationProvider},
    providerDestinations: {UserRole.destinationProvider},
    providerActivities: {UserRole.destinationProvider},
    providerReservations: {UserRole.destinationProvider},

    adminDashboard: _admins,
    adminTravelers: _admins,
    adminTravelerDetails: _admins, // <-- 3. Added
    adminProviders: _admins,
    adminAdmins: _superOnly,
    adminAdminsNew: _superOnly,
    adminAdminDetails: _superOnly,
    adminProvidersNew: _admins,
    adminProviderDetails: _admins,
    adminDestinations: _admins,
    adminDestinationDetails: _admins,

    explore: {UserRole.traveler},
    destinationDetails: {UserRole.traveler},

    notifications: {UserRole.traveler, UserRole.destinationProvider},
    profile: _everyone,
    settings: _everyone,
    help: _everyone,
  };

  /// Every navigation goes through here. Screens listed in [access] are
  /// wrapped by the guard; public screens (splash, welcome, login...) are not.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? '';
    final builder = routes[name];

    if (builder == null) {
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => const _Placeholder('Page not found'),
      );
    }

    final protected = access.containsKey(name);
    return MaterialPageRoute(
      settings: settings, // keeps the name and the arguments
      builder: (context) => protected
          ? RouteGuard(routeName: name, child: builder(context))
          : builder(context),
    );
  }

  /// Routes missing from [access] (splash, welcome, login...) are public.
  static bool canAccess(String route, UserRole role) =>
      access[route]?.contains(role) ?? true;

  /// Where each role lands after signing in (or when a session is restored).
  static String routeForRole(UserRole role) => switch (role) {
    UserRole.traveler => home,
    UserRole.admin || UserRole.superAdmin => adminDashboard,
    UserRole.destinationProvider => providerDashboard,
  };

  static final Map<String, WidgetBuilder> routes = {
    // Public
    splash: (_) => const SplashScreen(),
    forgotPassword: (_) => const ForgotPasswordScreen(),
    welcome: (_) => const WelcomeScreen(),
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    profile: (_) => const ProfileScreen(),

    // Admin area: real screens
    adminDashboard: (_) => const AdminDashboardScreen(),
    adminAdmins: (_) => const ManageAdminsScreen(),
    adminAdminsNew: (_) => const AddAdminScreen(),
    adminAdminDetails: (context) {
      final uid = ModalRoute
          .of(context)
          ?.settings
          .arguments;
      if (uid is! String) return const _Placeholder('Admin not found');
      return AdminDetailsScreen(uid: uid);
    },
    adminProviders: (_) => const ManageProvidersScreen(),
    adminProvidersNew: (_) => const AddProviderScreen(),
    adminProviderDetails: (context) {
      final uid = ModalRoute
          .of(context)
          ?.settings
          .arguments;
      if (uid is! String) return const _Placeholder('Provider not found');
      return ProviderDetailsScreen(uid: uid);
    },
    adminTravelers: (_) => const ManageTravelersScreen(),
    adminTravelerDetails: (context) {
      final uid = ModalRoute
          .of(context)
          ?.settings
          .arguments;
      if (uid is! String) return const _Placeholder('Traveler not found');
      return TravelerDetailsScreen(uid: uid);
    },
    adminDestinations: (_) => const ManageDestinationsScreen(),
    adminDestinationDetails: (context) {
      final id = ModalRoute
          .of(context)
          ?.settings
          .arguments;
      if (id is! String) return const _Placeholder('Destination not found');
      return AdminDestinationDetailsScreen(id: id);
    },
    destinationDetails: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is! DestinationRouteArgs) {
        return const _Placeholder('Destination not found');
      }
      return TravelerDestinationDetailsScreen(args: args);
    },
    home: (_) => const HomeScreen(),
    explore: (_) => const ExploreScreen(),
  };
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Center(child: Text(title)),

  );
}