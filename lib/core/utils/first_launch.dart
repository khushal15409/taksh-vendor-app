import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'secure_store.dart';

const _key = 'launched_before';

/// iPhone only: iOS keeps the secure storage when an app is deleted, so a reinstalled app would still be
/// signed in as whoever used it last. The first launch after installing forgets that.
/// Android clears it by itself, so nothing happens there.
Future<void> forgetSignInOfRemovedApp(SharedPreferences prefs, SecureStore store) async {
  if (defaultTargetPlatform != TargetPlatform.iOS || (prefs.getBool(_key) ?? false)) return;
  try {
    await store.clearToken();
    await store.clearSession();
    await prefs.setBool(_key, true);
  } catch (_) {
    // The app must open all the same; tried again next time.
  }
}
