/// Arguments for opening a destination from a card.
/// [heroTag] makes the image fly from the card to the details page.
class DestinationRouteArgs {
  const DestinationRouteArgs({required this.id, required this.heroTag});

  final String id;
  final String heroTag;
}