import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/staff_widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static String _themeHint(ThemeMode mode) => switch (mode) {
    ThemeMode.system => 'Follows your phone\'s setting.',
    ThemeMode.light => 'Always use the light theme.',
    ThemeMode.dark => 'Always use the dark theme.',
  };

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ---------- Appearance ----------
          InfoCard(
            title: 'Appearance',
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (s) =>
                          settings.setThemeMode(s.first),
                      style: SegmentedButton.styleFrom(
                        selectedBackgroundColor: AppColors.primary,
                        selectedForegroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _themeHint(settings.themeMode),
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ---------- Language (coming with the localization phase) ----------
          const InfoCard(
            title: 'Language',
            child: ListTile(
              enabled: false,
              leading: Icon(Icons.language),
              title: Text('English'),
              subtitle: Text('Français and العربية are coming soon.'),
            ),
          ),
          const SizedBox(height: 16),

          // ---------- Account ----------
          InfoCard(
            title: 'Account',
            child: Column(
              children: [
                InfoRow('Name',
                    (auth.user?.name ?? '').isEmpty ? '—' : auth.user!.name),
                InfoRow('Email', auth.user?.email ?? '—'),
                InfoRow('Role', auth.role.label),
                const Divider(height: 1),
                ActionTile(
                  icon: Icons.logout_rounded,
                  color: Theme.of(context).colorScheme.error,
                  title: 'Log out',
                  subtitle: 'Sign out of TravelMate on this device.',
                  // The route guard then returns to the Welcome screen
                  onTap: auth.signOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}