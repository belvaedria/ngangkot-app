import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/place_prediction.dart';

class PlacesRepository {
  PlacesRepository({
    required this.apiClient,
    Dio? googleDio,
    String? googleApiKey,
  });
  final ApiClient apiClient;

  Future<List<PlacePrediction>> autocomplete(
    String query, {
    CancelToken? cancelToken,
  }) async {
    if (query.trim().length < 3) return [];
    final response = await apiClient.dio.get(
      '/places/search',
      queryParameters: {'q': query.trim()},
      cancelToken: cancelToken,
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
    final data = response.data['data'] as List;
    return data
        .map(
          (p) => PlacePrediction(
            placeId: p['place_id'] as String,
            mainText: p['name'] as String,
            secondaryText: p['address'] as String? ?? '',
            description: p['address'] as String? ?? '',
          ),
        )
        .toList();
  }

  Future<PlaceDetails> getPlaceDetails(String placeId) async {
    final response = await apiClient.dio.get(
      '/places/detail',
      queryParameters: {'place_id': placeId},
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
    final data = Map<String, dynamic>.from(response.data['data'] as Map);
    data['formatted_address'] = data['address'];
    return PlaceDetails.fromJson(data);
  }

  Future<PlaceDetails?> reverseGeocode(
    double lat,
    double lng, {
    CancelToken? cancelToken,
  }) async {
    try {
      final response = await apiClient.dio.get(
        '/places/reverse',
        queryParameters: {'lat': lat, 'lng': lng},
        cancelToken: cancelToken,
        options: Options(receiveTimeout: const Duration(seconds: 20)),
      );
      final payload = response.data;
      if (payload is Map) {
        final data = payload['data'] is Map ? payload['data'] as Map : payload;
        return PlaceDetails(
          name: data['name']?.toString() ?? '',
          formattedAddress:
              (data['formatted_address'] ?? data['address'])?.toString() ?? '',
          lat: lat,
          lng: lng,
        );
      }
    } catch (_) {}
    return null;
  }
}
