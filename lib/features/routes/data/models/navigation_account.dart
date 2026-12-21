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
  final PlaceDetails place;

  factory SavedPlace.fromJson(Map<String, dynamic> json) => SavedPlace(
    json['id'] as int,
    PlaceDetails.fromJson({...json, 'formatted_address': json['address']}),
  );

  bool matches(PlaceDetails other) =>
      place.lat.toStringAsFixed(7) == other.lat.toStringAsFixed(7) &&
      place.lng.toStringAsFixed(7) == other.lng.toStringAsFixed(7);
}
