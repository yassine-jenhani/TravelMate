import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/favorite.dart';
import '../services/favorites_service.dart';

/// Favorites of the signed-in traveler. It follows the session: it starts
/// listening when a traveler signs in and clears itself on sign out.
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider({FavoritesService? service})
      : _service = service ?? FavoritesService();

  final FavoritesService _service;
  StreamSubscription<List<Favorite>>? _sub;
  String? _uid;

  List<Favorite> _favorites = const [];
  Set<String> _ids = const {};
  bool _loading = false;
  bool _error = false;
  bool _disposed = false;

  bool get isLoading => _loading;
  bool get hasError => _error;

  /// Newest first.
  List<Favorite> get favorites => _favorites;
  int get count => _ids.length;

  bool isFavorite(String destinationId) => _ids.contains(destinationId);

  /// Called by the ProxyProvider whenever the auth state changes.
  /// [uid] is null when there is no signed-in traveler.
  void updateUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;

    _sub?.cancel();
    _sub = null;
    _favorites = const [];
    _ids = const {};
    _error = false;

    if (uid == null) {
      _loading = false;
      return; // no notify: this runs while the widget tree is building
    }

    _loading = true;
    _sub = _service.watch(uid).listen(
          (list) {
        _favorites = list;
        _ids = {for (final f in list) f.destinationId};
        _loading = false;
        _error = false;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('FavoritesProvider: $e');
        _loading = false;
        _error = true;
        notifyListeners();
      },
    );
  }

  void retry() {
    final uid = _uid;
    _uid = null;
    updateUser(uid);
    notifyListeners();
  }

  // ---------- Actions (return false when the write failed) ----------

  Future<bool> toggle(String destinationId) =>
      isFavorite(destinationId) ? remove(destinationId) : add(destinationId);

  Future<bool> add(String destinationId) => _write(
          () => _service.add(_uid!, destinationId));

  Future<bool> remove(String destinationId) => _write(
          () => _service.remove(_uid!, destinationId));

  Future<bool> removeMany(Iterable<String> destinationIds) => _write(() async {
    for (final id in destinationIds) {
      await _service.remove(_uid!, id);
    }
  });

  Future<bool> _write(Future<void> Function() action) async {
    if (_uid == null) return false;
    try {
      await action();
      return true;
    } catch (e) {
      debugPrint('FavoritesProvider: $e');
      return false;
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}