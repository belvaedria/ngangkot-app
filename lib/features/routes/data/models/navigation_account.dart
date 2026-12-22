import 'navigasi_request.dart';
import 'place_prediction.dart';

class SearchEntry {
  const SearchEntry(this.route, this.createdAt);

  final NavigasiRequest route;
  final DateTime createdAt;

  factory SearchEntry.fromJson(Map<String, dynamic> json) => SearchEntry(
    NavigasiRequest(
      namaAsal: json['nama_asal'] as String,
      namaTujuan: json['nama_tujuan'] as String,
      latAsal: (json['lat_asal'] as num).toDouble(),
      lngAsal: (json['lng_asal'] as num).toDouble(),
      latTujuan: (json['lat_tujuan'] as num).toDouble(),
      lngTujuan: (json['lng_tujuan'] as num).toDouble(),
    ),
    DateTime.parse(json['created_at'] as String).toLocal(),
  );
}

typedef SearchPage = ({List<SearchEntry> entries, int? nextBefore});

class SavedPlace {
  const SavedPlace(this.id, this.place);

  final int id;
  final PlaceSelection place;

  factory SavedPlace.fromJson(Map<String, dynamic> json) {
    final address = json['address'] as String;
    final place = json['lat'] == null && json['lng'] == null
        ? PlaceById(
            placeId: json['place_id'] as String,
            name: json['name'] as String,
            formattedAddress: address,
          )
        : PlaceDetails.fromJson({...json, 'formatted_address': address});
    return SavedPlace(json['id'] as int, place);
  }

  bool matches(PlaceSelection other) {
    if (place.placeId != null && place.placeId == other.placeId) return true;
    final stored = place;
    return stored is PlaceDetails &&
        other is PlaceDetails &&
        stored.lat.toStringAsFixed(7) == other.lat.toStringAsFixed(7) &&
        stored.lng.toStringAsFixed(7) == other.lng.toStringAsFixed(7);
  }
}
