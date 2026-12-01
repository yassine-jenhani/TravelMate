import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../providers/auth_provider.dart';
import '../../services/destination_service.dart';
import '../../services/staff_service.dart';
import '../../widgets/destination_image.dart';
import '../../widgets/staff_widgets.dart';

class AdminDestinationDetailsScreen extends StatefulWidget {
  const AdminDestinationDetailsScreen({super.key, required this.id});

  final String id;

  @override
  State<AdminDestinationDetailsScreen> createState() =>
      _AdminDestinationDetailsScreenState();
}

class _AdminDestinationDetailsScreenState
    extends State<AdminDestinationDetailsScreen> {
  final _service = DestinationService();
  late final Stream<Destination?> _stream = _service.watchOne(widget.id);
  Future<String>? _providerName; // loaded once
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
    } on DestinationFailure catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSuspended(Destination d) async {
    final suspending = !d.isSuspended;
    final ok = await _confirm(
      title: suspending ? 'Suspend destination?' : 'Lift the suspension?',
      message: suspending
          ? 'Travelers will no longer see "${d.name}", even if the provider keeps it published. The provider will see that it was suspended.'
          : '"${d.name}" will be visible to travelers again if the provider has it published.',
      confirmLabel: suspending ? 'Suspend' : 'Lift suspension',
      destructive: suspending,
    );
    if (!ok || !mounted) return;
    await _run(
          () => _service.setSuspended(d.id, suspending),
      success: suspending ? 'Destination suspended.' : 'Suspension lifted.',
    );
  }

  Future<void> _delete(Destination d) async {
    final ok = await _confirm(
      title: 'Delete destination?',
      message:
      '"${d.name}" will be removed from every list and hidden from travelers. '
          'It is disabled, not erased.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.softDelete(d.id);
      if (!mounted) return;
      _snack('Destination deleted.'); // stays visible on the list screen
      Navigator.pop(context);
    } on DestinationFailure catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _snack(e.message);
      }
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    final loc = MaterialLocalizations.of(context);
    return '${loc.formatMediumDate(date)} · '
        '${loc.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard also blocks this page.
    if (!auth.role.canModerateDestinations) {
      return Scaffold(
        appBar: AppBar(title: const Text('Destination')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Destination details')),
      body: StreamBuilder<Destination?>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: MessageState(
                icon: Icons.cloud_off_rounded,
                message: 'Could not load this destination.',
              ),
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = snap.data;
          if (d == null || d.isDeleted) {
            return const Center(
              child: MessageState(
                icon: Icons.location_off_outlined,
                message: 'This destination no longer exists.',
              ),
            );
          }

          _providerName ??= StaffService().fetchName(d.providerId);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              DestinationImage(
                url: d.imageUrl,
                width: double.infinity,
                height: 220,
                radius: 20,
              ),
              const SizedBox(height: 16),
              Text(
                d.name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(d.country,
                      style: const TextStyle(color: AppColors.textMuted)),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusPill(
                    active: d.isActive,
                    activeLabel: 'Published',
                    inactiveLabel: 'Hidden by provider',
                  ),
                  if (d.isSuspended)
                    const _Tag('Suspended', Color(0xFFB3261E), Color(0xFFFCE4E2)),
                  if (d.isFeatured)
                    const _Tag('Featured', Color(0xFF8A3B00), Color(0xFFFFE6D5)),
                  if (d.isPopular)
                    const _Tag('Popular', Color(0xFF1F4E8C), Color(0xFFE3ECFA)),
                ],
              ),
              const SizedBox(height: 16),

              // ---------- Information ----------
              InfoCard(
                title: 'Information',
                child: Column(
                  children: [
                    InfoRow('Category', DestinationCategory.labelOf(d.category)),
                    InfoRow('Estimated cost',
                        'From \$${d.estimatedCost.toStringAsFixed(0)} per person'),
                    InfoRow('Description', d.description),
                    InfoRow('Coordinates', '${d.latitude}, ${d.longitude}'),
                    InfoRow(
                      'Rating',
                      d.reviewCount == 0
                          ? 'No reviews yet'
                          : '${d.rating.toStringAsFixed(1)} (${d.reviewCount})',
                    ),
                    FutureBuilder<String>(
                      future: _providerName,
                      builder: (_, name) =>
                          InfoRow('Provider', name.data ?? '…'),
                    ),
                    InfoRow('Created', _formatDate(d.createdAt)),
                    InfoRow('Last updated', _formatDate(d.updatedAt)),
                    InfoRow('ID', d.id),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ---------- Moderation ----------
              InfoCard(
                title: 'Moderation',
                child: Column(
                  children: [
                    if (_busy) const LinearProgressIndicator(minHeight: 2),
                    SwitchListTile(
                      value: d.isFeatured,
                      onChanged: _busy
                          ? null
                          : (v) => _run(
                            () => _service.setFeatured(d.id, v),
                        success: v
                            ? 'Added to featured.'
                            : 'Removed from featured.',
                      ),
                      title: const Text('Featured on Home',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text(
                        'Shown first to travelers. Only visible destinations appear.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      value: d.isPopular,
                      onChanged: _busy
                          ? null
                          : (v) => _run(
                            () => _service.setPopular(d.id, v),
                        success: v
                            ? 'Marked as popular.'
                            : 'Removed from popular.',
                      ),
                      title: const Text('Popular',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: const Text(
                        'Listed in the "Popular destinations" section.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const Divider(height: 1),
                    ActionTile(
                      icon: d.isSuspended
                          ? Icons.check_circle_outline_rounded
                          : Icons.block_rounded,
                      color: d.isSuspended ? AppColors.primary : AppColors.accent,
                      title: d.isSuspended ? 'Lift suspension' : 'Suspend',
                      subtitle: d.isSuspended
                          ? 'Let travelers see it again.'
                          : 'Hide it from travelers, even if published. Reversible.',
                      onTap: _busy ? null : () => _toggleSuspended(d),
                    ),
                    const Divider(height: 1),
                    ActionTile(
                      icon: Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                      title: 'Delete',
                      subtitle: 'Remove it from every list and hide it.',
                      onTap: _busy ? null : () => _delete(d),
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

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.color, this.background);

  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}