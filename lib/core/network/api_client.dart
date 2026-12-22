import 'package:dio/dio.dart';

import 'api_config.dart';

class ApiClient {
  static String get baseUrl => ApiConfig.baseUrl;

  late final Dio dio;

  ApiClient() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Accept': 'application/json'},
      ),
    );
  }
}
