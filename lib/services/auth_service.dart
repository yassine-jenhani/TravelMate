import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../models/user_role.dart';

class AuthFailure implements Exception {
  final String code;
  final String message;
  const AuthFailure(this.code, this.message);

  @override
  String toString() => message;
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
      : _auth = auth ?? FirebaseAuth.instance,
        _db = firestore ?? FirebaseFirestore.instance;

  static const _webClientId = '';

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  bool _googleInitialized = false;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // ---------- Email / password ----------

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    UserCredential? cred;
    try {
      cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user!.updateDisplayName(name.trim());
      await _createUserDocument(cred.user!, name: name.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    } catch (_) {
      await cred?.user?.delete().catchError((_) {});
      rethrow;
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return;
      throw _mapError(e);
    }
  }

  // ---------- Google (google_sign_in 7.x API) ----------

  Future<void> signInWithGoogle() async {
    try {
      if (!_googleInitialized) {
        await GoogleSignIn.instance.initialize(
          serverClientId: _webClientId.isEmpty ? null : _webClientId,
        );
        _googleInitialized = true;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthFailure(
            'google-no-token', 'Google sign-in failed. Please try again.');
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final result = await _auth.signInWithCredential(credential);

      try {
        await _createUserDocument(result.user!,
            name: result.user!.displayName ?? '');
      } catch (_) {
        // Never stay signed in without a profile.
        await signOut();
        throw const AuthFailure(
            'profile', 'Could not create your profile. Please try again.');
      }
    } on GoogleSignInException catch (e) {
      // The real reason goes to the debug console.
      debugPrint('Google sign-in: ${e.code.name} - ${e.description}');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthFailure('cancelled', 'Sign-in was cancelled.');
      }
      final configIssue = e.code.name == 'clientConfigurationError' ||
          e.code.name == 'providerConfigurationError';
      throw AuthFailure(
        'google-error',
        configIssue
            ? 'Google sign-in is not set up correctly. Check the SHA fingerprints and google-services.json.'
            : 'Google sign-in failed. Please try again.',
      );
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    }
  }

  // ---------- Sign out ----------

  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Not signed in with Google: nothing to do.
    }
    await _auth.signOut();
  }

  // ---------- Profile ----------

  /// Loads users/{uid}. If the document does not exist (Google accounts, or
  /// accounts created before profiles existed), it is created as a traveler.
  Future<UserModel> fetchOrCreateProfile(User user) async {
    final ref = _db.collection('users').doc(user.uid);
    var snap = await ref.get();
    if (!snap.exists) {
      await _createUserDocument(user, name: user.displayName ?? '');
      snap = await ref.get();
    }
    return UserModel.fromFirestore(snap);
  }

  /// Updates the display name in Firestore and in Firebase Auth.
  Future<void> updateName(String name) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthFailure(
          'no-user', 'You are signed out. Please sign in again.');
    }
    final clean = name.trim();
    try {
      await _db.collection('users').doc(user.uid).update({'name': clean});
      await user.updateDisplayName(clean);
    } on FirebaseAuthException catch (e) {
      throw _mapError(e);
    } on FirebaseException {
      throw const AuthFailure(
          'profile-update', 'Could not save your changes. Please try again.');
    }
  }

  /// Live profile of the signed-in user.
  Stream<UserModel?> watchProfile(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? UserModel.fromFirestore(d) : null);

  /// The role stored in the Auth token (set by the seeder / Cloud Functions).
  /// Returns null when the account has no role claim, e.g. a normal traveler.
  Future<UserRole?> getClaimRole(User user) async {
    final result = await user.getIdTokenResult();
    final value = result.claims?['role'];
    return value is String ? UserRole.fromValue(value) : null;
  }

  /// Creates users/{uid} only the first time, so a returning Google user
  /// never overwrites saved preferences. Always created as a traveler:
  /// the Security Rules reject any other role from the client.
  Future<void> _createUserDocument(User user, {required String name}) async {
    final ref = _db.collection('users').doc(user.uid);
    final snap = await ref.get();
    if (snap.exists) return;
    await ref.set({
      'uid': user.uid,
      'name': name,
      'isActive': true,
      'email': user.email ?? '',
      'photoUrl': user.photoURL ?? '',
      'preferredLanguage': 'en',
      'themeMode': 'light',
      'role': UserRole.traveler.value,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ---------- Error mapping ----------

  AuthFailure _mapError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return AuthFailure(e.code, 'This email is already registered.');
      case 'invalid-email':
        return AuthFailure(e.code, 'The email address is not valid.');
      case 'weak-password':
        return AuthFailure(e.code, 'The password is too weak.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthFailure(e.code, 'Incorrect email or password.');
      case 'user-disabled':
        return AuthFailure(e.code, 'This account has been disabled.');
      case 'too-many-requests':
        return AuthFailure(e.code, 'Too many attempts. Please try again later.');
      case 'network-request-failed':
        return AuthFailure(
            e.code, 'Network error. Check your connection and retry.');
      default:
        return AuthFailure(e.code, 'Something went wrong. Please try again.');
    }
  }
}