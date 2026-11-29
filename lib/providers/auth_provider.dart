import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../models/user_role.dart';
import '../services/auth_service.dart';

enum AuthStatus {
  /// App just started: we don't know yet whether a session exists.
  initializing,
  authenticated,
  unauthenticated,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service}) : _service = service ?? AuthService() {
    _authSub = _service.authStateChanges.listen(_onAuthChanged);
  }

  final AuthService _service;
  StreamSubscription<User?>? _authSub;
  StreamSubscription<UserModel?>? _profileSub;
  bool _disposed = false;

  AuthStatus _status = AuthStatus.initializing;
  UserModel? _profile;
  UserRole? _claimRole;
  bool _isLoading = false;
  String? _errorMessage;

  /// While a login/register action runs, that action loads the profile itself.
  /// Without this flag, the auth listener would race with the Firestore write
  /// done during registration and could create an empty profile first.
  bool _actionInProgress = false;

  // ---------- Public state ----------

  AuthStatus get status => _status;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isInitializing => _status == AuthStatus.initializing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  UserModel? get user => _profile;
  User? get firebaseUser => _service.currentUser;

  /// Sign-in providers of this account: "password", "google.com"...
  List<String> get signInProviders =>
      _service.currentUser?.providerData.map((p) => p.providerId).toList() ?? [];

  /// True when the account has an email/password login. Google-only accounts
  /// have no password to change here.
  bool get usesPassword => signInProviders.contains('password');

  /// The profile document is what the Security Rules trust, so the app does
  /// too. The token claim (set by the seeder) is only a fallback.
  UserRole get role => _profile?.role ?? _claimRole ?? UserRole.traveler;

  // ---------- Actions (each returns true on success) ----------

  /// Creates a traveler account, then signs out so the user lands on the
  /// Login screen and signs in explicitly.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final ok = await _run(() async {
      await _service.register(name: name, email: email, password: password);
      await _service.signOut();
    }, loadsProfile: false);
    if (ok) _clearSession();
    return ok;
  }

  Future<bool> updateName(String name) =>
      _run(() => _service.updateName(name));

  Future<bool> signIn({required String email, required String password}) =>
      _run(() => _service.signIn(email: email, password: password));

  Future<bool> signInWithGoogle() => _run(_service.signInWithGoogle);

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _service.sendPasswordReset(email), loadsProfile: false);

  Future<void> signOut() async {
    _stopProfileListener();
    await _service.signOut();
    // The auth listener also fires, but clearing now avoids a stale frame.
    _clearSession();
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Reloads the profile (retry button, or after editing it).
  Future<void> refreshProfile() async {
    final fbUser = _service.currentUser;
    if (fbUser == null) return;
    await _loadProfile(fbUser);
    notifyListeners();
  }

  // ---------- Internals ----------

  Future<bool> _run(
      Future<void> Function() action, {
        bool loadsProfile = true,
      }) async {
    _actionInProgress = true;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      final fbUser = _service.currentUser;
      if (loadsProfile && fbUser != null) {
        await _loadProfile(fbUser);
      }
      return true;
    } on AuthFailure catch (e) {
      // A cancelled Google dialog is not an error worth displaying.
      if (e.code != 'cancelled') _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _actionInProgress = false;
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Runs on app start (session restore) and on sign out from anywhere.
  Future<void> _onAuthChanged(User? fbUser) async {
    if (_actionInProgress) return; // the running action handles it

    if (fbUser == null) {
      _clearSession();
      notifyListeners();
      return;
    }
    await _loadProfile(fbUser);
    notifyListeners();
  }

  Future<void> _loadProfile(User fbUser) async {
    UserRole? claim;
    UserModel? profile;
    String? error;

    try {
      claim = await _service.getClaimRole(fbUser);
    } catch (_) {
      // Offline or token problem: fall back to the profile document.
    }
    try {
      profile = await _service.fetchOrCreateProfile(fbUser);
    } catch (_) {
      error = 'Could not load your profile. Check your connection.';
    }

    // The user may have signed out while we were waiting.
    if (_service.currentUser?.uid != fbUser.uid) return;

    // Deactivated or deleted accounts cannot use the app.
    if (profile != null && (!profile.isActive || profile.isDeleted)) {
      await _forceSignOut(_blockedMessage(profile));
      return;
    }

    _claimRole = claim;
    _profile = profile;
    _status = AuthStatus.authenticated;
    if (error != null) _errorMessage = error;

    if (profile != null) _listenToProfile(fbUser.uid);
  }

  /// Keeps the profile up to date, and signs the user out the moment an
  /// admin deactivates or deletes their account.
  void _listenToProfile(String uid) {
    _profileSub?.cancel();
    _profileSub = _service.watchProfile(uid).listen(
          (p) async {
        if (p == null || _service.currentUser?.uid != uid) return;

        if (!p.isActive || p.isDeleted) {
          await _forceSignOut(_blockedMessage(p));
          notifyListeners(); // the route guard then returns to Welcome
          return;
        }
        _profile = p; // role or name changes apply immediately
        notifyListeners();
      },
      onError: (_) {}, // e.g. offline: keep the last known profile
    );
  }

  Future<void> _forceSignOut(String message) async {
    _stopProfileListener();
    await _service.signOut();
    _clearSession();
    _errorMessage = message;
  }

  String _blockedMessage(UserModel p) => p.isDeleted
      ? 'This account no longer exists.'
      : 'This account has been deactivated. Please contact an administrator.';

  void _stopProfileListener() {
    _profileSub?.cancel();
    _profileSub = null;
  }

  void _clearSession() {
    _stopProfileListener();
    _profile = null;
    _claimRole = null;
    _status = AuthStatus.unauthenticated;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _authSub?.cancel();
    _profileSub?.cancel();
    super.dispose();
  }
}