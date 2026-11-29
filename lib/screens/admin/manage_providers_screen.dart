import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/staff_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/staff_widgets.dart';

class ManageProvidersScreen extends StatefulWidget {
  const ManageProvidersScreen({super.key});

  @override
  State<ManageProvidersScreen> createState() => _ManageProvidersScreenState();
}

class _ManageProvidersScreenState extends State<ManageProvidersScreen> {
  final _service = StaffService();
  late Stream<List<UserModel>> _providers = _service.watchProviders();

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final result = await Navigator.pushNamed<Object?>(
        context, AppRoutes.adminProvidersNew);
    if (!mounted || result == null) return;
    _snack(switch (result) {
      'restored' =>
      'Provider restored. They will receive an email to set a password.',
      'email-failed' =>
      'Provider saved, but the password email could not be sent. '
          'Open the provider and use "Send password email".',
      _ => 'Provider created. They will receive an email to set their password.',
    });
  }

  void _openDetails(UserModel provider) {
    Navigator.pushNamed(
      context,
      AppRoutes.adminProviderDetails,
      arguments: provider.uid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard (next step) will also block this page.
    if (!auth.role.canManageProviders) {
      return Scaffold(
        appBar: AppBar(title: const Text('Destination providers')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Destination providers')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add_business_rounded),
              label: const Text(
                'Add provider',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(28),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          StreamBuilder<List<UserModel>>(
            stream: _providers,
            builder: (context, snap) {
              if (snap.hasError) {
                return MessageState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Could not load the providers.',
                  actionLabel: 'Retry',
                  onAction: () =>
                      setState(() => _providers = _service.watchProviders()),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final providers = snap.data!;
              if (providers.isEmpty) {
                return const MessageState(
                  icon: Icons.storefront_outlined,
                  message:
                  'No providers yet.\nTap "Add provider" to create the first one.',
                );
              }
              return StaffTable(people: providers, onOpen: _openDetails);
            },
          ),
        ],
      ),
    );
  }
}