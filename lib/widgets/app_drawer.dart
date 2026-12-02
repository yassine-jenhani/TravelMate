import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../screens/traveler/traveler_shell.dart';
import '../models/user_role.dart';
import '../providers/auth_provider.dart';
import '../routes/app_routes.dart';

class _NavItem {
  const _NavItem(this.label, this.icon, this.route);
  final String label;
  final IconData icon;
  final String route;
}

/// Every possible entry, in display order. Groups are separated by a divider.
/// Visibility is NOT decided here: it comes from AppRoutes.access.
const _groups = <List<_NavItem>>[
  [
    // Traveler
    _NavItem('Home', Icons.home_rounded, AppRoutes.home),
    _NavItem('Explore', Icons.explore_outlined, AppRoutes.explore),
    _NavItem('My Trips', Icons.luggage_rounded, AppRoutes.myTrips),
    _NavItem('My Reservations', Icons.confirmation_number_outlined,
        AppRoutes.myReservations),
    _NavItem('Favorites', Icons.favorite_border_rounded, AppRoutes.favorites),
    // Provider
    _NavItem('Dashboard', Icons.dashboard_rounded, AppRoutes.providerDashboard),
    _NavItem('My Destinations', Icons.place_outlined,
        AppRoutes.providerDestinations),
    _NavItem('My Activities', Icons.hiking_rounded, AppRoutes.providerActivities),
    _NavItem('Reservations', Icons.event_available_outlined,
        AppRoutes.providerReservations),
    // Admin / super admin
    _NavItem('Dashboard', Icons.dashboard_rounded, AppRoutes.adminDashboard),
    _NavItem('Travelers', Icons.groups_outlined, AppRoutes.adminTravelers),
    _NavItem('Destination providers', Icons.storefront_outlined,
        AppRoutes.adminProviders),
    _NavItem('Destinations', Icons.map_outlined, AppRoutes.adminDestinations),
    _NavItem('Manage admins', Icons.admin_panel_settings_outlined,
        AppRoutes.adminAdmins),
  ],
  [
    _NavItem('Notifications', Icons.notifications_none_rounded,
        AppRoutes.notifications),
    _NavItem('Profile', Icons.person_outline, AppRoutes.profile),
  ],
  [
    _NavItem('Settings', Icons.settings_outlined, AppRoutes.settings),
    _NavItem('Help & Support', Icons.help_outline_rounded, AppRoutes.help),
  ],
];

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  /// Inside the traveler shell, tab items switch tab and other pages open
  /// inside the current tab. Elsewhere, the role's home stays at the bottom
  /// of the stack, so Back returns to it.
  void _go(BuildContext context, String route, String? current, UserRole role) {
    final navigator = Navigator.of(context);
    final shell = TravelerShell.maybeOf(context);
    final home = AppRoutes.routeForRole(role);

    navigator.pop(); // close the drawer

    if (shell != null && TravelerShell.isTabRoute(route)) {
      shell.selectRoute(route);
      return;
    }
    if (route == current) return;

    if (route == home) {
      navigator.popUntil((r) => r.isFirst || r.settings.name == home);
    } else {
      navigator.pushNamedAndRemoveUntil(
        route,
            (r) => r.isFirst || r.settings.name == home,
      );
    }
  }

  Future<void> _logout(BuildContext context) async {
    // The route guard sends the user back to the Welcome screen.
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final role = auth.role;
    final current = ModalRoute.of(context)?.settings.name;

    // Keep only what this role may open, and drop empty groups.
    final groups = [
      for (final g in _groups)
        [for (final i in g) if (AppRoutes.canAccess(i.route, role)) i],
    ].where((g) => g.isNotEmpty).toList();

    return Drawer(
      backgroundColor: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            _DrawerHeader(
              name: auth.user?.name ?? '',
              email: auth.user?.email ?? auth.firebaseUser?.email ?? '',
              photoUrl: auth.user?.photoUrl ?? '',
              role: role,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (var g = 0; g < groups.length; g++) ...[
                    if (g > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                        child: Divider(height: 1),
                      ),
                    for (final item in groups[g])
                      _NavTile(
                        icon: item.icon,
                        label: item.label,
                        selected: item.route == current,
                        onTap: () => _go(context, item.route, current, role),
                      ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: _NavTile(
                icon: Icons.logout_rounded,
                label: 'Log Out',
                color: const Color(0xFFB3261E),
                onTap: () => _logout(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({
    required this.name,
    required this.email,
    required this.photoUrl,
    required this.role,
  });

  final String name;
  final String email;
  final String photoUrl;
  final UserRole role;

  static String _initials(String name) {
    final parts =
    name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final second = parts.length > 1 ? parts[1][0] : '';
    return (first + second).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                // If the photo is missing or fails to load, the initials show.
                foregroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                child: Text(
                  _initials(name),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            name.isEmpty ? 'TravelMate user' : name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            email,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          _RoleBadge(role: role),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  const _RoleBadge({required this.role});
  final UserRole role;

  (Color, Color, IconData) get _style => switch (role) {
    UserRole.traveler => (
    AppColors.accent.withValues(alpha: 0.2),
    const Color(0xFF8A3B00),
    Icons.flight_takeoff_rounded,
    ),
    UserRole.destinationProvider => (
    AppColors.primary.withValues(alpha: 0.12),
    AppColors.primaryDark,
    Icons.storefront_rounded,
    ),
    UserRole.admin => (
    const Color(0xFFE3ECFA),
    const Color(0xFF1F4E8C),
    Icons.badge_rounded,
    ),
    UserRole.superAdmin => (
    AppColors.textDark,
    Colors.white,
    Icons.shield_rounded,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = _style;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            role.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? color; // overrides the colors (used by Log Out)

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : (color ?? Theme.of(context).colorScheme.onSurface);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: selected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: fg),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}