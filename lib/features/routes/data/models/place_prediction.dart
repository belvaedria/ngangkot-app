class PlacePrediction {
  final String placeId;
  final String mainText;
  final String secondaryText;
  final String description;

  const PlacePrediction({
    required this.placeId,
    required this.mainText,
    required this.secondaryText,
    required this.description,
  });

  PlaceById get selection {
    final address = description.trim().isNotEmpty
        ? description.trim()
        : secondaryText.trim();
    return PlaceById(
      placeId: placeId,
      name: mainText.trim().isEmpty ? address : mainText.trim(),
      formattedAddress: address.isEmpty ? mainText.trim() : address,
    );
  }

  factory PlacePrediction.fromJson(Map<String, dynamic> json) {
    final structured = json['structured_formatting'];
    final main =
        json['name']?.toString() ??
        json['main_text']?.toString() ??
        (structured is Map ? structured['main_text']?.toString() : null) ??
        json['description']?.toString() ??
        json['address']?.toString() ??
        '';
    final secondary =
        json['address']?.toString() ??
        json['secondary_text']?.toString() ??
        (structured is Map ? structured['secondary_text']?.toString() : null) ??
        '';
    final desc =
        json['address']?.toString() ??
        json['description']?.toString() ??
        (secondary.isEmpty ? main : '$main, $secondary');

    return PlacePrediction(
      placeId: json['place_id']?.toString() ?? '',
      mainText: main,
      secondaryText: secondary,
      description: desc,
    );
  }
}

sealed class PlaceSelection {
  const PlaceSelection({required this.name, required this.formattedAddress});

  final String name;
  final String formattedAddress;
  String? get placeId;
  String get displayLabel => name.isNotEmpty ? name : formattedAddress;
}

/// A Google autocomplete result can be saved before we need a map position.
class PlaceById extends PlaceSelection {
  const PlaceById({
    required super.name,
    required super.formattedAddress,
    required this.placeId,
  });

  @override
  final String placeId;
}

class PlaceDetails extends PlaceSelection {
  final double lat;
  final double lng;
  @override
  final String? placeId;

  const PlaceDetails({
    required super.name,
    required super.formattedAddress,
    required this.lat,
    required this.lng,
    this.placeId,
  });

  factory PlaceDetails.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'];
    final location = geometry is Map ? geometry['location'] : null;

    final rawLat = json['lat'] ?? (location is Map ? location['lat'] : null);
    final rawLng = json['lng'] ?? (location is Map ? location['lng'] : null);

    if (rawLat is! num || rawLng is! num) {
      throw const FormatException('Koordinat lokasi tidak valid.');
    }

    return PlaceDetails(
      placeId: json['place_id'] as String?,
      name: json['name']?.toString() ?? '',
      formattedAddress: json['formatted_address']?.toString() ?? '',
      lat: rawLat.toDouble(),
      lng: rawLng.toDouble(),
    );
  }
}
