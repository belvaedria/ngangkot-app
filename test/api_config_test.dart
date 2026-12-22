import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_ngangkot/core/network/api_config.dart';

void main() {
  test('Rilis dan perangkat mengarah ke hosting, Chrome lokal ke artisan', () {
    for (final debug in [false, true]) {
      for (final localWeb in [false, true]) {
        expect(
          ApiConfig.resolve(debug: debug, localWeb: localWeb),
          debug && localWeb
              ? 'http://127.0.0.1:8000/api'
              : 'https://ngangkot.sikc.my.id/api',
        );
      }
    }
  });

  test('Override memakai satu akhiran /api dan HTTP hanya untuk debug', () {
    for (final suffix in ['', '/', '/api', '/api/']) {
      expect(
        ApiConfig.resolve(
          debug: false,
          localWeb: false,
          override: 'https://example.org$suffix',
        ),
        'https://example.org/api',
      );
    }
    const emulator = 'http://10.0.2.2:8000/api';
    expect(
      ApiConfig.resolve(debug: true, localWeb: false, override: emulator),
      emulator,
    );
    for (final invalid in [
      emulator,
      '/api',
      'https://host?key=x',
      'https://user@host',
    ]) {
      expect(
        () =>
            ApiConfig.resolve(debug: false, localWeb: false, override: invalid),
        throwsArgumentError,
      );
    }
  });
}
