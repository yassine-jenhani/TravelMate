import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../providers/favorites_provider.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.destinationId,
    this.overlay = false,
    this.undoOnRemove = false,
  });

  final String destinationId;

  /// White heart on a translucent circle, for use over photos.
  final bool overlay;

  /// Show an "Undo" snackbar after removing (used on the Favorites screen).
  final bool undoOnRemove;

  static const _red = Color(0xFFE53935);

  Future<void> _toggle(BuildContext context) async {
    final favorites = context.read<FavoritesProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final wasFavorite = favorites.isFavorite(destinationId);

    final ok = await favorites.toggle(destinationId);

    if (!ok) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Could not update your favorites. Please try again.'),
      ));
      return;
    }
    if (wasFavorite && undoOnRemove) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text('Removed from favorites'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => favorites.add(destinationId),
          ),
        ));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuilds only when THIS destination changes state
    final isFavorite = context.select<FavoritesProvider, bool>(
            (f) => f.isFavorite(destinationId));

    final button = IconButton(
      tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
      onPressed: () => _toggle(context),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          key: ValueKey(isFavorite),
          color: isFavorite
              ? _red
              : (overlay ? Colors.white : AppColors.textMuted),
        ),
      ),
    );

    if (!overlay) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.3),
        shape: BoxShape.circle,
      ),
      child: button,
    );
  }
}