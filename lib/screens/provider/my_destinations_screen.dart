import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/destination_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/destination_image.dart';
import '../../widgets/staff_widgets.dart';

class MyDestinationsScreen extends StatefulWidget {
  const MyDestinationsScreen({super.key});

  @override
  State<MyDestinationsScreen> createState() => _MyDestinationsScreenState();
}

class _MyDestinationsScreenState extends State<MyDestinationsScreen> {
  final _service = DestinationService();
  Stream<List<Destination>>? _stream;
  String _uid = '';

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    final result = await Navigator.pushNamed<Object?>(
        context, AppRoutes.providerDestinationForm);
    if (mounted && result == 'created') _snack('Destination created.');
  }

  void _open(Destination d) {
    Navigator.pushNamed(
      context,
      AppRoutes.providerDestinationDetails,
      arguments: d.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard also blocks this page.
    if (!auth.role.canManageDestinations || auth.user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Destinations')),
        body: const Center(child: Text('Access denied')),
      );
    }

    if (_stream == null || _uid != auth.user!.uid) {
      _uid = auth.user!.uid;
      _stream = _service.watchMine(_uid);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Destinations')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add_location_alt_rounded),
              label: const Text(
                'Add destination',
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
          StreamBuilder<List<Destination>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return MessageState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Could not load your destinations.',
                  actionLabel: 'Retry',
                  onAction: () =>
                      setState(() => _stream = _service.watchMine(_uid)),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final items = snap.data!;
              if (items.isEmpty) {
                return const MessageState(
                  icon: Icons.place_outlined,
                  message:
                  'No destinations yet.\nTap "Add destination" to publish your first one.',
                );
              }
              return Column(
                children: [
                  for (final d in items) ...[
                    _DestinationCard(destination: d, onTap: () => _open(d)),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({required this.destination, required this.onTap});

  final Destination destination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = destination;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              DestinationImage(url: d.imageUrl, width: 84, height: 84),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${d.country} · ${DestinationCategory.labelOf(d.category)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 13, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'From \$${d.estimatedCost.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    StatusPill(
                      active: d.isActive,
                      activeLabel: 'Published',
                      inactiveLabel: 'Hidden',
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