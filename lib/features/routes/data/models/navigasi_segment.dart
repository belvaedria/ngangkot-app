class NavigasiPoint {
  final double lat;
  final double lng;
  final String name;

  const NavigasiPoint({
    required this.lat,
    required this.lng,
    required this.name,
  });

  factory NavigasiPoint.fromJson(Map<String, dynamic> json) {
    return NavigasiPoint(
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
      name: json['name']?.toString() ?? '',
    );
  }
}

class NavigasiSegment {
  final String type;
  final int? trayekId;
  final String? trayekName;
  final String? trayekColor;
  final NavigasiPoint from;
  final NavigasiPoint to;
  final int distanceM;
  final int durationMin;
  final int? fare;
  final String? fareLabel;
  final String instruction;
  final Map<String, dynamic>? geojsonFeature;

  const NavigasiSegment({
    required this.type,
    this.trayekId,
    this.trayekName,
    this.trayekColor,
    required this.from,
    required this.to,
    required this.distanceM,
    required this.durationMin,
    this.fare,
    this.fareLabel,
    required this.instruction,
    this.geojsonFeature,
  });

  bool get isWalking => type == 'walk';
  bool get isAngkot => type == 'angkot';

  factory NavigasiSegment.fromJson(Map<String, dynamic> json) {
    final feature = json['geojson_feature'];

    return NavigasiSegment(
      type: json['type']?.toString() ?? '',
      trayekId: (json['trayek_id'] as num?)?.toInt(),
      trayekName: json['trayek_name']?.toString(),
      trayekColor: json['trayek_color']?.toString(),
      from: NavigasiPoint.fromJson(
        Map<String, dynamic>.from(json['from'] as Map),
      ),
      to: NavigasiPoint.fromJson(
        Map<String, dynamic>.from(json['to'] as Map),
      ),
      distanceM: (json['distance_m'] as num?)?.toInt() ?? 0,
      durationMin: (json['duration_min'] as num?)?.toInt() ?? 0,
      fare: (json['fare'] as num?)?.toInt(),
      fareLabel: json['fare_label']?.toString(),
      instruction: json['instruction']?.toString() ?? '',
      geojsonFeature: feature is Map
          ? Map<String, dynamic>.from(feature)
          : null,
    );
  }
}