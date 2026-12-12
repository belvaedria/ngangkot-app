import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../models/navigasi_request.dart';
import '../models/navigasi_response.dart';

class NavigasiRepository {
  final ApiClient apiClient;

  NavigasiRepository({
    required this.apiClient,
  });

  Future<NavigasiResponse> cariRute(
    NavigasiRequest request,
  ) async {
    try {
      final response = await apiClient.dio.post(
        '/navigasi/cari',
        data: request.toJson(),
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      );

      if (response.data is! Map) {
        throw const FormatException(
          'Format respons navigasi tidak sesuai.',
        );
      }

      final result = NavigasiResponse.fromJson(
        Map<String, dynamic>.from(response.data as Map),
      );

      if (!result.success) {
        throw Exception(result.message);
      }

      return result;
    } on DioException catch (e) {
      final responseData = e.response?.data;

      if (responseData is Map &&
          responseData['message'] != null) {
        throw Exception(responseData['message'].toString());
      }

      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception(
          'Koneksi ke server terlalu lama. Coba lagi.',
        );
      }

      if (e.type == DioExceptionType.connectionError) {
        throw Exception(
          'Tidak dapat terhubung ke server.',
        );
      }

      throw Exception(
        'Terjadi kesalahan saat mencari rute.',
      );
    } on FormatException {
      rethrow;
    }
  }
}