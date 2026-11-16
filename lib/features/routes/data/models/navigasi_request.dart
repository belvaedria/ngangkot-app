class NavigasiRequest {
  final double latAsal;
  final double lngAsal;
  final double latTujuan;
  final double lngTujuan;
  final String? namaAsal;
  final String? namaTujuan;

  const NavigasiRequest({
    required this.latAsal,
    required this.lngAsal,
    required this.latTujuan,
    required this.lngTujuan,
    this.namaAsal,
    this.namaTujuan,
  });

  Map<String, dynamic> toJson() {
    return {
      'lat_asal': latAsal,
      'lng_asal': lngAsal,
      'lat_tujuan': latTujuan,
      'lng_tujuan': lngTujuan,
      if (namaAsal != null) 'nama_asal': namaAsal,
      if (namaTujuan != null) 'nama_tujuan': namaTujuan,
    };
  }
}