import 'package:flutter/material.dart';

import '../models/user_role.dart';
import '../screens/admin/add_admin_screen.dart';
import '../screens/admin/add_provider_screen.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/admin/admin_destination_details_screen.dart';
import '../screens/admin/admin_details_screen.dart';
import '../screens/admin/manage_admins_screen.dart';
import '../screens/traveler/traveler_shell.dart';
import '../screens/common/settings_screen.dart';
import '../screens/admin/manage_destinations_screen.dart';
import '../screens/admin/manage_providers_screen.dart';
import '../screens/admin/manage_travelers_screen.dart';
import '../screens/admin/provider_details_screen.dart';
import '../screens/admin/traveler_details_screen.dart';
import '../screens/traveler/favorites_screen.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/common/profile_screen.dart';
import '../screens/common/role_placeholder_screen.dart';
import '../screens/provider/destination_details_screen.dart';
import '../screens/provider/destination_form_screen.dart';
import '../screens/provider/my_destinations_screen.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/traveler/explore_screen.dart';
import '../screens/traveler/home_screen.dart';
import '../screens/traveler/traveler_destination_details_screen.dart';
import '../screens/welcome/welcome_screen.dart';
import 'destination_route_args.dart';
import 'route_guard.dart';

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
  static const favorites = '/favorites';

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
  static const adminTravelerDetails = '/admin/travelers/details';
  static const adminProviders = '/admin/providers'; // admin + super admin
  static const adminProvidersNew = '/admin/providers/new';
  static const adminProviderDetails = '/admin/providers/details';
  static const adminDestinations = '/admin/destinations';
  static const adminDestinationDetails = '/admin/destinations/details';
  static const adminAdmins = '/admin/admins'; // super admin only
  static const adminAdminsNew = '/admin/admins/new'; // super admin only
  static const adminAdminDetails = '/admin/admins/details'; // super admin only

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
  static const _providers = <UserRole>{UserRole.destinationProvider};
  static const _travelers = <UserRole>{UserRole.traveler};

  static const Map<String, Set<UserRole>> access = {
    home: _travelers,
    myTrips: _travelers,
    myReservations: _travelers,
    explore: _travelers,
    destinationDetails: _travelers,
    favorites: _travelers,

    providerDashboard: _providers,
    providerDestinations: _providers,
    providerDestinationForm: _providers,
    providerDestinationDetails: _providers,
    providerActivities: _providers,
    providerReservations: _providers,

    adminDashboard: _admins,
    adminTravelers: _admins,
    adminTravelerDetails: _admins,
    adminProviders: _admins,
    adminProvidersNew: _admins,
    adminProviderDetails: _admins,
    adminDestinations: _admins,
    adminDestinationDetails: _admins,
    adminAdmins: _superOnly,
    adminAdminsNew: _superOnly,
    adminAdminDetails: _superOnly,

    notifications: {UserRole.traveler, UserRole.destinationProvider},
    profile: _everyone,
    settings: _everyone,
    help: _everyone,
  };

  /// Routes missing from [access] (splash, welcome, login...) are public.
  static bool canAccess(String route, UserRole role) =>
      access[route]?.contains(role) ?? true;

  /// Where each role lands after signing in (or when a session is restored).
  static String routeForRole(UserRole role) => switch (role) {
    UserRole.traveler => home,
    UserRole.admin || UserRole.superAdmin => adminDashboard,
    UserRole.destinationProvider => providerDashboard,
  };

  // ---------- Screens that are really built ----------
  // When a screen is finished, add it HERE. It automatically replaces
  // its placeholder below, even if you forget to delete the placeholder.
  static final Map<String, WidgetBuilder> _screens = {
    // Public
    splash: (_) => const SplashScreen(),
    welcome: (_) => const WelcomeScreen(),
    login: (_) => const LoginScreen(),
    register: (_) => const RegisterScreen(),
    forgotPassword: (_) => const ForgotPasswordScreen(),

    // Shared
    profile: (_) => const ProfileScreen(),
    settings: (_) => const SettingsScreen(),

    // Traveler
    home: (_) => const TravelerShell(),
    explore: (_) => const ExploreScreen(),
    favorites: (_) => const FavoritesScreen(),
    destinationDetails: (context) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is! DestinationRouteArgs) {
        return const _Placeholder('Destination not found');
      }
      return TravelerDestinationDetailsScreen(args: args);
    },

    // Provider
    providerDestinations: (_) => const MyDestinationsScreen(),
    providerDestinationForm: (_) => const DestinationFormScreen(),
    providerDestinationDetails: (context) {
      final id = ModalRoute.of(context)?.settings.arguments;
      if (id is! String) return const _Placeholder('Destination not found');
      return DestinationDetailsScreen(id: id);
    },

    // Admin area
    adminDashboard: (_) => const AdminDashboardScreen(),

    adminAdmins: (_) => const ManageAdminsScreen(),
    adminAdminsNew: (_) => const AddAdminScreen(),
    adminAdminDetails: (context) {
      final uid = ModalRoute.of(context)?.settings.arguments;
      if (uid is! String) return const _Placeholder('Admin not found');
      return AdminDetailsScreen(uid: uid);
    },

    adminProviders: (_) => const ManageProvidersScreen(),
    adminProvidersNew: (_) => const AddProviderScreen(),
    adminProviderDetails: (context) {
      final uid = ModalRoute.of(context)?.settings.arguments;
      if (uid is! String) return const _Placeholder('Provider not found');
      return ProviderDetailsScreen(uid: uid);
    },

    adminTravelers: (_) => const ManageTravelersScreen(),
    adminTravelerDetails: (context) {
      final uid = ModalRoute.of(context)?.settings.arguments;
      if (uid is! String) return const _Placeholder('Traveler not found');
      return TravelerDetailsScreen(uid: uid);
    },

    adminDestinations: (_) => const ManageDestinationsScreen(),
    adminDestinationDetails: (context) {
      final id = ModalRoute.of(context)?.settings.arguments;
      if (id is! String) return const _Placeholder('Destination not found');
      return AdminDestinationDetailsScreen(id: id);
    },
  };

  // ---------- Temporary screens (each one already has the drawer) ----------
  static final Map<String, WidgetBuilder> _placeholders = {
    myTrips: (_) => const RolePlaceholderScreen(
        title: 'My Trips', icon: Icons.luggage_rounded),
    myReservations: (_) => const RolePlaceholderScreen(
        title: 'My Reservations', icon: Icons.confirmation_number_outlined),

    providerDashboard: (_) => const RolePlaceholderScreen(
        title: 'Provider Dashboard', icon: Icons.dashboard_rounded),
    providerActivities: (_) => const RolePlaceholderScreen(
        title: 'My Activities', icon: Icons.hiking_rounded),
    providerReservations: (_) => const RolePlaceholderScreen(
        title: 'Reservations', icon: Icons.event_available_outlined),

    notifications: (_) => const RolePlaceholderScreen(
        title: 'Notifications', icon: Icons.notifications_none_rounded),
    settings: (_) => const RolePlaceholderScreen(
        title: 'Settings', icon: Icons.settings_outlined),
    help: (_) => const RolePlaceholderScreen(
        title: 'Help & Support', icon: Icons.help_outline_rounded),
  };

  /// Placeholders first, real screens last: real screens always win.
  /// In debug mode, warns about any route that has no screen at all.
  static Map<String, WidgetBuilder> _buildRoutes() {
    final all = {..._placeholders, ..._screens};

    assert(() {
      for (final route in access.keys) {
        if (!all.containsKey(route)) {
          debugPrint('⚠️ Route "$route" is in the access table but has no screen.');
        }
      }
      for (final role in UserRole.values) {
        final landing = routeForRole(role);
        if (!all.containsKey(landing)) {
          debugPrint('⚠️ The landing route "$landing" of ${role.name} has no screen.');
        }
      }
      return true;
    }());

    return all;
  }

  static final Map<String, WidgetBuilder> routes = _buildRoutes();

  /// Every navigation goes through here. Screens listed in [access] are
  /// wrapped by the guard; public screens (splash, welcome, login...) are not.
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final name = settings.name ?? '';
    final builder = routes[name];

    if (builder == null) {
      debugPrint('Route not registered: "$name"');
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => _Placeholder('Page not found\n$name'),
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
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(title, textAlign: TextAlign.center)),
  );
}