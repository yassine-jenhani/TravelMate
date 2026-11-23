import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    await context.read<AuthProvider>().signOut();
    if (context.mounted) {
      Navigator.pushNamedAndRemoveUntil(
          context, AppRoutes.welcome, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final role = auth.role;
    final isSuper = role.canManageAdmins;

    // Buttons every admin sees
    final actions = <_DashboardAction>[
      _DashboardAction(
        icon: Icons.storefront_rounded,
        title: 'Destination providers',
        subtitle: 'Add and manage providers',
        route: AppRoutes.adminProviders,
      ),
      // Buttons only the super admin sees
      if (isSuper)
        _DashboardAction(
          icon: Icons.admin_panel_settings_rounded,
          title: 'Manage admins',
          subtitle: 'Add, remove and list admins',
          route: AppRoutes.adminAdmins,
          superOnly: true,
        ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dashboard'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hello, ${auth.user?.name ?? ''}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Chip(
                avatar: Icon(
                  isSuper ? Icons.shield_rounded : Icons.badge_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
                label: Text(isSuper ? 'Super Admin' : 'Admin'),
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                side: BorderSide.none,
              ),
            ],
          ),
          const SizedBox(height: 20),
          for (final a in actions) ...[
            _ActionCard(action: a),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _DashboardAction {
  const _DashboardAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
    this.superOnly = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
  final bool superOnly;
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.action});
  final _DashboardAction action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.pushNamed(context, action.route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: action.superOnly
                    ? AppColors.accent.withValues(alpha: 0.15)
                    : AppColors.primary.withValues(alpha: 0.12),
                child: Icon(
                  action.icon,
                  color: action.superOnly ? AppColors.accent : AppColors.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      action.subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
