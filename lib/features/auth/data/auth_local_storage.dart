import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_config.dart';
import 'models/auth_user.dart';

class AuthLocalStorage {
  AuthLocalStorage({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  static final tokenKey = 'ngangkot_auth_token:${ApiConfig.baseUrl}';
  static final userKey = 'ngangkot_auth_user:${ApiConfig.baseUrl}';

  Future<SharedPreferences?> _safePrefs() async {
    try {
      return await _prefsProvider();
    } catch (_) {
      return null;
    }
  }

  Future<String?> loadToken() async {
    final prefs = await _safePrefs();
    final token = prefs?.getString(tokenKey);
    if (token == null || token.trim().isEmpty) return null;
    return token;
  }

  Future<AuthUser?> loadUser() async {
    final prefs = await _safePrefs();
    final raw = prefs?.getString(userKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return AuthUser.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<void> saveSession(String token, AuthUser user) async {
    final prefs = await _safePrefs();
    if (prefs == null) return;
    await prefs.setString(tokenKey, token);
    await prefs.setString(userKey, jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    final prefs = await _safePrefs();
    if (prefs == null) return;
    await prefs.remove(tokenKey);
    await prefs.remove(userKey);
  }
}
