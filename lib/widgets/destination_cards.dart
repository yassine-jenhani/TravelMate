import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../models/destination.dart';
import 'destination_image.dart';
import 'favorite_button.dart';

String priceLabel(Destination d) => '\$${d.estimatedCost.toStringAsFixed(0)}';

class RatingChip extends StatelessWidget {
  const RatingChip({super.key, required this.destination});
  final Destination destination;

  @override
  Widget build(BuildContext context) {
    final d = destination;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 16, color: AppColors.accent),
          const SizedBox(width: 4),
          Text(
            d.reviewCount == 0
                ? 'New'
                : '${d.rating.toStringAsFixed(1)} (${d.reviewCount})',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Large card for the "Featured" carousel (260 x 340).
class FeaturedDestinationCard extends StatelessWidget {
  const FeaturedDestinationCard({
    super.key,
    required this.destination,
    required this.heroTag,
    required this.onTap,
  });

  final Destination destination;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = destination;

    return SizedBox(
      width: 260,
      height: 340,
      child: Material(
        elevation: 2,
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: heroTag,
              child: DestinationImage(url: d.imageUrl, radius: 0),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.78),
                  ],
                  stops: const [0.4, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          size: 16, color: Colors.white70),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          d.country,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    d.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RatingChip(destination: d),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('from',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          Text(
                            priceLabel(d),
                            style: const TextStyle(
                              color: AppColors.accent,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Tap area over the image (ripple stays visible)
            Material(
              type: MaterialType.transparency,
              child: InkWell(onTap: onTap),
            ),
            // The heart goes AFTER the tap area, so it receives its own taps
            PositionedDirectional(
              top: 8,
              end: 8,
              child: FavoriteButton(destinationId: d.id, overlay: true),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal card for the "Popular", "More to discover", Explore and
/// Favorites lists.
class DestinationListTile extends StatelessWidget {
  const DestinationListTile({
    super.key,
    required this.destination,
    required this.heroTag,
    required this.onTap,
    this.undoOnRemove = false,
  });

  final Destination destination;
  final String heroTag;
  final VoidCallback onTap;

  /// Passed to the heart: show "Undo" after removing a favorite.
  final bool undoOnRemove;

  @override
  Widget build(BuildContext context) {
    final d = destination;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 4, 12),
          child: Row(
            children: [
              Hero(
                tag: heroTag,
                child: DestinationImage(
                    url: d.imageUrl, width: 84, height: 84, radius: 12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14, color: AppColors.primary),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            d.country,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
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
                    Text(
                      d.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'from ${priceLabel(d)}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              FavoriteButton(destinationId: d.id, undoOnRemove: undoOnRemove),
            ],
          ),
        ),
      ),
    );
  }
}