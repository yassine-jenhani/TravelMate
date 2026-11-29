import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/staff_service.dart';

class AdminDetailsScreen extends StatefulWidget {
  const AdminDetailsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<AdminDetailsScreen> createState() => _AdminDetailsScreenState();
}

class _AdminDetailsScreenState extends State<AdminDetailsScreen> {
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

  Future<void> _toggleActive(UserModel admin) async {
    final deactivating = admin.isActive;
    final ok = await _confirm(
      title: deactivating ? 'Deactivate admin?' : 'Reactivate admin?',
      message: deactivating
          ? '${admin.name} will no longer be able to sign in. You can reactivate the account at any time.'
          : '${admin.name} will be able to sign in again.',
      confirmLabel: deactivating ? 'Deactivate' : 'Reactivate',
    );
    if (!ok || !mounted) return;
    await _run(
          () => _service.setActive(admin.uid, !admin.isActive),
      success: deactivating ? 'Admin deactivated.' : 'Admin reactivated.',
    );
  }

  Future<void> _resendEmail(UserModel admin) async {
    await _run(
          () => _service.resendPasswordEmail(admin.email),
      success: 'Email sent to ${admin.email}.',
    );
  }

  Future<void> _delete(UserModel admin) async {
    final ok = await _confirm(
      title: 'Delete admin?',
      message:
      '${admin.name} (${admin.email}) will be removed from the list and can no longer sign in. '
          'The account is disabled, not erased: adding the same email again restores it.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.softDelete(admin.uid);
      if (!mounted) return;
      _snack('Admin deleted.'); // stays visible on the list screen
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
    if (!auth.role.canManageAdmins) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin details')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Admin details')),
      body: StreamBuilder<UserModel?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const _CenteredMessage(
              icon: Icons.cloud_off_rounded,
              message: 'Could not load this admin.',
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final admin = snap.data;
          if (admin == null || admin.isDeleted) {
            return const _CenteredMessage(
              icon: Icons.person_off_outlined,
              message: 'This admin no longer exists.',
            );
          }

          _creatorName ??= _service.fetchName(admin.createdBy);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _HeaderCard(admin: admin),
              const SizedBox(height: 16),

              // ---------- Information ----------
              _SectionCard(
                title: 'Information',
                child: Column(
                  children: [
                    _InfoRow('Full name', admin.name.isEmpty ? '—' : admin.name),
                    _InfoRow('Email', admin.email),
                    _InfoRow('Role', admin.role.label),
                    _InfoRow('Status', admin.isActive ? 'Active' : 'Deactivated'),
                    _InfoRow('Account created', _formatDate(admin.createdAt)),
                    FutureBuilder<String>(
                      future: _creatorName,
                      builder: (_, creator) =>
                          _InfoRow('Created by', creator.data ?? '…'),
                    ),
                    _InfoRow('Language', _language(admin.preferredLanguage)),
                    _InfoRow('Theme', _theme(admin.themeMode)),
                    _InfoRow('User ID', admin.uid),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Actions ----------
              _SectionCard(
                title: 'Actions',
                child: Column(
                  children: [
                    if (_busy) const LinearProgressIndicator(minHeight: 2),
                    _ActionTile(
                      icon: admin.isActive
                          ? Icons.block_rounded
                          : Icons.check_circle_outline_rounded,
                      color: admin.isActive ? AppColors.accent : AppColors.primary,
                      title: admin.isActive ? 'Deactivate' : 'Reactivate',
                      subtitle: admin.isActive
                          ? 'Prevent this admin from signing in. Reversible.'
                          : 'Allow this admin to sign in again.',
                      onTap: _busy ? null : () => _toggleActive(admin),
                    ),
                    const Divider(height: 1),
                    _ActionTile(
                      icon: Icons.mark_email_unread_outlined,
                      color: AppColors.primary,
                      title: 'Send password email',
                      subtitle: 'Send a link to choose a new password.',
                      onTap: _busy ? null : () => _resendEmail(admin),
                    ),
                    const Divider(height: 1),
                    _ActionTile(
                      icon: Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                      title: 'Delete admin',
                      subtitle:
                      'Disable the account and remove it from the list.',
                      onTap: _busy ? null : () => _delete(admin),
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

// ---------------------------------------------------------------------------

String _initials(String name) {
  final parts =
  name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  return (parts.first[0] + (parts.length > 1 ? parts[1][0] : '')).toUpperCase();
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.admin});
  final UserModel admin;

  @override
  Widget build(BuildContext context) {
    final active = admin.isActive;
    final accent = active ? AppColors.primary : Colors.grey;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: accent.withValues(alpha: 0.15),
              foregroundImage:
              admin.photoUrl.isNotEmpty ? NetworkImage(admin.photoUrl) : null,
              child: Text(
                _initials(admin.name),
                style: TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, color: accent),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              admin.name.isEmpty ? admin.email : admin.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              admin.email,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: active ? const Color(0xFFDDF3E4) : const Color(0xFFEDEDED),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                active ? 'Active' : 'Deactivated',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: active
                      ? const Color(0xFF1B6B3A)
                      : const Color(0xFF666666),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            color: AppColors.primary.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.3,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap; // null = disabled

  @override
  Widget build(BuildContext context) {
    return ListTile(
      enabled: onTap != null,
      onTap: onTap,
      leading: Icon(icon, color: onTap == null ? Colors.grey : color),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: onTap == null ? Colors.grey : color,
        ),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: AppColors.primary.withValues(alpha: 0.6)),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}