import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../auth/data/auth_local_storage.dart';
import 'laporan_local_storage.dart';
import 'models/laporan_item.dart';

class LaporanException implements Exception {
  const LaporanException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PublicReportsResult {
  const PublicReportsResult({
    required this.categories,
    required this.items,
    required this.fromApi,
    this.statusNote,
  });

  final List<LaporanCategoryInfo> categories;
  final List<LaporanItem> items;
  final bool fromApi;
  final String? statusNote;
}

class OwnReportsResult {
  const OwnReportsResult({
    required this.summary,
    required this.items,
    required this.fromApi,
    this.statusNote,
  });

  final LaporanSummary summary;
  final List<LaporanItem> items;
  final bool fromApi;
  final String? statusNote;
}

class LaporanRepository {
  LaporanRepository({
    required this.apiClient,
    AuthLocalStorage? authStorage,
    LaporanLocalStorage? localStorage,
  }) : _authStorage = authStorage ?? AuthLocalStorage(),
       _localStorage = localStorage ?? LaporanLocalStorage();

  final ApiClient apiClient;
  final AuthLocalStorage _authStorage;
  final LaporanLocalStorage _localStorage;

  static const defaultPublicCategories = <LaporanCategoryInfo>[
    LaporanCategoryInfo(
      code: 'tarif',
      label: 'Tarif',
      description: 'Ongkos tidak sesuai atau tidak jelas.',
      total: 0,
    ),
    LaporanCategoryInfo(
      code: 'perilaku_pengemudi',
      label: 'Perilaku Pengemudi',
      description: 'Cara berkendara atau sikap pengemudi.',
      total: 0,
    ),
    LaporanCategoryInfo(
      code: 'waktu_ngetem',
      label: 'Waktu Ngetem',
      description: 'Waktu tunggu terlalu lama.',
      total: 0,
    ),
    LaporanCategoryInfo(
      code: 'kondisi_kendaraan',
      label: 'Kondisi Kendaraan',
      description: 'Kelayakan fisik dan kebersihan kabin angkot.',
      total: 0,
    ),
  ];

  Future<String> loadSavedTab() => _localStorage.loadLastTab();

  Future<void> saveTab(String tab) => _localStorage.saveLastTab(tab);

  Future<void> clearOwnCache() => _localStorage.clearOwnCache();

  Future<PublicReportsResult> loadCachedPublic() async {
    final cached = await _localStorage.getCachedPublicReports();
    return PublicReportsResult(
      categories: cached.categories.isNotEmpty
          ? cached.categories
          : defaultPublicCategories,
      items: cached.items,
      fromApi: false,
    );
  }

  Future<OwnReportsResult> loadCachedOwn() async {
    final cached = await _localStorage.getCachedOwnReports();
    return OwnReportsResult(
      summary: cached.summary,
      items: cached.items,
      fromApi: false,
    );
  }

  Future<PublicReportsResult> fetchPublicReports() async {
    try {
      final response = await apiClient.dio.get<Map<String, dynamic>>(
        '/laporan-publik',
      );
      final body = response.data ?? const {};
      final rawCats = body['categories'];
      final rawItems = body['data'];

      final categories = <LaporanCategoryInfo>[];
      if (rawCats is List) {
        for (final entry in rawCats.whereType<Map>()) {
          categories.add(
            LaporanCategoryInfo.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }

      final items = <LaporanItem>[];
      if (rawItems is List) {
        for (final entry in rawItems.whereType<Map>()) {
          items.add(LaporanItem.fromJson(Map<String, dynamic>.from(entry)));
        }
      }

      final resolvedCategories = categories.isNotEmpty
          ? categories
          : defaultPublicCategories;
      await _localStorage.cachePublicReports(items, resolvedCategories);

      return PublicReportsResult(
        categories: resolvedCategories,
        items: items,
        fromApi: true,
      );
    } catch (_) {
      final cached = await loadCachedPublic();
      return PublicReportsResult(
        categories: cached.categories,
        items: cached.items,
        fromApi: false,
        statusNote: 'Menampilkan laporan publik tersimpan (offline).',
      );
    }
  }

  Future<OwnReportsResult> fetchOwnReports() async {
    final token = await _authStorage.loadToken();
    if (token == null) {
      return const OwnReportsResult(
        summary: LaporanSummary(),
        items: [],
        fromApi: false,
      );
    }

    try {
      final response = await apiClient.dio.get<Map<String, dynamic>>(
        '/laporan',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final body = response.data ?? const {};
      final rawSummary = body['summary'];
      final rawItems = body['data'];

      final summary = rawSummary is Map
          ? LaporanSummary.fromJson(Map<String, dynamic>.from(rawSummary))
          : const LaporanSummary();

      final items = <LaporanItem>[];
      if (rawItems is List) {
        for (final entry in rawItems.whereType<Map>()) {
          items.add(LaporanItem.fromJson(Map<String, dynamic>.from(entry)));
        }
      }

      await _localStorage.cacheOwnReports(items, summary);

      return OwnReportsResult(
        summary: summary,
        items: items,
        fromApi: true,
      );
    } catch (_) {
      final cached = await loadCachedOwn();
      return OwnReportsResult(
        summary: cached.summary,
        items: cached.items,
        fromApi: false,
        statusNote: 'Menampilkan laporan tersimpan (offline).',
      );
    }
  }

  Future<LaporanItem> createLaporan({
    required String judul,
    required String isi,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final token = await _requireToken();
    try {
      final payload = await _buildMultipartPayload(
        judul: judul,
        isi: isi,
        photoBytes: photoBytes,
        photoName: photoName,
      );
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        '/laporan',
        data: payload,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = response.data?['data'];
      if (data is Map) {
        return LaporanItem.fromJson(Map<String, dynamic>.from(data));
      }
      throw const LaporanException('Respons server tidak valid.');
    } on DioException catch (error) {
      throw LaporanException(
        _extractMessage(error, fallback: 'Gagal mengirim laporan.'),
      );
    }
  }

  Future<LaporanItem> updateLaporan({
    required int id,
    required String judul,
    required String isi,
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    final token = await _requireToken();
    try {
      final payload = await _buildMultipartPayload(
        judul: judul,
        isi: isi,
        photoBytes: photoBytes,
        photoName: photoName,
        methodOverride: 'PUT',
      );
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        '/laporan/$id',
        data: payload,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = response.data?['data'];
      if (data is Map) {
        return LaporanItem.fromJson(Map<String, dynamic>.from(data));
      }
      throw const LaporanException('Respons server tidak valid.');
    } on DioException catch (error) {
      throw LaporanException(
        _extractMessage(error, fallback: 'Gagal memperbarui laporan.'),
      );
    }
  }

  Future<void> deleteLaporan(int id) async {
    final token = await _requireToken();
    try {
      await apiClient.dio.delete<Map<String, dynamic>>(
        '/laporan/$id',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (error) {
      throw LaporanException(
        _extractMessage(error, fallback: 'Gagal menghapus laporan.'),
      );
    }
  }

  Future<String> _requireToken() async {
    final token = await _authStorage.loadToken();
    if (token == null) {
      throw const LaporanException('Silakan masuk terlebih dahulu.');
    }
    return token;
  }

  Future<FormData> _buildMultipartPayload({
    required String judul,
    required String isi,
    Uint8List? photoBytes,
    String? photoName,
    String? methodOverride,
  }) async {
    final map = <String, dynamic>{
      'judul': judul.trim(),
      'isi': isi.trim(),
    };
    if (methodOverride != null) {
      map['_method'] = methodOverride;
    }
    if (photoBytes != null && photoName != null) {
      map['bukti_foto'] = MultipartFile.fromBytes(
        photoBytes,
        filename: photoName,
      );
    }
    return FormData.fromMap(map);
  }

  String _extractMessage(DioException error, {required String fallback}) {
    final data = error.response?.data;
    if (data is Map) {
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final list = <String>[];
        for (final val in errors.values) {
          if (val is List && val.isNotEmpty) {
            list.add(val.first.toString());
          } else if (val != null) {
            list.add(val.toString());
          }
        }
        if (list.isNotEmpty) return list.join('\n');
      }
      final msg = data['message']?.toString();
      if (msg != null && msg.trim().isNotEmpty) return msg;
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return 'Gagal terhubung ke server Laravel.';
    }
    return fallback;
  }
}
