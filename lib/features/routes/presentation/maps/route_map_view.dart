import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../data/models/trayek_model.dart';
import '../../data/models/route_geometry_parser.dart';

class RouteMapView extends StatefulWidget {
  final TrayekModel trayek;

  const RouteMapView({
    super.key,
    required this.trayek,
  });

  @override
  State<RouteMapView> createState() => _RouteMapViewState();
}

class _RouteMapViewState extends State<RouteMapView> {
  GoogleMapController? _mapController;

  late List<LatLng> _coordinates;
  final _api = ApiClient();
  Timer? _trackingTimer;
  bool _fetching = false;
  Set<Marker> _liveMarkers = {};
  DateTime? _lastSuccess;
  final Map<int, BitmapDescriptor> _vehicleIcons = {};

  Color get _routeColor => Color(0xFF000000 | (int.tryParse(
    widget.trayek.warnaAngkot.replaceFirst('#', ''), radix: 16,
  ) ?? 0x2563EB));

  Future<BitmapDescriptor> _vehicleIcon(Color color) async {
    final key = color.value;
    final cached = _vehicleIcons[key];
    if (cached != null) return cached;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(2);
    canvas.drawCircle(const Offset(18, 18), 17, Paint()..color = Colors.white);
    canvas.drawCircle(const Offset(18, 18), 15, Paint()..color = color);
    final white = Paint()..color = Colors.white;
    final ink = Paint()..color = color;
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(9, 8, 18, 18), const Radius.circular(4)), white);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(11, 11, 14, 7), const Radius.circular(1)), ink);
    canvas.drawCircle(const Offset(13, 22), 1.5, ink);
    canvas.drawCircle(const Offset(23, 22), 1.5, ink);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(10, 24, 4, 5), const Radius.circular(1)), white);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(22, 24, 4, 5), const Radius.circular(1)), white);
    final picture = recorder.endRecording();
    final image = await picture.toImage(72, 72);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    final icon = BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: 36, height: 36);
    _vehicleIcons[key] = icon;
    return icon;
  }

  String _lastUpdate(dynamic value) {
    final parsed = DateTime.tryParse('$value');
    if (parsed == null) return 'Waktu pembaruan tidak tersedia';
    final wib = parsed.toUtc().add(const Duration(hours: 7));
    return 'Live • ${wib.hour.toString().padLeft(2, '0')}:${wib.minute.toString().padLeft(2, '0')} WIB';
  }

  @override
  void initState() {
    super.initState();
    _parseCoordinates();
    _fetchAngkot();
    _trackingTimer = Timer.periodic(
      const Duration(seconds: 5), (_) => _fetchAngkot(),
    );
  }

  Future<void> _fetchAngkot() async {
    if (_fetching || !mounted) return;
    _fetching = true;
    final kode = widget.trayek.kodeTrayek;
    try {
      final response = await _api.dio.get('/trayek/${Uri.encodeComponent(kode)}/angkot-aktif');
      final markers = <Marker>{};
      final icon = await _vehicleIcon(_routeColor);
      final number = kode.length >= 2 ? kode.substring(kode.length - 2) : kode;
      for (final item in response.data as List) {
        final lat = double.tryParse('${item['lat_sekarang']}');
        final lng = double.tryParse('${item['lng_sekarang']}');
        if (lat == null || lng == null || !lat.isFinite || !lng.isFinite || lat.abs() > 90 || lng.abs() > 180) continue;
        markers.add(Marker(
          markerId: MarkerId('angkot-${item['id']}'),
          position: LatLng(lat, lng),
          icon: icon,
          anchor: const Offset(0.5, 0.5),
          infoWindow: InfoWindow(title: '$number • ${item['plat_nomor']}', snippet: _lastUpdate(item['updated_at'])),
        ));
      }
      if (!mounted || kode != widget.trayek.kodeTrayek) return;
      setState(() { _liveMarkers = markers; _lastSuccess = DateTime.now(); });
    } catch (e) {
      debugPrint('Gagal memuat angkot aktif: $e');
      if (mounted && (_lastSuccess == null || DateTime.now().difference(_lastSuccess!).inSeconds > 30)) {
        setState(() => _liveMarkers = {});
      }
    } finally {
      _fetching = false;
    }
  }

  void _parseCoordinates() {
    final points = RouteGeometryParser.parse(
      widget.trayek.ruteJson,
    );

    _coordinates = points
        .map(
          (point) => LatLng(
            point.latitude,
            point.longitude,
          ),
        )
        .toList();
  }

  @override
  void didUpdateWidget(covariant RouteMapView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.trayek.kodeTrayek !=
        widget.trayek.kodeTrayek) {
      _parseCoordinates();
      _liveMarkers = {};
      _fetchAngkot();
      _fitRoute();
    }
  }

  Future<void> _fitRoute() async {
    final controller = _mapController;

    if (controller == null || _coordinates.isEmpty) {
      return;
    }

    if (_coordinates.length == 1) {
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(_coordinates.first, 15),
      );
      return;
    }

    double minLat = _coordinates.first.latitude;
    double maxLat = minLat;
    double minLng = _coordinates.first.longitude;
    double maxLng = minLng;

    for (final point in _coordinates) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 64),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_coordinates.isEmpty) {
      return const Center(
        child: Text('Geometri rute belum tersedia.'),
      );
    }

    final firstPoint = _coordinates.first;
    final lastPoint = _coordinates.last;

    final parsedColor = int.tryParse(
      widget.trayek.warnaAngkot.replaceFirst('#', ''),
      radix: 16,
    );

    final routeColor = Color(
      0xFF000000 | (parsedColor ?? 0x002563EB),
    );

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: firstPoint,
        zoom: 14,
      ),
      onMapCreated: (controller) {
        _mapController = controller;

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _fitRoute();
        });
      },
      polylines: {
        if (_coordinates.length >= 2)
          Polyline(
            polylineId: PolylineId(
              'trayek-${widget.trayek.kodeTrayek}',
            ),
            points: _coordinates,
            color: routeColor,
            width: 5,
          ),
      },
      markers: {
        ..._liveMarkers,
        Marker(
          markerId: MarkerId(
            'asal-${widget.trayek.kodeTrayek}',
          ),
          position: firstPoint,
          infoWindow: const InfoWindow(
            title: 'Titik awal',
          ),
        ),
        if (_coordinates.length >= 2)
          Marker(
            markerId: MarkerId(
              'tujuan-${widget.trayek.kodeTrayek}',
            ),
            position: lastPoint,
            infoWindow: const InfoWindow(
              title: 'Titik akhir',
            ),
          ),
      },
      mapToolbarEnabled: false,
      zoomControlsEnabled: false,
    );
  }

  @override
  void dispose() {
    _trackingTimer?.cancel();
    _api.dio.close(force: true);
    _mapController?.dispose();
    super.dispose();
  }
}