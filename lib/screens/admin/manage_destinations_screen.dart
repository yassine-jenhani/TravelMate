import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/destination_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/staff_widgets.dart';

class ManageDestinationsScreen extends StatefulWidget {
  const ManageDestinationsScreen({super.key});

  @override
  State<ManageDestinationsScreen> createState() =>
      _ManageDestinationsScreenState();
}

class _ManageDestinationsScreenState extends State<ManageDestinationsScreen> {
  final _service = DestinationService();
  late Stream<List<Destination>> _stream = _service.watchAll();
  String _query = '';

  void _open(Destination d) {
    Navigator.pushNamed(
      context,
      AppRoutes.adminDestinationDetails,
      arguments: d.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard also blocks this page.
    if (!auth.role.canModerateDestinations) {
      return Scaffold(
        appBar: AppBar(title: const Text('Destinations')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Destinations')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            decoration: AuthTextField.decoration(
              context,
              label: 'Search by name or country',
              icon: Icons.search,
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<Destination>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return MessageState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Could not load the destinations.',
                  actionLabel: 'Retry',
                  onAction: () =>
                      setState(() => _stream = _service.watchAll()),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final all = snap.data!;
              if (all.isEmpty) {
                return const MessageState(
                  icon: Icons.map_outlined,
                  message:
                  'No destinations yet.\nProviders add them from their own interface.',
                );
              }
              final items = _query.isEmpty
                  ? all
                  : all
                  .where((d) =>
              d.name.toLowerCase().contains(_query) ||
                  d.country.toLowerCase().contains(_query))
                  .toList();
              if (items.isEmpty) {
                return const MessageState(
                  icon: Icons.search_off_rounded,
                  message: 'No destination matches your search.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 8),
                    child: Text(
                      '${items.length} destination${items.length == 1 ? '' : 's'}',
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                  ),
                  _DestinationsTable(items: items, onOpen: _open),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DestinationsTable extends StatelessWidget {
  const _DestinationsTable({required this.items, required this.onOpen});

  final List<Destination> items;
  final void Function(Destination d) onOpen;

  static const double _detailsWidth = 104;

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
          Container(
            color: AppColors.primary.withValues(alpha: 0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(
              children: [
                Expanded(child: Text('Name', style: headerStyle)),
                SizedBox(
                  width: _detailsWidth,
                  child: Text('Details',
                      textAlign: TextAlign.center, style: headerStyle),
                ),
              ],
            ),
          ),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            // Grey when travelers cannot see it
                            color: items[i].isVisibleToTravelers
                                ? AppColors.textDark
                                : Colors.grey,
                          ),
                        ),
                        Text(
                          items[i].country,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: _detailsWidth,
                    child: FilledButton.tonal(
                      onPressed: () => onOpen(items[i]),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        foregroundColor: AppColors.primary,
                        backgroundColor:
                        AppColors.primary.withValues(alpha: 0.12),
                      ),
                      child: const Text('Details'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}