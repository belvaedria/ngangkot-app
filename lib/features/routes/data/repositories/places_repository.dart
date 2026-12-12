import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/network/api_client.dart';
import '../models/place_prediction.dart';

/// Mengambil saran autocomplete, detail tempat, dan reverse-geocoding
/// dari Google Maps melalui endpoint proxy Laravel web app, dengan fallback
/// langsung ke Google Maps REST API pada platform non-web.
class PlacesRepository {
  PlacesRepository({
    required this.apiClient,
    Dio? googleDio,
    String? googleApiKey,
  }) : _googleDio = googleDio ??
           Dio(
             BaseOptions(
               baseUrl: 'https://maps.googleapis.com/maps/api',
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(seconds: 10),
             ),
           ),
       _googleApiKey = googleApiKey ??
           const String.fromEnvironment(
             'GOOGLE_MAPS_API_KEY',
             defaultValue: _defaultGoogleApiKey,
           );

  static const String _defaultGoogleApiKey =
      'AIzaSyCb_4dkj2OnzM2xVhRsMacfLrfdte1lAOE';

  // Titik pusat Bandung untuk memprioritaskan hasil pencarian area Bandung.
  static const String _bandungBiasLocation = '-6.917464,107.619122';
  static const int _bandungBiasRadiusM = 25000;

  final ApiClient apiClient;
  final Dio _googleDio;
  final String _googleApiKey;

  Future<List<PlacePrediction>> autocomplete(
    String query, {
    CancelToken? cancelToken,
  }) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final response = await apiClient.dio.get(
        '/places/autocomplete',
        queryParameters: {'q': trimmed},
        cancelToken: cancelToken,
      );

      final payload = response.data;
      final rawList = payload is Map
          ? (payload['predictions'] ?? payload['data'])
          : payload;

      if (rawList is! List) return const [];

      return rawList
          .whereType<Map>()
          .map((e) => PlacePrediction.fromJson(Map<String, dynamic>.from(e)))
          .where((p) => p.placeId.isNotEmpty && p.mainText.isNotEmpty)
          .toList();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) rethrow;

      final status = e.response?.statusCode;
      if (status == 404 && !kIsWeb && _googleApiKey.isNotEmpty) {
        return _autocompleteDirectGoogle(trimmed, cancelToken: cancelToken);
      }

      if (status == 404 && kIsWeb) {
        throw Exception(
          'Endpoint /api/places/autocomplete belum tersedia di backend web app.',
        );
      }

      throw Exception(_extractErrorMessage(e, 'Gagal memuat saran lokasi.'));
    }
  }

  Future<PlaceDetails> getPlaceDetails(String placeId) async {
    try {
      final response = await apiClient.dio.get(
        '/places/details',
        queryParameters: {'place_id': placeId},
      );

      final payload = response.data;
      final rawMap = payload is Map && payload['data'] is Map
          ? Map<String, dynamic>.from(payload['data'] as Map)
          : (payload is Map && payload['result'] is Map
                ? Map<String, dynamic>.from(payload['result'] as Map)
                : Map<String, dynamic>.from(payload as Map));

      return PlaceDetails.fromJson(rawMap);
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 && !kIsWeb && _googleApiKey.isNotEmpty) {
        return _placeDetailsDirectGoogle(placeId);
      }

      if (status == 404 && kIsWeb) {
        throw Exception(
          'Endpoint /api/places/details belum tersedia di backend web app.',
        );
      }

      throw Exception(_extractErrorMessage(e, 'Gagal memuat koordinat lokasi.'));
    }
  }

  Future<String?> reverseGeocode(double lat, double lng) async {
    try {
      final response = await apiClient.dio.get(
        '/places/reverse',
        queryParameters: {'lat': lat, 'lng': lng},
      );

      final payload = response.data;
      if (payload is Map) {
        final data = payload['data'] is Map ? payload['data'] as Map : payload;
        final name = data['name']?.toString() ??
            data['formatted_address']?.toString() ??
            data['address']?.toString();
        if (name != null && name.trim().isNotEmpty) {
          return name.trim();
        }
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404 && !kIsWeb && _googleApiKey.isNotEmpty) {
        return _reverseGeocodeDirectGoogle(lat, lng);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<PlacePrediction>> _autocompleteDirectGoogle(
    String query, {
    CancelToken? cancelToken,
  }) async {
    final response = await _googleDio.get(
      '/place/autocomplete/json',
      queryParameters: {
        'input': query,
        'key': _googleApiKey,
        'language': 'id',
        'components': 'country:id',
        'location': _bandungBiasLocation,
        'radius': _bandungBiasRadiusM,
      },
      cancelToken: cancelToken,
    );

    final body = response.data;
    if (body is! Map) return const [];

    final status = body['status']?.toString() ?? '';
    if (status != 'OK' && status != 'ZERO_RESULTS') {
      throw Exception(
        body['error_message']?.toString() ??
            'Google Places mengembalikan status: $status',
      );
    }

    final predictions = body['predictions'];
    if (predictions is! List) return const [];

    return predictions
        .whereType<Map>()
        .map((e) => PlacePrediction.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<PlaceDetails> _placeDetailsDirectGoogle(String placeId) async {
    final response = await _googleDio.get(
      '/place/details/json',
      queryParameters: {
        'place_id': placeId,
        'fields': 'name,formatted_address,geometry/location',
        'language': 'id',
        'key': _googleApiKey,
      },
    );

    final body = response.data;
    if (body is! Map || body['result'] is! Map) {
      throw Exception('Detail lokasi Google Maps tidak ditemukan.');
    }

    return PlaceDetails.fromJson(
      Map<String, dynamic>.from(body['result'] as Map),
    );
  }

  Future<String?> _reverseGeocodeDirectGoogle(double lat, double lng) async {
    try {
      final response = await _googleDio.get(
        '/geocode/json',
        queryParameters: {
          'latlng': '$lat,$lng',
          'language': 'id',
          'key': _googleApiKey,
        },
      );

      final body = response.data;
      if (body is! Map || body['results'] is! List) return null;

      final results = body['results'] as List;
      if (results.isEmpty || results.first is! Map) return null;

      final first = results.first as Map;
      final address = first['formatted_address']?.toString();
      if (address == null || address.isEmpty) return null;

      // Ambil bagian alamat yang ringkas (maksimal 2 segmen pertama).
      final parts = address.split(',').map((s) => s.trim()).toList();
      return parts.take(2).join(', ');
    } catch (_) {
      return null;
    }
  }

  String _extractErrorMessage(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    if (e.type == DioExceptionType.connectionError) {
      return 'Tidak dapat terhubung ke server.';
    }
    return fallback;
  }
}
