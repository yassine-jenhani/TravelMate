import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/destination_service.dart';
import '../../widgets/destination_image.dart';
import '../../widgets/staff_widgets.dart';

class DestinationDetailsScreen extends StatefulWidget {
  const DestinationDetailsScreen({super.key, required this.id});

  final String id;

  @override
  State<DestinationDetailsScreen> createState() =>
      _DestinationDetailsScreenState();
}

class _DestinationDetailsScreenState extends State<DestinationDetailsScreen> {
  final _service = DestinationService();
  late final Stream<Destination?> _stream = _service.watchOne(widget.id);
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

  Future<void> _edit(Destination d) async {
    final result = await Navigator.pushNamed<Object?>(
      context,
      AppRoutes.providerDestinationForm,
      arguments: d,
    );
    if (mounted && result == 'updated') _snack('Destination updated.');
  }

  Future<void> _togglePublished(Destination d) async {
    final hiding = d.isActive;
    final ok = await _confirm(
      title: hiding ? 'Hide destination?' : 'Publish destination?',
      message: hiding
          ? 'Travelers will no longer see "${d.name}". You can publish it again at any time.'
          : 'Travelers will be able to see "${d.name}" again.',
      confirmLabel: hiding ? 'Hide' : 'Publish',
    );
    if (!ok || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.setPublished(d.id, !d.isActive);
      if (mounted) _snack(hiding ? 'Destination hidden.' : 'Destination published.');
    } on DestinationFailure catch (e) {
      if (mounted) _snack(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Destination d) async {
    final ok = await _confirm(
      title: 'Delete destination?',
      message:
      '"${d.name}" will be removed from your list and hidden from travelers. '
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
    if (!auth.role.canManageDestinations) {
      return Scaffold(
        appBar: AppBar(title: const Text('Destination')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Destination')),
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
          // Also refuses to show a destination that belongs to someone else
          if (d == null || d.isDeleted || d.providerId != auth.user?.uid) {
            return const Center(
              child: MessageState(
                icon: Icons.location_off_outlined,
                message: 'This destination no longer exists.',
              ),
            );
          }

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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  StatusPill(
                    active: d.isActive,
                    activeLabel: 'Published',
                    inactiveLabel: 'Hidden',
                  ),
                ],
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
              const SizedBox(height: 16),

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
                    InfoRow('Created', _formatDate(d.createdAt)),
                    InfoRow('Last updated', _formatDate(d.updatedAt)),
                    InfoRow('ID', d.id),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              InfoCard(
                title: 'Actions',
                child: Column(
                  children: [
                    if (_busy) const LinearProgressIndicator(minHeight: 2),
                    ActionTile(
                      icon: Icons.edit_outlined,
                      color: AppColors.primary,
                      title: 'Edit',
                      subtitle: 'Change the details of this destination.',
                      onTap: _busy ? null : () => _edit(d),
                    ),
                    const Divider(height: 1),
                    ActionTile(
                      icon: d.isActive
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: d.isActive ? AppColors.accent : AppColors.primary,
                      title: d.isActive ? 'Hide from travelers' : 'Publish',
                      subtitle: d.isActive
                          ? 'Pause it without deleting. Reversible.'
                          : 'Make it visible to travelers again.',
                      onTap: _busy ? null : () => _togglePublished(d),
                    ),
                    const Divider(height: 1),
                    ActionTile(
                      icon: Icons.delete_outline_rounded,
                      color: Theme.of(context).colorScheme.error,
                      title: 'Delete',
                      subtitle: 'Remove it from your list and hide it.',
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