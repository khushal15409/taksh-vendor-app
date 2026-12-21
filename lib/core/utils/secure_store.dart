import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage for the sign-in token and the cached session.
abstract class SecureStore {
  Future<void> saveToken(String token);
  Future<String?> getToken();
  Future<void> clearToken();

  /// The signed-in person as JSON, so the app can open offline.
  Future<void> saveSession(String json);
  Future<String?> getSession();
  Future<void> clearSession();
}

class SecureStoreImpl implements SecureStore {
  SecureStoreImpl({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';
  static const _sessionKey = 'vendor_session';
  final FlutterSecureStorage _storage;

  // Every API call reads the token and the keystore is slow, so reads are kept in memory
  // (same approach as taksh_e_commerce). All writes go through this class.
  static final Map<String, Future<String?>> _memory = {};

  Future<String?> _read(String key) => _memory[key] ??= _storage.read(key: key).catchError((Object e) {
        _memory.remove(key);
        throw e;
      });

  Future<void> _write(String key, String value) async {
    _memory[key] = Future.value(value);
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      _memory.remove(key);
      rethrow;
    }
  }

  Future<void> _delete(String key) async {
    _memory[key] = Future.value(null);
    try {
      await _storage.delete(key: key);
    } catch (_) {
      _memory.remove(key);
      rethrow;
    }
  }

  @override
  Future<void> saveToken(String token) => _write(_tokenKey, token);
  @override
  Future<String?> getToken() => _read(_tokenKey);
  @override
  Future<void> clearToken() => _delete(_tokenKey);

  @override
  Future<void> saveSession(String json) => _write(_sessionKey, json);
  @override
  Future<String?> getSession() => _read(_sessionKey);
  @override
  Future<void> clearSession() => _delete(_sessionKey);
}
