import 'navigasi_segment.dart';

class NavigasiLocation {
  final String nama;
  final double lat;
  final double lng;

  const NavigasiLocation({
    required this.nama,
    required this.lat,
    required this.lng,
  });

  factory NavigasiLocation.fromJson(Map<String, dynamic> json) {
    return NavigasiLocation(
      nama: json['nama']?.toString() ?? '',
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }
}

class NavigasiRoute {
  final bool ok;
  final String variant;
  final String signature;
  final int totalDistanceM;
  final int totalDurationMin;
  final int totalFare;
  final String totalFareLabel;
  final List<NavigasiSegment> segments;
  final Map<String, dynamic> mapGeojson;

  const NavigasiRoute({
    required this.ok,
    required this.variant,
    required this.signature,
    required this.totalDistanceM,
    required this.totalDurationMin,
    required this.totalFare,
    required this.totalFareLabel,
    required this.segments,
    required this.mapGeojson,
  });

  factory NavigasiRoute.fromJson(Map<String, dynamic> json) {
    final rawSegments = json['segments'] as List? ?? [];
    final rawGeojson = json['map_geojson'];

    return NavigasiRoute(
      ok: json['ok'] as bool? ?? false,
      variant: json['variant']?.toString() ?? '',
      signature: json['signature']?.toString() ?? '',
      totalDistanceM:
          (json['total_distance_m'] as num?)?.toInt() ?? 0,
      totalDurationMin:
          (json['total_duration_min'] as num?)?.toInt() ?? 0,
      totalFare: (json['total_fare'] as num?)?.toInt() ?? 0,
      totalFareLabel:
          json['total_fare_label']?.toString() ?? '',
      segments: rawSegments.map((item) {
        return NavigasiSegment.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
      }).toList(),
      mapGeojson: rawGeojson is Map
          ? Map<String, dynamic>.from(rawGeojson)
          : const {},
    );
  }
}

class NavigasiResponse {
  final bool success;
  final String message;
  final NavigasiLocation asal;
  final NavigasiLocation tujuan;
  final List<NavigasiRoute> routes;

  const NavigasiResponse({
    required this.success,
    required this.message,
    required this.asal,
    required this.tujuan,
    required this.routes,
  });

  factory NavigasiResponse.fromJson(Map<String, dynamic> json) {
    final data = Map<String, dynamic>.from(json['data'] as Map);

    final rawRoutes = data['routes'] as List? ?? [];

    return NavigasiResponse(
      success: json['success'] as bool? ?? false,
      message: json['message']?.toString() ?? '',
      asal: NavigasiLocation.fromJson(
        Map<String, dynamic>.from(data['asal'] as Map),
      ),
      tujuan: NavigasiLocation.fromJson(
        Map<String, dynamic>.from(data['tujuan'] as Map),
      ),
      routes: rawRoutes.map((item) {
        return NavigasiRoute.fromJson(
          Map<String, dynamic>.from(item as Map),
        );
      }).toList(),
    );
  }
}