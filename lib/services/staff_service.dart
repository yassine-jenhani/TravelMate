import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../models/user_role.dart';

class StaffFailure implements Exception {
  final String message;
  const StaffFailure(this.message);

  @override
  String toString() => message;
}

/// The account was saved, but the password email could not be sent.
class StaffEmailFailure extends StaffFailure {
  const StaffEmailFailure(super.message);
}

/// Everything about staff accounts (admins and destination providers).
class StaffService {
  StaffService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  // ---------- Read ----------

  Stream<List<UserModel>> watchAdmins() => _watchByRole(UserRole.admin);

  Stream<List<UserModel>> watchProviders() =>
      _watchByRole(UserRole.destinationProvider);

  /// Live list for one role (deleted accounts are hidden), sorted by name.
  /// Sorting happens here so no Firestore composite index is needed.
  Stream<List<UserModel>> _watchByRole(UserRole role) {
    return _db
        .collection('users')
        .where('role', isEqualTo: role.value)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map(UserModel.fromFirestore)
          .where((u) => !u.isDeleted)
          .toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  Stream<List<UserModel>> watchTravelers() => _watchByRole(UserRole.traveler);

  /// Live profile of one user (null if the document does not exist).
  Stream<UserModel?> watchUser(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((d) => d.exists ? UserModel.fromFirestore(d) : null);

  /// Display name of a user (used for "Created by"); "—" when unknown
  /// or when the rules do not allow reading that profile.
  Future<String> fetchName(String uid) async {
    if (uid.isEmpty) return '—';
    try {
      final d = await _db.collection('users').doc(uid).get();
      final name = (d.data()?['name'] as String?) ?? '';
      return name.isEmpty ? '—' : name;
    } catch (_) {
      return '—';
    }
  }

  // ---------- Status changes (admins and providers) ----------

  /// Deactivate or reactivate an account.
  Future<void> setActive(String uid, bool active) => _guard<void>(
          () => _db.collection('users').doc(uid).update({'isActive': active}));

  /// "Delete": the account is disabled and hidden, never erased.
  /// Adding the same email again restores it.
  Future<void> softDelete(String uid) =>
      _guard<void>(() => _db.collection('users').doc(uid).update({
        'isDeleted': true,
        'isActive': false,
        'deletedAt': FieldValue.serverTimestamp(),
        'deletedBy': _auth.currentUser?.uid,
      }));

  /// Sends a "choose a new password" email.
  Future<void> resendPasswordEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (_) {
      throw const StaffFailure('Could not send the email. Please try again.');
    }
  }

  // ---------- Create ----------

  /// Returns true when a previously deleted admin was restored,
  /// false when a brand new account was created.
  Future<bool> createAdmin({required String name, required String email}) =>
      _guard(() => _createStaff(role: UserRole.admin, name: name, email: email));

  /// Same for destination providers.
  Future<bool> createProvider({required String name, required String email}) =>
      _guard(() => _createStaff(
          role: UserRole.destinationProvider, name: name, email: email));

  Future<bool> _createStaff({
    required UserRole role,
    required String name,
    required String email,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();

    // 1. Was an account of THIS role already created with this email?
    //    The query is limited to one role on purpose: a plain admin is only
    //    allowed to read providers and travelers, never other admins.
    //    An email used by any other role is caught by Firebase Auth below.
    final existing = await _db
        .collection('users')
        .where('role', isEqualTo: role.value)
        .where('email', isEqualTo: cleanEmail)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      final doc = existing.docs.first;
      if (doc.data()['isDeleted'] == true) {
        // Restore a previously deleted account
        await doc.reference.update({
          'name': cleanName,
          'isDeleted': false,
          'isActive': true,
          'deletedAt': FieldValue.delete(),
          'deletedBy': FieldValue.delete(),
        });
        await _sendPasswordEmail(cleanEmail, restored: true);
        return true;
      }
      throw const StaffFailure('An account with this email already exists.');
    }

    // 2. Create the login on a second Firebase app, so the person who is
    //    creating the account stays signed in on the main one.
    final secondaryAuth = FirebaseAuth.instanceFor(app: await _secondaryApp());
    UserCredential? cred;
    try {
      cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: cleanEmail,
        password: _randomPassword(), // never shown or stored
      );
      await cred.user!.updateDisplayName(cleanName);

      // 3. Profile document, written by the admin (allowed by the rules)
      await _db.collection('users').doc(cred.user!.uid).set({
        'uid': cred.user!.uid,
        'name': cleanName,
        'email': cleanEmail,
        'photoUrl': '',
        'preferredLanguage': 'en',
        'themeMode': 'light',
        'role': role.value,
        'isActive': true,
        'isDeleted': false,
        'createdBy': _auth.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseAuthException catch (e) {
      throw StaffFailure(_authMessage(e));
    } catch (e, st) {
      debugPrint('StaffService create error: $e\n$st');
      // Never leave a login without a profile: it could later be mistaken
      // for a traveler account.
      await cred?.user?.delete().catchError((_) {});
      if (e is FirebaseException) throw StaffFailure(_firebaseMessage(e));
      throw const StaffFailure('Could not create the account. Please try again.');
    } finally {
      await secondaryAuth.signOut();
    }

    // 4. Let the new person choose their own password
    await _sendPasswordEmail(cleanEmail, restored: false);
    return false;
  }

  // ---------- Helpers ----------

  /// Turns any unexpected error into a readable StaffFailure and prints the
  /// real cause in the debug console.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on StaffFailure {
      rethrow;
    } on FirebaseException catch (e, st) {
      debugPrint('StaffService error: [${e.plugin}/${e.code}] ${e.message}\n$st');
      throw StaffFailure(_firebaseMessage(e));
    } catch (e, st) {
      debugPrint('StaffService error: $e\n$st');
      throw const StaffFailure('Could not complete the action. Please try again.');
    }
  }

  Future<void> _sendPasswordEmail(String email, {required bool restored}) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (_) {
      throw StaffEmailFailure(
        restored
            ? 'The account was restored, but the password email could not be sent. '
            'Open it and use "Send password email".'
            : 'The account was created, but the password email could not be sent. '
            'Open it and use "Send password email".',
      );
    }
  }

  Future<FirebaseApp> _secondaryApp() async {
    const name = 'staff-creator';
    for (final app in Firebase.apps) {
      if (app.name == name) return app;
    }
    return Firebase.initializeApp(name: name, options: Firebase.app().options);
  }

  String _randomPassword() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789!@#%*';
    final rnd = Random.secure();
    return List.generate(24, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already used by another account.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'network-request-failed':
        return 'Network error. Check your connection and retry.';
      default:
        return 'Could not create the account. Please try again.';
    }
  }

  String _firebaseMessage(FirebaseException e) {
    switch (e.code) {
      case 'permission-denied':
        return 'Permission denied. Check that the latest Firestore rules are published.';
      case 'unavailable':
      case 'network-request-failed':
        return 'Network error. Check your connection and retry.';
      default:
        return 'Could not complete the action (${e.plugin}/${e.code}).';
    }
  }
}