
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../data/models/navigasi_request.dart';
import '../../data/models/navigasi_response.dart';
import '../bloc/navigasi_bloc.dart';
import '../bloc/navigasi_event.dart';
import '../bloc/navigasi_state.dart';

class NavigasiPage extends StatefulWidget {
  const NavigasiPage({
    super.key,
    required this.onBack,
  });

  final VoidCallback onBack;

  @override
  State<NavigasiPage> createState() => _NavigasiPageState();
}

class _NavigasiPageState extends State<NavigasiPage> {
  static const Color _blue = Color(0xFF2563EB);
  static const Color _ink = Color(0xFF102A43);
  static const LatLng _bandung = LatLng(-6.914744, 107.609810);

  GoogleMapController? _mapController;
  StreamSubscription<Position>? _positionSubscription;

  LatLng? _origin;
  LatLng? _destination;

  String _originName = 'Lokasi saat ini';
  String _destinationName = '';

  bool _loadingLocation = true;
  bool _selectingOrigin = false;
  bool _hasSearched = false;

  int _selectedRouteIndex = 0;

  NavigasiRoute? _selectedRoute;

  final TextEditingController _originController =
      TextEditingController(text: 'Lokasi saat ini');

  final TextEditingController _destinationController =
      TextEditingController();

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  @override
  void initState() {
    super.initState();
    _initializeLocation();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController?.dispose();
    _originController.dispose();
    _destinationController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  Future<void> _initializeLocation() async {
    try {
      final serviceEnabled =
          await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _showMessage('Aktifkan layanan lokasi terlebih dahulu.');
        return;
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage('Izin lokasi belum diberikan.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      final currentPosition = LatLng(
        position.latitude,
        position.longitude,
      );

      setState(() {
        _origin = currentPosition;
        _loadingLocation = false;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(currentPosition, 15),
      );

      _positionSubscription =
          Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 15,
        ),
      ).listen((position) {
        if (!mounted || _hasSearched) return;

        setState(() {
          _origin = LatLng(
            position.latitude,
            position.longitude,
          );
        });
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mendapatkan lokasi perangkat.');
    } finally {
      if (mounted) {
        setState(() => _loadingLocation = false);
      }
    }
  }

  void _onMapTap(LatLng position) {
    setState(() {
      if (_selectingOrigin) {
        _origin = position;
        _originName = 'Titik asal pilihan';
        _originController.text = _originName;
      } else {
        _destination = position;
        _destinationName = 'Titik tujuan pilihan';
        _destinationController.text = _destinationName;
      }

      _hasSearched = false;
      _selectedRoute = null;
    });

    _searchIfReady();
  }

  void _selectMapMode(bool origin) {
    setState(() {
      _selectingOrigin = origin;
    });

    _showMessage(
      origin
          ? 'Ketuk peta untuk menentukan lokasi asal.'
          : 'Ketuk peta untuk menentukan lokasi tujuan.',
    );
  }

  void _searchIfReady() {
    if (_origin == null || _destination == null) return;

    if (_origin == _destination) {
      _showMessage('Lokasi asal dan tujuan tidak boleh sama.');
      return;
    }

    _hasSearched = true;
    _selectedRoute = null;
    _selectedRouteIndex = 0;

    context.read<NavigasiBloc>().add(
      CariRuteRequested(
        NavigasiRequest(
          latAsal: _origin!.latitude,
          lngAsal: _origin!.longitude,
          latTujuan: _destination!.latitude,
          lngTujuan: _destination!.longitude,
          namaAsal: _originName,
          namaTujuan: _destinationName,
        ),
      ),
    );

    _sheetController.animateTo(
      0.38,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
    );
  }

  void _selectRoute(
    NavigasiRoute route,
    int index,
  ) {
    setState(() {
      _selectedRoute = route;
      _selectedRouteIndex = index;
    });

    _fitRouteBounds(route);
  }

  Future<void> _fitRouteBounds(NavigasiRoute route) async {
    final points = <LatLng>[];

    if (_origin != null) points.add(_origin!);
    if (_destination != null) points.add(_destination!);

    for (final segment in route.segments) {
      points.add(
        LatLng(segment.from.lat, segment.from.lng),
      );
      points.add(
        LatLng(segment.to.lat, segment.to.lng),
      );
    }

    if (points.isEmpty || _mapController == null) return;

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final point in points) {
      minLat = point.latitude < minLat ? point.latitude : minLat;
      maxLat = point.latitude > maxLat ? point.latitude : maxLat;
      minLng = point.longitude < minLng ? point.longitude : minLng;
      maxLng = point.longitude > maxLng ? point.longitude : maxLng;
    }

    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          90,
        ),
      );
    } catch (_) {
      // Kamera dapat gagal menyesuaikan bounds pada frame awal.
    }
  }

  Set<Polyline> _buildPolylines() {
    final route = _selectedRoute;

    if (route == null) return {};

    final result = <Polyline>{};

    for (var i = 0; i < route.segments.length; i++) {
      final segment = route.segments[i];
      final feature = segment.geojsonFeature;

      if (feature == null) continue;

      final geometry = feature['geometry'];

      if (geometry is! Map) continue;

      final coordinates = geometry['coordinates'];

      if (coordinates is! List) continue;

      final points = <LatLng>[];

      for (final coordinate in coordinates) {
        if (coordinate is! List || coordinate.length < 2) {
          continue;
        }

        final lng = (coordinate[0] as num).toDouble();
        final lat = (coordinate[1] as num).toDouble();

        points.add(LatLng(lat, lng));
      }

      if (points.length < 2) continue;

      result.add(
        Polyline(
          polylineId: PolylineId('route_$i'),
          points: points,
          color: segment.isWalking
              ? Colors.blueGrey
              : _parseColor(segment.trayekColor),
          width: segment.isWalking ? 5 : 7,
          patterns: segment.isWalking
              ? [PatternItem.dash(12), PatternItem.gap(7)]
              : [],
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
      );
    }

    return result;
  }

  Color _parseColor(String? value) {
    if (value == null || value.isEmpty) return _blue;

    try {
      var hex = value.replaceFirst('#', '');

      if (hex.length == 6) hex = 'FF$hex';

      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return _blue;
    }
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};

    if (_origin != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('origin'),
          position: _origin!,
          infoWindow: InfoWindow(title: _originName),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
        ),
      );
    }

    if (_destination != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: _destination!,
          infoWindow: InfoWindow(title: _destinationName),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
        ),
      );
    }

    return markers;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: _bandung,
              zoom: 13,
            ),
            onMapCreated: (controller) {
              _mapController = controller;

              if (_origin != null) {
                controller.animateCamera(
                  CameraUpdate.newLatLngZoom(_origin!, 15),
                );
              }
            },
            onTap: _onMapTap,
            myLocationEnabled: false,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
            mapToolbarEnabled: false,
            markers: _buildMarkers(),
            polylines: _buildPolylines(),
          ),

          SafeArea(
            child: _buildSearchFields(),
          ),

          Positioned(
            right: 16,
            bottom: 150,
            child: FloatingActionButton.small(
              heroTag: 'my_location',
              backgroundColor: Colors.white,
              foregroundColor: _blue,
              onPressed: _initializeLocation,
              child: const Icon(Icons.my_location_rounded),
            ),
          ),

          _buildBottomPanel(),
        ],
      ),
    );
  }

  Widget _buildSearchFields() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          IconButton(
            onPressed: widget.onBack,
            icon: const Icon(Icons.arrow_back_rounded),
            color: _ink,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              children: [
                _locationField(
                  label: 'Lokasi awal',
                  controller: _originController,
                  icon: Icons.circle,
                  onTap: () => _selectMapMode(true),
                  selected: _selectingOrigin,
                ),
                const Divider(height: 12),
                _locationField(
                  label: 'Tujuan',
                  controller: _destinationController,
                  icon: Icons.location_on_rounded,
                  onTap: () => _selectMapMode(false),
                  selected: !_selectingOrigin,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _locationField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required VoidCallback onTap,
    required bool selected,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 7,
          vertical: 5,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 17,
              color: label == 'Tujuan'
                  ? Colors.redAccent
                  : _blue,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    controller.text.isEmpty
                        ? 'Pilih titik pada peta'
                        : controller.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _blue : _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.edit_location_alt_outlined,
              size: 19,
              color: Colors.black45,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomPanel() {
    return BlocBuilder<NavigasiBloc, NavigasiState>(
      builder: (context, state) {
        final hasResults = state is NavigasiSuccess;

        return DraggableScrollableSheet(
          controller: _sheetController,
          initialChildSize: 0.13,
          minChildSize: 0.13,
          maxChildSize: 0.72,
          snap: true,
          snapSizes: const [0.13, 0.42, 0.72],
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(25),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 15,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildPanelContent(state, hasResults),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPanelContent(
    NavigasiState state,
    bool hasResults,
  ) {
    if (_loadingLocation) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (state is NavigasiLoading) {
      return const Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 12),
          Text('Sedang mencari rute angkot...'),
        ],
      );
    }

    if (state is NavigasiError) {
      return _messagePanel(
        Icons.error_outline_rounded,
        state.message,
      );
    }

    if (state is NavigasiEmpty) {
      return _messagePanel(
        Icons.route_outlined,
        state.message,
      );
    }

    if (state is NavigasiSuccess) {
      final routes = state.response.routes;

      if (routes.isEmpty) {
        return _messagePanel(
          Icons.route_outlined,
          'Belum ada rute yang tersedia.',
        );
      }

      return _buildRouteResults(routes);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mau ke mana hari ini?',
          style: TextStyle(
            color: _ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'Pilih tujuan dengan mengetuk lokasi pada peta.',
          style: TextStyle(
            color: Colors.black54,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _selectMapMode(false),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Pilih tujuan di peta'),
        ),
      ],
    );
  }

  Widget _messagePanel(IconData icon, String message) {
    return Column(
      children: [
        Icon(icon, color: _blue, size: 35),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildRouteResults(List<NavigasiRoute> routes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilihan perjalanan',
          style: TextStyle(
            color: _ink,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          '${routes.length} alternatif rute ditemukan',
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 15),
        ...List.generate(routes.length, (index) {
          final route = routes[index];
          final selected = index == _selectedRouteIndex;

          return GestureDetector(
            onTap: () => _selectRoute(route, index),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFEFF6FF)
                    : Colors.white,
                border: Border.all(
                  color: selected ? _blue : const Color(0xFFE3EAF2),
                  width: selected ? 1.5 : 1,
                ),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _routeTitle(route.variant),
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (selected)
                        const Icon(
                          Icons.check_circle,
                          color: _blue,
                          size: 19,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _metric(
                        Icons.schedule_rounded,
                        '${route.totalDurationMin} menit',
                      ),
                      const SizedBox(width: 14),
                      _metric(
                        Icons.route_rounded,
                        _formatDistance(route.totalDistanceM),
                      ),
                      const Spacer(),
                      Text(
                        route.totalFareLabel,
                        style: const TextStyle(
                          color: _blue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  ...route.segments.map(_buildSegment),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildSegment(dynamic segment) {
    final isWalking = segment.isWalking;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isWalking
                ? Icons.directions_walk_rounded
                : Icons.directions_bus_rounded,
            color: isWalking ? Colors.blueGrey : _blue,
            size: 19,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  segment.instruction,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${segment.durationMin} menit • ${_formatDistance(segment.distanceM)}'
                  '${segment.fareLabel == null ? '' : ' • ${segment.fareLabel}'}',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(IconData icon, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.black54),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            color: _ink,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _routeTitle(String variant) {
    switch (variant) {
      case 'min_time':
        return 'Rute tercepat';
      case 'min_transfers':
        return 'Minim transit';
      case 'min_walking':
        return 'Minim berjalan kaki';
      default:
        return 'Alternatif perjalanan';
    }
  }

  String _formatDistance(int meters) {
    if (meters >= 1000) {
      return '${(meters / 1000).toStringAsFixed(1)} km';
    }

    return '$meters m';
  }
}
