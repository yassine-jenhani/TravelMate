import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/auth_provider.dart';
import '../../utils/validators.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/staff_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _nameCtrl = TextEditingController(text: auth.user?.name ?? '');
    _emailCtrl = TextEditingController(
        text: auth.user?.email ?? auth.firebaseUser?.email ?? '');
    // Refresh the Save button while typing
    _nameCtrl.addListener(() => setState(() {}));
    // Don't show an error left over from another screen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().clearError();
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  bool _isDirty(AuthProvider auth) =>
      _nameCtrl.text.trim() != (auth.user?.name ?? '').trim();

  Future<void> _save() async {
    final auth = context.read<AuthProvider>();
    if (!_isDirty(auth) || auth.isLoading) return;

    FocusScope.of(context).unfocus();
    auth.clearError();
    if (!_formKey.currentState!.validate()) return;

    final clean = _nameCtrl.text.trim();
    final ok = await auth.updateName(clean);
    if (!mounted || !ok) return;

    _nameCtrl.text = clean; // normalize spaces
    _snack('Profile updated.');
  }

  Future<void> _changePassword() async {
    final auth = context.read<AuthProvider>();
    final email = auth.user?.email ?? auth.firebaseUser?.email ?? '';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change password'),
        content: Text(
          "We'll send a link to $email. Open it to choose a new password.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    auth.clearError();
    final sent = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (sent) _snack('Reset link sent to $email.');
    // On failure the red banner below shows the reason.
  }

  String _formatDate(DateTime? date) =>
      date == null ? '—' : MaterialLocalizations.of(context).formatMediumDate(date);

  String _signInMethod(AuthProvider auth) {
    final labels = <String>[
      if (auth.signInProviders.contains('password')) 'Email & password',
      if (auth.signInProviders.contains('google.com')) 'Google',
    ];
    return labels.isEmpty ? '—' : labels.join(' + ');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final loading = auth.isLoading;
    final error = auth.errorMessage;
    final scheme = Theme.of(context).colorScheme;

    final canSave =
        _isDirty(auth) && !loading && _nameCtrl.text.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profile')),
      drawer: const AppDrawer(),
      body: ListView(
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
                    radius: 44,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    foregroundImage: (user?.photoUrl.isNotEmpty ?? false)
                        ? NetworkImage(user!.photoUrl)
                        : null,
                    child: Text(
                      initialsOf(user?.name ?? ''),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    (user?.name.isEmpty ?? true) ? 'TravelMate user' : user!.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.email ?? '',
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      auth.role.label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          if (error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: scheme.error),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(error,
                        style: TextStyle(color: scheme.onErrorContainer)),
                  ),
                ],
              ),
            ),

          // ---------- Personal information (editable) ----------
          InfoCard(
            title: 'Personal information',
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  children: [
                    AuthTextField(
                      controller: _nameCtrl,
                      label: 'Full name',
                      icon: Icons.person_outline,
                      validator: Validators.name,
                      enabled: !loading,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.done,
                      onSubmitted: _save,
                    ),
                    const SizedBox(height: 16),
                    // Read-only: changing an email needs re-authentication
                    AuthTextField(
                      controller: _emailCtrl,
                      label: 'Email',
                      icon: Icons.mail_outline,
                      enabled: false,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: canSave ? _save : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: loading
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          'Save changes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ---------- Account ----------
          InfoCard(
            title: 'Account',
            child: Column(
              children: [
                InfoRow('Role', auth.role.label),
                InfoRow('Member since', _formatDate(user?.createdAt)),
                InfoRow('Sign-in method', _signInMethod(auth)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---------- Security ----------
          InfoCard(
            title: 'Security',
            child: auth.usesPassword
                ? ActionTile(
              icon: Icons.lock_reset_rounded,
              color: AppColors.primary,
              title: 'Change password',
              subtitle: 'We will email you a link to choose a new one.',
              onTap: loading ? null : _changePassword,
            )
                : const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'You signed in with Google, so your password is managed in your Google account.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}