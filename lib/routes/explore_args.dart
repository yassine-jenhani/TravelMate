/// Optional arguments when opening Explore from another screen.
class ExploreArgs {
  const ExploreArgs({
    this.category,
    this.focusSearch = false,
    this.openFilters = false,
  });

  /// DestinationCategory.value to preselect, or null for all.
  final String? category;
  final bool focusSearch;
  final bool openFilters;
}