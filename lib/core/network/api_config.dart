import 'package:flutter/foundation.dart';

/// Both apps use HTTPS on devices. Only local Flutter Web development
/// uses artisan serve automatically. Never retry credentials on another host.
abstract final class ApiConfig {
  static const production = 'https://ngangkot.sikc.my.id/api';
  static final String baseUrl = resolve(
    debug: kDebugMode,
    localWeb:
        kIsWeb &&
        const {'localhost', '127.0.0.1', '::1'}.contains(Uri.base.host),
    override: const String.fromEnvironment('API_BASE_URL'),
  );

  static String resolve({
    required bool debug,
    required bool localWeb,
    String override = '',
  }) {
    final value = override.trim();
    if (value.isEmpty) {
      return debug && localWeb ? 'http://127.0.0.1:8000/api' : production;
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !(uri.isScheme('https') || (debug && uri.isScheme('http')))) {
      throw ArgumentError(
        'API_BASE_URL harus berupa URL valid. Rilis wajib HTTPS.',
      );
    }
    final base = value.replaceFirst(RegExp(r'/+$'), '');
    return base.endsWith('/api') ? base : '$base/api';
  }
}
