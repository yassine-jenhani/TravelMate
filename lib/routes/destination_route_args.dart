import '../models/destination.dart';

/// Arguments for opening a destination from a card.
/// [heroTag] makes the image fly from the card to the details page.
/// [destination] is shown immediately while the live version loads.
class DestinationRouteArgs {
  const DestinationRouteArgs({
    required this.id,
    required this.heroTag,
    this.destination,
  });

  final String id;
  final String heroTag;
  final Destination? destination;
}