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

  static const minQueryLength = 3;
  static const searchDelay = Duration(milliseconds: 500);

  Future<List<PlacePrediction>> autocomplete(
    String query, {
    CancelToken? cancelToken,
  }) async {
    if (query.trim().length < minQueryLength) return [];
    final response = await apiClient.dio.get(
      '/places/search',
      queryParameters: {'q': query.trim()},
      cancelToken: cancelToken,
      options: Options(receiveTimeout: const Duration(seconds: 60)),
    );
    final data = response.data['data'] as List;
    return data
        .cast<Map<String, dynamic>>()
        .map(PlacePrediction.fromJson)
        .where((p) => p.placeId.isNotEmpty && p.mainText.isNotEmpty)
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

  Future<PlaceDetails> resolveSavedPlace(PlaceById place) async {
    final details = await getPlaceDetails(place.placeId);
    return PlaceDetails(
      placeId: place.placeId,
      name: place.name,
      formattedAddress: place.formattedAddress,
      lat: details.lat,
      lng: details.lng,
    );
  }

  Future<PlaceDetails> resolvePrediction(PlacePrediction prediction) async {
    final details = await getPlaceDetails(prediction.placeId);
    return PlaceDetails(
      placeId: prediction.placeId,
      name: details.name.isEmpty ? prediction.mainText : details.name,
      formattedAddress: details.formattedAddress.isEmpty
          ? prediction.secondaryText
          : details.formattedAddress,
      lat: details.lat,
      lng: details.lng,
    );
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
