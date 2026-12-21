import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/navigasi_request.dart';
import '../models/navigation_account.dart';
import '../models/navigasi_response.dart';
import '../models/place_prediction.dart';

class NavigasiRepository {
  final ApiClient apiClient;

  final String? Function()? currentToken;
  final _guestHistory = <SearchEntry>[];

  NavigasiRepository({this.currentToken, required this.apiClient});

  Future<NavigasiResponse> cariRute(NavigasiRequest request) async {
    final token = currentToken?.call();
    try {
      final response = await apiClient.dio.post(
        '/navigasi/cari',
        data: request.toJson(),
        options: Options(
          headers: token == null ? null : _headers(token),
          receiveTimeout: const Duration(seconds: 90),
        ),
      );

      if (response.data is! Map) {
        throw const FormatException('Format respons navigasi tidak sesuai.');
      }

      final result = NavigasiResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );

      if (!result.success) {
        throw Exception(result.message);
      }

      if (token == null && currentToken?.call() == null) {
        _guestHistory.insert(0, SearchEntry(request, DateTime.now()));
      }
      return result;
    } on DioException catch (e) {
      final responseData = e.response?.data;

      if (responseData is Map && responseData['message'] != null) {
        throw Exception(responseData['message'].toString());
      }

      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Koneksi ke server terlalu lama. Coba lagi.');
      }

      if (e.type == DioExceptionType.connectionError) {
        throw Exception('Tidak dapat terhubung ke server.');
      }

      throw Exception('Terjadi kesalahan saat mencari rute.');
    } on FormatException {
      rethrow;
    }
  }

  Map<String, String> _headers(String token) => {
    'Authorization': 'Bearer $token',
  };

  void clearGuestHistory() => _guestHistory.clear();

  Future<SearchPage> history({int? before}) async {
    final token = currentToken?.call();
    if (token == null) {
      return (entries: List<SearchEntry>.of(_guestHistory), nextBefore: null);
    }
    final response = await apiClient.dio.get<Map<String, dynamic>>(
      '/navigasi/riwayat',
      queryParameters: {'before': ?before},
      options: Options(headers: _headers(token)),
    );
    final body = response.data!;
    return (
      entries: (body['data'] as List)
          .cast<Map<String, dynamic>>()
          .map(SearchEntry.fromJson)
          .toList(),
      nextBefore: body['next_before'] as int?,
    );
  }

  Future<List<SavedPlace>> savedPlaces(String token) async {
    final response = await apiClient.dio.get(
      '/lokasi-tersimpan',
      options: Options(headers: _headers(token)),
    );
    return (response.data['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(SavedPlace.fromJson)
        .toList();
  }

  Future<SavedPlace> savePlace(String token, PlaceSelection place) async {
    final response = await apiClient.dio.post(
      '/lokasi-tersimpan',
      options: Options(headers: _headers(token)),
      data: {
        'name': place.name,
        'address': place.formattedAddress,
        'place_id': ?place.placeId,
        if (place is PlaceDetails) ...{'lat': place.lat, 'lng': place.lng},
      },
    );
    return SavedPlace.fromJson(response.data['data']);
  }

  Future<void> deletePlace(String token, int id) async {
    await apiClient.dio.delete(
      '/lokasi-tersimpan/$id',
      options: Options(headers: _headers(token)),
    );
  }
}
