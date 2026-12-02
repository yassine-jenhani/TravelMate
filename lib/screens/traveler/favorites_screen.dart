import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../providers/favorites_provider.dart';
import '../../routes/app_routes.dart';
import '../../routes/destination_route_args.dart';
import 'traveler_shell.dart';
import '../../services/destination_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/destination_cards.dart';
import '../../widgets/staff_widgets.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _service = DestinationService();
  late Stream<List<Destination>> _stream = _service.watchVisible();

  void _openDetails(Destination d) {
    Navigator.pushNamed(
      context,
      AppRoutes.destinationDetails,
      arguments: DestinationRouteArgs(
        id: d.id,
        heroTag: 'destination-favorites-${d.id}',
        destination: d,
      ),
    );
  }

  Future<void> _removeUnavailable(
      FavoritesProvider favorites, List<String> ids) async {
    final ok = await favorites.removeMany(ids);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Removed from your favorites.'
          : 'Could not update your favorites. Please try again.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<FavoritesProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Favorites')),
      drawer: const AppDrawer(),
      body: _body(favorites),
    );
  }

  Widget _body(FavoritesProvider favorites) {
    if (favorites.hasError) {
      return ListView(
        children: [
          MessageState(
            icon: Icons.cloud_off_rounded,
            message: 'Could not load your favorites.',
            actionLabel: 'Retry',
            onAction: favorites.retry,
          ),
        ],
      );
    }
    if (favorites.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (favorites.favorites.isEmpty) {
      return ListView(
        children: [
          MessageState(
            icon: Icons.favorite_border_rounded,
            message:
            'No favorites yet.\nTap the heart on a destination to save it here.',
            actionLabel: 'Explore destinations',
            onAction: () => Navigator.pushNamed(context, AppRoutes.explore),
          ),
        ],
      );
    }

    return StreamBuilder<List<Destination>>(
      stream: _stream,
      builder: (context, snap) {
        if (snap.hasError) {
          return ListView(
            children: [
              MessageState(
                icon: Icons.cloud_off_rounded,
                message: 'Could not load the destinations.',
                actionLabel: 'Retry',
                onAction: () =>
                    setState(() => _stream = _service.watchVisible()),
              ),
            ],
          );
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final byId = {for (final d in snap.data!) d.id: d};

        // Saved destinations that travelers can still see, newest saved first
        final items = [
          for (final f in favorites.favorites)
            if (byId[f.destinationId] != null) byId[f.destinationId]!,
        ];
        // Saved ones that were hidden, suspended or deleted since
        final unavailable = [
          for (final f in favorites.favorites)
            if (!byId.containsKey(f.destinationId)) f.destinationId,
        ];

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 12),
                child: Text(
                  '${items.length} saved destination${items.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            for (final d in items) ...[
              DestinationListTile(
                destination: d,
                heroTag: 'destination-favorites-${d.id}',
                undoOnRemove: true,
                onTap: () => _openDetails(d),
              ),
              const SizedBox(height: 12),
            ],
            if (unavailable.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: AppColors.textMuted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        unavailable.length == 1
                            ? '1 saved destination is no longer available.'
                            : '${unavailable.length} saved destinations are no longer available.',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.textMuted),
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _removeUnavailable(favorites, unavailable),
                      child: const Text('Remove'),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}