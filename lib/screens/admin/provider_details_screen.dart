import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/staff_service.dart';
import '../../widgets/staff_widgets.dart';

class ProviderDetailsScreen extends StatefulWidget {
  const ProviderDetailsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<ProviderDetailsScreen> createState() => _ProviderDetailsScreenState();
}

class _ProviderDetailsScreenState extends State<ProviderDetailsScreen> {
  final _service = StaffService();
  late final Stream<UserModel?> _stream = _service.watchUser(widget.uid);
  Future<String>? _creatorName; // loaded once
  bool _busy = false;

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error)
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }

  /// Runs an action with a busy state and a result message.
  Future<void> _run(Future<void> Function() action,
      {required String success}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _snack(success);
    } on StaffFailure catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Action failed. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleActive(UserModel provider) async {
    final deactivating = provider.isActive;
    final ok = await _confirm(
      title: deactivating ? 'Deactivate provider?' : 'Reactivate provider?',
      message: deactivating
          ? '${provider.name} will no longer be able to sign in. You can reactivate the account at any time.'
          : '${provider.name} will be able to sign in again.',
      confirmLabel: deactivating ? 'Deactivate' : 'Reactivate',
    );
    if (!ok || !mounted) return;
    await _run(
          () => _service.setActive(provider.uid, !provider.isActive),
      success: deactivating ? 'Provider deactivated.' : 'Provider reactivated.',
    );
  }

  Future<void> _resendEmail(UserModel provider) async {
    await _run(
          () => _service.resendPasswordEmail(provider.email),
      success: 'Email sent to ${provider.email}.',
    );
  }

  Future<void> _delete(UserModel provider) async {
    final ok = await _confirm(
      title: 'Delete provider?',
      message:
      '${provider.name} (${provider.email}) will be removed from the list and can no longer sign in. '
          'The account is disabled, not erased: adding the same email again restores it.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.softDelete(provider.uid);
      if (!mounted) return;
      _snack('Provider deleted.'); // stays visible on the list screen
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        _snack('Action failed. Please try again.');
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    final loc = MaterialLocalizations.of(context);
    return '${loc.formatMediumDate(date)} · '
        '${loc.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  static String _language(String code) => switch (code) {
    'fr' => 'Français',
    'en' => 'English',
    'ar' => 'العربية',
    _ => code.isEmpty ? '—' : code,
  };

  static String _theme(String mode) => switch (mode) {
    'dark' => 'Dark',
    'light' => 'Light',
    'system' => 'System',
    _ => mode.isEmpty ? '—' : mode,
  };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard (next step) will also block this page.
    if (!auth.role.canManageProviders) {
      return Scaffold(
        appBar: AppBar(title: const Text('Provider details')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Provider details')),
      body: StreamBuilder<UserModel?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: MessageState(
                icon: Icons.cloud_off_rounded,
                message: 'Could not load this provider.',
              ),
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final provider = snap.data;
          if (provider == null || provider.isDeleted) {
            return const Center(
              child: MessageState(
                icon: Icons.person_off_outlined,
                message: 'This provider no longer exists.',
              ),
            );
          }

          _creatorName ??= _service.fetchName(provider.createdBy);
          final active = provider.isActive;
          final accent = active ? AppColors.primary : Colors.grey;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // ---------- Header ----------
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: accent.withValues(alpha: 0.15),
                        foregroundImage: provider.photoUrl.isNotEmpty
                            ? NetworkImage(provider.photoUrl)
                            : null,
                        child: Text(
                          initialsOf(provider.name),
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        provider.name.isEmpty ? provider.email : provider.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        provider.email,
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 10),
                      StatusPill(active: active),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Information ----------
              InfoCard(
                title: 'Information',
                child: Column(
                  children: [
                    InfoRow('Full name',
                        provider.name.isEmpty ? '—' : provider.name),
                    InfoRow('Email', provider.email),
                    InfoRow('Role', provider.role.label),
                    InfoRow('Status', active ? 'Active' : 'Deactivated'),
                    InfoRow('Account created', _formatDate(provider.createdAt)),
                    FutureBuilder<String>(
                      future: _creatorName,
                      builder: (_, creator) =>
                          InfoRow('Created by', creator.data ?? '…'),
                    ),
                    InfoRow('Language', _language(provider.preferredLanguage)),
                    InfoRow('Theme', _theme(provider.themeMode)),
                    InfoRow('User ID', provider.uid),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Actions ----------
              InfoCard(
                title: 'Actions',
                child: Column(
                  children: [
                    if (_busy) const LinearProgressIndicator(minHeight: 2),
                    ActionTile(
                      icon: active
                          ? Icons.block_rounded
                          : Icons.check_circle_outline_rounded,
                      color: active ? AppColors.accent : AppColors.primary,
                      title: active ? 'Deactivate' : 'Reactivate',
                      subtitle: active
                          ? 'Prevent this provider from signing in. Reversible.'
                          : 'Allow this provider to sign in again.',
                      onTap: _busy ? null : () => _toggleActive(provider),
                    ),
                    const Divider(height: 1),
                    ActionTile(
                      icon: Icons.mark_email_unread_outlined,
                      color: AppColors.primary,
                      title: 'Send password email',
                      subtitle: 'Send a link to choose a new password.',
                      onTap: _busy ? null : () => _resendEmail(provider),
                    ),
                    const Divider(height: 1),
                    ActionTile(
                      icon: Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                      title: 'Delete provider',
                      subtitle:
                      'Disable the account and remove it from the list.',
                      onTap: _busy ? null : () => _delete(provider),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}