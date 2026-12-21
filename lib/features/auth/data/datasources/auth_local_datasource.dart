import 'dart:convert';

import '../../../../core/utils/secure_store.dart';
import '../models/vendor_session_model.dart';

abstract class AuthLocalDataSource {
  Future<bool> hasToken();
  Future<void> saveLogin(String token, VendorSessionModel session);
  Future<void> saveSession(VendorSessionModel session);
  Future<VendorSessionModel?> getSession();
  Future<void> clear();
}

class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  const AuthLocalDataSourceImpl(this._store);
  final SecureStore _store;

  @override
  Future<bool> hasToken() async => (await _store.getToken())?.isNotEmpty ?? false;

  @override
  Future<void> saveLogin(String token, VendorSessionModel session) async {
    await _store.saveToken(token);
    await saveSession(session);
  }

  @override
  Future<void> saveSession(VendorSessionModel session) => _store.saveSession(jsonEncode(session.toJson()));

  @override
  Future<VendorSessionModel?> getSession() async {
    final raw = await _store.getSession();
    if (raw == null || raw.isEmpty) return null;
    try {
      return VendorSessionModel.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
    } catch (_) {
      return null; // a damaged cache is the same as none
    }
  }

  @override
  Future<void> clear() async {
    await _store.clearToken();
    await _store.clearSession();
  }
}
