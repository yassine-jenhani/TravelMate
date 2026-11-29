import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/staff_service.dart';
import '../../widgets/app_drawer.dart';

class ManageAdminsScreen extends StatefulWidget {
  const ManageAdminsScreen({super.key});

  @override
  State<ManageAdminsScreen> createState() => _ManageAdminsScreenState();
}

class _ManageAdminsScreenState extends State<ManageAdminsScreen> {
  final _service = StaffService();
  late Stream<List<UserModel>> _admins = _service.watchAdmins();

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final result = await Navigator.pushNamed<Object?>(
        context, AppRoutes.adminAdminsNew);
    if (!mounted || result == null) return;
    _snack(switch (result) {
      'restored' =>
      'Admin restored. They will receive an email to set a password.',
      'email-failed' =>
      'Admin saved, but the password email could not be sent. '
          'Open the admin and use "Send password email".',
      _ => 'Admin created. They will receive an email to set their password.',
    });
  }

  void _openDetails(UserModel admin) {
    Navigator.pushNamed(
      context,
      AppRoutes.adminAdminDetails,
      arguments: admin.uid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard (next step) will also block this page.
    if (!auth.role.canManageAdmins) {
      return Scaffold(
        appBar: AppBar(title: const Text('Manage admins')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Manage admins')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Button above the table
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text(
                'Add admin',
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
            stream: _admins,
            builder: (context, snap) {
              if (snap.hasError) {
                return _MessageState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Could not load the admins.',
                  actionLabel: 'Retry',
                  onAction: () =>
                      setState(() => _admins = _service.watchAdmins()),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final admins = snap.data!;
              if (admins.isEmpty) {
                return const _MessageState(
                  icon: Icons.admin_panel_settings_outlined,
                  message:
                  'No admins yet.\nTap "Add admin" to create the first one.',
                );
              }
              return _AdminsTable(admins: admins, onOpen: _openDetails);
            },
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

const double _detailsColumnWidth = 104;

class _AdminsTable extends StatelessWidget {
  const _AdminsTable({required this.admins, required this.onOpen});

  final List<UserModel> admins;
  final void Function(UserModel admin) onOpen;

  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w800,
      color: AppColors.textMuted,
      letterSpacing: 0.3,
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header row
          Container(
            color: AppColors.primary.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(
              children: [
                Expanded(child: Text('Name', style: headerStyle)),
                SizedBox(
                  width: _detailsColumnWidth,
                  child: Text('Details',
                      textAlign: TextAlign.center, style: headerStyle),
                ),
              ],
            ),
          ),
          // Data rows
          for (var i = 0; i < admins.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _AdminRow(admin: admins[i], onOpen: () => onOpen(admins[i])),
          ],
        ],
      ),
    );
  }
}

class _AdminRow extends StatelessWidget {
  const _AdminRow({required this.admin, required this.onOpen});

  final UserModel admin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final active = admin.isActive;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              admin.name.isEmpty ? admin.email : admin.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                // A deactivated admin is shown in grey
                color: active ? AppColors.textDark : Colors.grey,
              ),
            ),
          ),
          SizedBox(
            width: _detailsColumnWidth,
            child: FilledButton.tonal(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppColors.primary,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              ),
              child: const Text('Details'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 64, color: AppColors.primary.withValues(alpha: 0.6)),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}