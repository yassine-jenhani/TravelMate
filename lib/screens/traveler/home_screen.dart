import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../providers/auth_provider.dart';
import '../../routes/explore_args.dart';
import '../../routes/app_routes.dart';
import '../../routes/destination_route_args.dart';
import 'traveler_shell.dart';
import '../../services/destination_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/destination_cards.dart';
import '../../widgets/staff_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _service = DestinationService();
  late Stream<List<Destination>> _stream = _service.watchVisible();
  String? _category; // DestinationCategory.value, null = All

  void _openExplore({bool focusSearch = false, bool openFilters = false}) {
    final args = ExploreArgs(
      category: _category,
      focusSearch: focusSearch,
      openFilters: openFilters,
    );
    final shell = TravelerShell.maybeOf(context);
    if (shell != null) {
      shell.openExplore(args);
    } else {
      Navigator.pushNamed(context, AppRoutes.explore, arguments: args);
    }
  }

  void _seeAll() => _openExplore();

  void _openDetails(Destination d, String section) {
    Navigator.pushNamed(
      context,
      AppRoutes.destinationDetails,
      arguments: DestinationRouteArgs(
        destination: d,
        id: d.id,
        heroTag: 'destination-$section-${d.id}',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final name = (auth.user?.name ?? '').trim();
    final firstName = name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
    final photoUrl = auth.user?.photoUrl ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      drawer: const AppDrawer(),
      appBar: AppBar(
        titleSpacing: 0,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: AppColors.primary,
              child: Icon(Icons.location_on, size: 16, color: Colors.white),
            ),
            SizedBox(width: 8),
            Text('TravelMate',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.notifications),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, end: 12),
            child: GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppRoutes.profile),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                foregroundImage:
                photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                child: Text(
                  initialsOf(name),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstName.isEmpty ? 'Hello 👋' : 'Hello, $firstName 👋',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Where do you want to go next?',
                  style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          _SearchBar(onTap: _openExplore),
          _CategoryChips(
            selected: _category,
            onSelected: (c) => setState(() => _category = c),
          ),
          const SizedBox(height: 8),
          StreamBuilder<List<Destination>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return MessageState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Could not load the destinations.',
                  actionLabel: 'Retry',
                  onAction: () =>
                      setState(() => _stream = _service.watchVisible()),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return _buildSections(snap.data!);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSections(List<Destination> all) {
    if (all.isEmpty) {
      return const MessageState(
        icon: Icons.travel_explore_outlined,
        message: 'No destinations yet.\nCheck back soon!',
      );
    }

    final visible = _category == null
        ? all
        : all.where((d) => d.category == _category).toList();

    if (visible.isEmpty) {
      return MessageState(
        icon: Icons.search_off_rounded,
        message:
        'No ${DestinationCategory.labelOf(_category!).toLowerCase()} destinations yet.',
        actionLabel: 'Show all',
        onAction: () => setState(() => _category = null),
      );
    }

    final featured = visible.where((d) => d.isFeatured).toList();
    final popular = visible.where((d) => d.isPopular).toList();
    final shown = {...featured.map((d) => d.id), ...popular.map((d) => d.id)};
    final rest = visible.where((d) => !shown.contains(d.id)).toList();
    final restTitle = (featured.isEmpty && popular.isEmpty)
        ? 'Destinations'
        : 'More to discover';

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      child: Column(
        // A new key per category makes the sections fade between filters
        key: ValueKey(_category ?? 'all'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (featured.isNotEmpty) ...[
            _SectionHeader('Featured destinations', onSeeAll: _openExplore),
            SizedBox(
              height: 352,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                itemCount: featured.length,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsetsDirectional.only(end: 16),
                  child: FeaturedDestinationCard(
                    destination: featured[i],
                    heroTag: 'destination-featured-${featured[i].id}',
                    onTap: () => _openDetails(featured[i], 'featured'),
                  ),
                ),
              ),
            ),
          ],
          if (popular.isNotEmpty)
            _ListSection(
              title: 'Popular destinations',
              items: popular,
              section: 'popular',
              onOpen: _openDetails,
              onSeeAll: _openExplore,
            ),
          if (rest.isNotEmpty)
            _ListSection(
              title: restTitle,
              items: rest,
              section: 'rest',
              onOpen: _openDetails,
              onSeeAll: _openExplore,
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Material(
        color: const Color(0xFFDAEAF7),
        borderRadius: BorderRadius.circular(28),
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Row(
              children: [
                const SizedBox(width: 16),
                const Icon(Icons.search, color: AppColors.textMuted),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Search destinations or countries',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, color: AppColors.textMuted),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.tune, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
        children: [
          _Chip(
            label: 'All',
            selected: selected == null,
            onTap: () => onSelected(null),
          ),
          for (final c in DestinationCategory.values)
            _Chip(
              label: c.label,
              selected: selected == c.value,
              onTap: () => onSelected(c.value),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: selected ? AppColors.primary : Colors.black12,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              child: const Text('See all',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
        ],
      ),
    );
  }
}

class _ListSection extends StatelessWidget {
  const _ListSection({
    required this.title,
    required this.items,
    required this.section,
    required this.onOpen,
    this.onSeeAll,
  });

  final String title;
  final List<Destination> items;
  final String section;
  final void Function(Destination d, String section) onOpen;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title, onSeeAll: onSeeAll),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              for (final d in items) ...[
                DestinationListTile(
                  destination: d,
                  heroTag: 'destination-$section-${d.id}',
                  onTap: () => onOpen(d, section),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}