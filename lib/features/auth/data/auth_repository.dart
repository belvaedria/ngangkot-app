import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import 'auth_local_storage.dart';
import 'models/auth_user.dart';

class AuthException implements Exception {
  const AuthException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class AuthSession {
  const AuthSession({required this.token, required this.user});

  final String token;
  final AuthUser user;
}

class AuthRepository {
  AuthRepository({
    required this.apiClient,
    AuthLocalStorage? localStorage,
  }) : _localStorage = localStorage ?? AuthLocalStorage();

  final ApiClient apiClient;
  final AuthLocalStorage _localStorage;

  Future<AuthSession?> loadStoredSession() async {
    final token = await _localStorage.loadToken();
    final user = await _localStorage.loadUser();
    if (token == null || user == null) return null;
    return AuthSession(token: token, user: user);
  }

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      return await _persistAuthResponse(response.data);
    } on DioException catch (error) {
      throw AuthException(
        _extractErrorMessage(error, fallback: 'Gagal masuk ke akun.'),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
      return await _persistAuthResponse(response.data);
    } on DioException catch (error) {
      throw AuthException(
        _extractErrorMessage(error, fallback: 'Gagal membuat akun baru.'),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<AuthUser> fetchMe() async {
    final token = await _localStorage.loadToken();
    if (token == null) {
      throw const AuthException('Sesi login tidak ditemukan.', statusCode: 401);
    }

    try {
      final response = await apiClient.dio.get<Map<String, dynamic>>(
        '/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = response.data?['data'];
      if (data is Map) {
        final user = AuthUser.fromJson(Map<String, dynamic>.from(data));
        await _localStorage.saveSession(token, user);
        return user;
      }
      throw const AuthException('Data pengguna tidak valid.');
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        await _localStorage.clearSession();
      }
      throw AuthException(
        _extractErrorMessage(error, fallback: 'Gagal memuat profil.'),
        statusCode: error.response?.statusCode,
      );
    }
  }

  Future<void> logout() async {
    final token = await _localStorage.loadToken();
    if (token != null) {
      try {
        await apiClient.dio.post<Map<String, dynamic>>(
          '/auth/logout',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } catch (_) {
        // Tetap bersihkan sesi lokal walau server sedang offline.
      }
    }
    await _localStorage.clearSession();
  }

  Future<AuthSession> _persistAuthResponse(Map<String, dynamic>? body) async {
    final data = body?['data'];
    if (data is! Map) {
      throw const AuthException('Respons server tidak valid.');
    }

    final map = Map<String, dynamic>.from(data);
    final token = (map['token'] ?? '').toString();
    final userMap = map['user'];
    if (token.isEmpty || userMap is! Map) {
      throw const AuthException('Data sesi tidak lengkap.');
    }

    final user = AuthUser.fromJson(Map<String, dynamic>.from(userMap));
    await _localStorage.saveSession(token, user);
    return AuthSession(token: token, user: user);
  }

  String _extractErrorMessage(
    DioException error, {
    required String fallback,
  }) {
    if ((error.response?.statusCode ?? 0) >= 500) {
      return 'Layanan akun sedang tidak tersedia. Coba lagi nanti.';
    }

    final data = error.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final messages = <String>{};
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            messages.add(value.first.toString());
          } else if (value != null) {
            messages.add(value.toString());
          }
        }
        if (messages.isNotEmpty) return messages.join('\n');
      }
      final message = data['message']?.toString();
      if (message != null && message.trim().isNotEmpty) {
        return message;
      }
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return 'Gagal terhubung ke server Laravel.';
    }

    return fallback;
  }
}
