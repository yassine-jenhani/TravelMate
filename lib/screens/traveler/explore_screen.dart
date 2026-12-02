import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'traveler_shell.dart';
import '../../core/app_colors.dart';
import '../../models/destination.dart';
import '../../models/destination_category.dart';
import '../../routes/app_routes.dart';
import '../../routes/destination_route_args.dart';
import '../../routes/explore_args.dart';
import '../../services/destination_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/auth_text_field.dart';
import '../../widgets/destination_cards.dart';
import '../../widgets/staff_widgets.dart';

enum ExploreSort {
  newest('Newest'),
  priceLow('Price: low to high'),
  priceHigh('Price: high to low');

  const ExploreSort(this.label);
  final String label;
}

class _FilterResult {
  const _FilterResult({this.country, this.budget, required this.sort});
  final String? country;
  final RangeValues? budget;
  final ExploreSort sort;
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _service = DestinationService();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  StreamSubscription<List<Destination>>? _sub;

  List<Destination>? _all; // null while loading
  bool _error = false;

  String _query = '';
  String? _category; // DestinationCategory.value, null = all
  String? _country;
  RangeValues? _budget; // null = no budget filter
  ExploreSort _sort = ExploreSort.newest;

  bool _argsRead = false;
  TravelerShellState? _shell;
  bool _pendingOpenFilters = false;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Arguments given when opened as a route (outside the tab shell)
    if (!_argsRead) {
      _argsRead = true;
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is ExploreArgs) _applyArgs(args);
    }

    // Requests sent by other tabs (Home search bar, filters, "See all")
    final shell = TravelerShell.maybeOf(context);
    if (!identical(shell, _shell)) {
      _shell?.exploreRequests.removeListener(_onShellRequest);
      _shell = shell;
      _shell?.exploreRequests.addListener(_onShellRequest);
      // A request may already be waiting if this tab was just opened
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onShellRequest();
      });
    }
  }

  void _onShellRequest() {
    final request = _shell?.exploreRequests.value;
    if (request == null) return;
    _shell!.exploreRequests.value = null;
    setState(() => _applyArgs(request));
  }

  void _applyArgs(ExploreArgs args) {
    _category = DestinationCategory.tryParse(args.category)?.value;

    if (args.openFilters) {
      if (_all != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openFilters();
        });
      } else {
        _pendingOpenFilters = true; // opened as soon as the data arrives
      }
    }
    if (args.focusSearch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _shell?.exploreRequests.removeListener(_onShellRequest);
    _sub?.cancel();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _subscribe() {
    _sub?.cancel();
    _sub = _service.watchVisible().listen(
          (data) {
        if (!mounted) return;
        setState(() {
          _all = data;
          _error = false;
        });
        if (_pendingOpenFilters) {
          _pendingOpenFilters = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _openFilters();
          });
        }
      },
      onError: (_) {
        if (mounted) setState(() => _error = true);
      },
    );
  }

  void _retry() {
    setState(() {
      _all = null;
      _error = false;
    });
    _subscribe();
  }

  // ---------- Derived data ----------

  /// Distinct countries (case-insensitive), sorted.
  List<String> _countries() {
    final seen = <String, String>{};
    for (final d in _all ?? const <Destination>[]) {
      final c = d.country.trim();
      if (c.isNotEmpty) seen.putIfAbsent(c.toLowerCase(), () => c);
    }
    return seen.values.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  /// Upper bound of the budget slider: highest cost rounded up to 50.
  double _budgetMax() {
    var maxCost = 0.0;
    for (final d in _all ?? const <Destination>[]) {
      maxCost = math.max(maxCost, d.estimatedCost);
    }
    return math.max(50, (maxCost / 50).ceil() * 50).toDouble();
  }

  List<Destination> _filtered() {
    final all = _all ?? const <Destination>[];
    final q = _query.trim().toLowerCase();
    final country = _country?.trim().toLowerCase();
    final budget = _budget;

    final result = all.where((d) {
      if (q.isNotEmpty &&
          !d.name.toLowerCase().contains(q) &&
          !d.country.toLowerCase().contains(q)) {
        return false;
      }
      if (_category != null && d.category != _category) return false;
      if (country != null && d.country.trim().toLowerCase() != country) {
        return false;
      }
      if (budget != null &&
          (d.estimatedCost < budget.start || d.estimatedCost > budget.end)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case ExploreSort.newest:
        break; // the stream is already newest first
      case ExploreSort.priceLow:
        result.sort((a, b) => a.estimatedCost.compareTo(b.estimatedCost));
      case ExploreSort.priceHigh:
        result.sort((a, b) => b.estimatedCost.compareTo(a.estimatedCost));
    }
    return result;
  }

  /// Filters set in the sheet (country, budget, sort).
  int get _sheetFilterCount =>
      (_country != null ? 1 : 0) +
          (_budget != null ? 1 : 0) +
          (_sort != ExploreSort.newest ? 1 : 0);

  bool get _hasAnyFilter =>
      _query.trim().isNotEmpty || _category != null || _sheetFilterCount > 0;

  void _clearAll() {
    _searchCtrl.clear();
    setState(() {
      _query = '';
      _category = null;
      _country = null;
      _budget = null;
      _sort = ExploreSort.newest;
    });
  }

  // ---------- Actions ----------

  Future<void> _openFilters() async {
    if (_all == null) return;
    _searchFocus.unfocus();

    final result = await showModalBottomSheet<_FilterResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (_) => _FiltersSheet(
        countries: _countries(),
        budgetMax: _budgetMax(),
        country: _country,
        budget: _budget,
        sort: _sort,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _country = result.country;
      _budget = result.budget;
      _sort = result.sort;
    });
  }

  void _openDetails(Destination d) {
    Navigator.pushNamed(
      context,
      AppRoutes.destinationDetails,
      arguments: DestinationRouteArgs(
        id: d.id,
        heroTag: 'destination-explore-${d.id}',
      ),
    );
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final results = _filtered();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Explore')),
      drawer: const AppDrawer(),
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(results.length)),
          if (_error)
            SliverToBoxAdapter(
              child: MessageState(
                icon: Icons.cloud_off_rounded,
                message: 'Could not load the destinations.',
                actionLabel: 'Retry',
                onAction: _retry,
              ),
            )
          else if (_all == null)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (results.isEmpty)
              SliverToBoxAdapter(
                child: _all!.isEmpty
                    ? MessageState(
                  icon: Icons.travel_explore_outlined,
                  message: 'No destinations yet.\nCheck back soon!',
                  actionLabel: 'Explore destinations',
                  onAction: () => TravelerShell.go(context, AppRoutes.explore),
                )
                    : MessageState(
                  icon: Icons.search_off_rounded,
                  message: 'No destination matches your search.',
                  actionLabel: _hasAnyFilter ? 'Clear filters' : null,
                  onAction: _clearAll,
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                sliver: SliverList.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => DestinationListTile(
                    destination: results[i],
                    heroTag: 'destination-explore-${results[i].id}',
                    onTap: () => _openDetails(results[i]),
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildHeader(int resultCount) {
    final loaded = _all != null && !_error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
          child: TextField(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _query = v),
            decoration: AuthTextField.decoration(
              context,
              label: 'Search destinations or countries',
              icon: Icons.search,
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                tooltip: 'Clear',
                icon: const Icon(Icons.close),
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() => _query = '');
                },
              ),
            ),
          ),
        ),

        // Category chips
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
            children: [
              _CategoryChip(
                label: 'All',
                selected: _category == null,
                onTap: () => setState(() => _category = null),
              ),
              for (final c in DestinationCategory.values)
                _CategoryChip(
                  label: c.label,
                  selected: _category == c.value,
                  onTap: () => setState(() => _category = c.value),
                ),
            ],
          ),
        ),

        // Result count + Filters button
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  loaded
                      ? '$resultCount destination${resultCount == 1 ? '' : 's'}'
                      : '',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: loaded ? _openFilters : null,
                icon: Badge(
                  isLabelVisible: _sheetFilterCount > 0,
                  label: Text('$_sheetFilterCount'),
                  child: const Icon(Icons.tune, size: 20),
                ),
                label: const Text('Filters'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        ),

        // Active filters (removable)
        if (_country != null || _budget != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Wrap(
              spacing: 8,
              children: [
                if (_country != null)
                  Chip(
                    label: Text(_country!),
                    onDeleted: () => setState(() => _country = null),
                  ),
                if (_budget != null)
                  Chip(
                    label: Text(
                        '\$${_budget!.start.round()} – \$${_budget!.end.round()}'),
                    onDeleted: () => setState(() => _budget = null),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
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

// ---------------------------------------------------------------------------

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet({
    required this.countries,
    required this.budgetMax,
    required this.country,
    required this.budget,
    required this.sort,
  });

  final List<String> countries;
  final double budgetMax;
  final String? country;
  final RangeValues? budget;
  final ExploreSort sort;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late String? _country =
  widget.countries.contains(widget.country) ? widget.country : null;
  late RangeValues _range = _initialRange();
  late ExploreSort _sort = widget.sort;

  RangeValues _initialRange() {
    final b = widget.budget;
    if (b == null) return RangeValues(0, widget.budgetMax);
    return RangeValues(
      math.min(b.start, widget.budgetMax),
      math.min(b.end, widget.budgetMax),
    );
  }

  void _reset() {
    setState(() {
      _country = null;
      _range = RangeValues(0, widget.budgetMax);
      _sort = ExploreSort.newest;
    });
  }

  void _apply() {
    final isFullRange = _range.start <= 0 && _range.end >= widget.budgetMax;
    Navigator.pop(
      context,
      _FilterResult(
        country: _country,
        budget: isFullRange ? null : _range,
        sort: _sort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Filters',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                TextButton(onPressed: _reset, child: const Text('Reset')),
              ],
            ),
            const SizedBox(height: 12),

            // Country
            DropdownButtonFormField<String?>(
              value: _country,
              isExpanded: true,
              decoration: AuthTextField.decoration(
                context,
                label: 'Country',
                icon: Icons.flag_outlined,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All countries'),
                ),
                for (final c in widget.countries)
                  DropdownMenuItem<String?>(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _country = v),
            ),
            const SizedBox(height: 24),

            // Budget
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Budget per person',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                Text(
                  '\$${_range.start.round()} – \$${_range.end.round()}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            RangeSlider(
              values: _range,
              min: 0,
              max: widget.budgetMax,
              divisions: math.max(1, (widget.budgetMax / 10).round()),
              labels: RangeLabels(
                '\$${_range.start.round()}',
                '\$${_range.end.round()}',
              ),
              activeColor: AppColors.primary,
              onChanged: (v) => setState(() => _range = v),
            ),
            const SizedBox(height: 12),

            // Sort
            const Text(
              'Sort by',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in ExploreSort.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: _sort == s,
                    selectedColor: AppColors.primary.withValues(alpha: 0.18),
                    onSelected: (_) => setState(() => _sort = s),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _apply,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
                child: const Text(
                  'Apply filters',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}