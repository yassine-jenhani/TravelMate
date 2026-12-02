import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App preferences. The theme is stored on the phone (shared_preferences),
/// so it applies before login, and copied to the user's profile when signed in.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider._(this._prefs, this._themeMode);

  static const _themeKey = 'theme_mode';

  final SharedPreferences? _prefs;
  ThemeMode _themeMode;
  String? _uid;

  /// Read BEFORE the first frame, so the app never flashes the wrong theme.
  static Future<SettingsProvider> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return SettingsProvider._(prefs, _decode(prefs.getString(_themeKey)));
    } catch (e) {
      debugPrint('SettingsProvider: $e');
      return SettingsProvider._(null, ThemeMode.system);
    }
  }

  static ThemeMode _decode(String? value) => ThemeMode.values.firstWhere(
        (m) => m.name == value,
    orElse: () => ThemeMode.system,
  );

  ThemeMode get themeMode => _themeMode;

  /// Called by the ProxyProvider when the signed-in user changes.
  void updateUser(String? uid) => _uid = uid;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners(); // applied immediately

    try {
      await _prefs?.setString(_themeKey, mode.name);
    } catch (e) {
      debugPrint('SettingsProvider: $e');
    }
    await _copyToProfile(mode);
  }

  /// Best effort: the preference also lives in users/{uid}.themeMode.
  Future<void> _copyToProfile(ThemeMode mode) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'themeMode': mode.name});
    } catch (e) {
      debugPrint('SettingsProvider: profile not updated ($e)');
    }
  }
}