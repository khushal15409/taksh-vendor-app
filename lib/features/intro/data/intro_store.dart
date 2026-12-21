import 'package:shared_preferences/shared_preferences.dart';

/// Remembers, on this phone, that the intro slides have been seen, so they appear on the first
/// launch after installing only. (Uninstalling the app clears it, so a reinstall shows them again.)
class IntroStore {
  IntroStore(this._prefs);

  static const _key = 'intro_seen';
  final SharedPreferences _prefs;

  /// Read synchronously by the router guard.
  bool get seen => _prefs.getBool(_key) ?? false;

  Future<void> markSeen() => _prefs.setBool(_key, true);
}
