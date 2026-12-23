import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../data/models/navigasi_request.dart';
import '../../data/models/navigasi_response.dart';
import '../../data/models/place_prediction.dart';
import '../../data/repositories/places_repository.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/widgets/login_required_dialog.dart';
import '../bloc/saved_places_cubit.dart';
import '../bloc/navigasi_bloc.dart';
import '../bloc/navigasi_event.dart';
import '../bloc/navigasi_state.dart';
import '../maps/route_map_style.dart';
import '../route_colors.dart';
import '../widgets/navigasi_results_sheet.dart';
import '../widgets/navigasi_search_card.dart';

class NavigasiPage extends StatefulWidget {
  const NavigasiPage({
    super.key,
    required this.onBack,
    this.placesRepository,
    this.initialSearch,
    this.initialDestination,
  });

  final NavigasiRequest? initialSearch;
  final PlaceSelection? initialDestination;

  final VoidCallback onBack;
  final PlacesRepository? placesRepository;

  @override
  State<NavigasiPage> createState() => _NavigasiPageState();
}

class _NavigasiPageState extends State<NavigasiPage> {
  static const Color _blue = Color(0xFF1769E0);
  static const LatLng _bandung = LatLng(-6.914744, 107.609810);
  static const String _defaultOriginLabel = 'Lokasi Anda';

  late final PlacesRepository _placesRepository;

  GoogleMapController? _mapController;
  LatLng _cameraTarget = _bandung;
  LatLng? _pendingMapPoint;
  StreamSubscription<Position>? _positionSubscription;

  LatLng? _origin;
  LatLng? _destination;

  String _originName = _defaultOriginLabel;
  String _destinationName = '';
  String _destinationAddress = '';
  String? _destinationPlaceId;
  PlaceById? _unresolvedDestination;
  bool _saving = false;

  bool _isUsingCurrentLocation = true;
  bool _loadingLocation = true;
  bool _hasSearched = false;

  NavigasiLocationField? _activeField;
  NavigasiLocationField? _mapPickTarget;
  NavigasiLocationField? _editingField;

  final Map<NavigasiLocationField, int> _locationVersions = {};
  final Set<NavigasiLocationField> _resolvingFields = {};
  int _invalidateLocation(NavigasiLocationField field) {
    _resolvingFields.remove(field);
    if (field == NavigasiLocationField.destination) {
      _unresolvedDestination = null;
    }
    return _locationVersions[field] = (_locationVersions[field] ?? 0) + 1;
  }

  BitmapDescriptor? _transferIcon;
  BitmapDescriptor? _originIcon;
  int _selectedRouteIndex = 0;
  NavigasiRoute? _selectedRoute;

  final TextEditingController _originController = TextEditingController(
    text: _defaultOriginLabel,
  );
  final TextEditingController _destinationController = TextEditingController();

  final FocusNode _originFocusNode = FocusNode();
  final FocusNode _destinationFocusNode = FocusNode();

  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  bool get _showDropdown =>
      _activeField != null &&
      _mapPickTarget == null &&
      _editingField == _activeField;

  @override
  void initState() {
    super.initState();
    _placesRepository =
        widget.placesRepository ?? context.read<PlacesRepository>();
    _originFocusNode.addListener(_handleFocusChange);
    _destinationFocusNode.addListener(_handleFocusChange);
    context.read<NavigasiBloc>().add(ResetNavigasiRequested());
    final route = widget.initialSearch;
    final place = widget.initialDestination;
    if (route != null) {
      _isUsingCurrentLocation = false;
      _loadingLocation = false;
      _origin = LatLng(route.latAsal, route.lngAsal);
      _originController.text = _originName =
          route.namaAsal ?? _defaultOriginLabel;
      _destination = LatLng(route.latTujuan, route.lngTujuan);
      _destinationController.text = _destinationName =
          route.namaTujuan ?? 'Tujuan';
      WidgetsBinding.instance.addPostFrameCallback((_) => _searchIfReady());
    } else {
      if (place != null) _setDestination(place);
      _initializeLocation();
    }
    _prepareRouteIcons();
  }

  Future<BitmapDescriptor> _circleIcon(
    Color fill,
    Color outline,
    int size,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final center = Offset(size / 2, size / 2);
    canvas.drawCircle(center, size / 2 - 1, Paint()..color = outline);
    canvas.drawCircle(center, size / 2 - 4, Paint()..color = fill);
    final picture = recorder.endRecording();
    final image = await picture.toImage(size, size);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return BitmapDescriptor.bytes(
      bytes!.buffer.asUint8List(),
      width: size / 2,
      height: size / 2,
    );
  }

  Future<void> _prepareRouteIcons() async {
    final transfer = await _circleIcon(
      Colors.white,
      const Color(0xFF64748B),
      24,
    );
    final origin = await _circleIcon(_blue, Colors.white, 36);
    if (!mounted) return;
    setState(() {
      _transferIcon = transfer;
      _originIcon = origin;
    });
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _originFocusNode.removeListener(_handleFocusChange);
    _destinationFocusNode.removeListener(_handleFocusChange);
    _originFocusNode.dispose();
    _destinationFocusNode.dispose();
    _originController.dispose();
    _destinationController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;

    setState(() {
      if (_originFocusNode.hasFocus) {
        _activeField = NavigasiLocationField.origin;
      } else if (_destinationFocusNode.hasFocus) {
        _activeField = NavigasiLocationField.destination;
      } else if (!_showDropdown) {
        _activeField = null;
      }
    });
  }

  Future<void> _initializeLocation({bool forceMoveCamera = true}) async {
    if (mounted) {
      setState(() => _loadingLocation = true);
    }

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage('Aktifkan layanan lokasi agar "Lokasi Anda" terdeteksi.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showMessage(
          'Izin lokasi belum diberikan. Anda bisa ketik lokasi awal atau pilih di peta.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;

      final currentPosition = LatLng(position.latitude, position.longitude);

      setState(() {
        if (_isUsingCurrentLocation) {
          _origin = currentPosition;
          _originName = _defaultOriginLabel;
          _originController.text = _defaultOriginLabel;
        }
        _loadingLocation = false;
      });

      if (forceMoveCamera &&
          _isUsingCurrentLocation &&
          _mapPickTarget == null) {
        await _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(currentPosition, 15),
        );
      }

      await _positionSubscription?.cancel();
      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 20,
            ),
          ).listen((pos) {
            if (!mounted || !_isUsingCurrentLocation || _hasSearched) return;
            setState(() {
              _origin = LatLng(pos.latitude, pos.longitude);
            });
          });

      if (_isUsingCurrentLocation && _destination != null && !_hasSearched) {
        _searchIfReady();
      }
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        'Lokasi perangkat belum tersedia. Pilih lokasi awal secara manual atau lewat peta.',
      );
    } finally {
      if (mounted) {
        setState(() => _loadingLocation = false);
      }
    }
  }

  void _dismissDropdown({bool unfocus = true}) {
    if (unfocus) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    if (!mounted) return;
    setState(() {
      _activeField = null;
      _editingField = null;
    });
  }

  void _onFieldChanged(NavigasiLocationField field, String value) {
    _invalidateLocation(field);

    setState(() {
      _activeField = field;
      _mapPickTarget = null;

      if (field == NavigasiLocationField.origin) {
        _isUsingCurrentLocation = false;
        _originName = value;
        _origin = null;
      } else {
        _destinationName = value;
        _destination = null;
        _destinationPlaceId = null;
        _destinationAddress = '';
      }

      _hasSearched = false;
      _selectedRoute = null;
      _selectedRouteIndex = 0;

      _editingField = value.trim().length >= PlacesRepository.minQueryLength
          ? field
          : null;
    });

    context.read<NavigasiBloc>().add(ResetNavigasiRequested());
  }

  Future<void> _onSelectPrediction(PlacePrediction prediction) async {
    final targetField = _activeField;
    if (targetField == null) return;

    final version = _invalidateLocation(targetField);
    _resolvingFields.add(targetField);
    _dismissDropdown();

    setState(() {
      if (targetField == NavigasiLocationField.origin) {
        _isUsingCurrentLocation = false;
        _originName = prediction.mainText;
        _originController.text = prediction.mainText;
      } else {
        _destinationName = prediction.mainText;
        _destinationController.text = prediction.mainText;
      }
    });

    try {
      final details = await _placesRepository.resolvePrediction(prediction);
      if (!mounted || _locationVersions[targetField] != version) return;
      _resolvingFields.remove(targetField);
      final currentText = targetField == NavigasiLocationField.origin
          ? _originController.text
          : _destinationController.text;
      if (currentText != prediction.mainText || _mapPickTarget != null) return;

      final point = LatLng(details.lat, details.lng);
      final resolvedName = details.displayLabel;

      setState(() {
        if (targetField == NavigasiLocationField.origin) {
          _origin = point;
          _originName = resolvedName;
          _originController.text = resolvedName;
        } else {
          _destination = point;
          _destinationName = resolvedName;
          _destinationAddress = details.formattedAddress;
          _destinationPlaceId = details.placeId;
          _destinationController.text = resolvedName;
        }
        _hasSearched = false;
        _selectedRoute = null;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(point, 15),
      );

      _searchIfReady();
    } catch (e) {
      if (!mounted || _locationVersions[targetField] != version) return;
      _resolvingFields.remove(targetField);
      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _useCurrentLocationAsOrigin() async {
    _invalidateLocation(NavigasiLocationField.origin);
    _dismissDropdown();

    setState(() {
      _isUsingCurrentLocation = true;
      _origin = null;
      _originName = _defaultOriginLabel;
      _originController.text = _defaultOriginLabel;

      _mapPickTarget = null;
      _hasSearched = false;
      _selectedRoute = null;
      _selectedRouteIndex = 0;
    });

    context.read<NavigasiBloc>().add(ResetNavigasiRequested());

    await _initializeLocation(forceMoveCamera: true);
  }

  void _clearField(NavigasiLocationField field) {
    _invalidateLocation(field);

    setState(() {
      if (field == NavigasiLocationField.origin) {
        _isUsingCurrentLocation = false;
        _origin = null;
        _originName = '';
        _originController.clear();
      } else {
        _destination = null;
        _destinationPlaceId = null;
        _destinationAddress = '';
        _destinationName = '';
        _destinationController.clear();
      }
      _editingField = null;
      _hasSearched = false;
      _selectedRoute = null;
      _selectedRouteIndex = 0;
    });

    context.read<NavigasiBloc>().add(ResetNavigasiRequested());
  }

  void _toggleMapPickMode(NavigasiLocationField target) {
    FocusManager.instance.primaryFocus?.unfocus();
    // Leave the confirmation button accessible even if GPS just failed.
    ScaffoldMessenger.of(context).removeCurrentSnackBar();

    setState(() {
      _activeField = null;
      _editingField = null;

      _pendingMapPoint = _cameraTarget;
      _mapPickTarget = target;
    });
  }

  void _onMapTap(LatLng position) {
    if (_mapPickTarget == null) return;
    setState(() => _pendingMapPoint = position);
    _mapController?.animateCamera(CameraUpdate.newLatLng(position));
  }

  Future<void> _confirmMapPoint(LatLng position) async {
    final target = _mapPickTarget;

    // Abaikan ketukan biasa jika mode pemilihan
    // lokasi belum diaktifkan.
    if (target == null) return;
    final saved = _unresolvedDestination;
    if (target == NavigasiLocationField.destination && saved != null) {
      // Use the confirmed pin for this trip without changing the saved address.
      _selectDestination(
        PlaceDetails(
          name: saved.name,
          formattedAddress: saved.formattedAddress,
          placeId: saved.placeId,
          lat: position.latitude,
          lng: position.longitude,
        ),
      );
      return;
    }
    final version = _invalidateLocation(target);
    _resolvingFields.add(target);

    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      if (target == NavigasiLocationField.origin) {
        _isUsingCurrentLocation = false;
        _origin = position;

        _originName = 'Mengidentifikasi lokasi...';

        _originController.text = _originName;
      } else {
        _destination = position;
        _destinationPlaceId = null;
        _destinationAddress = '';

        _destinationName = 'Mengidentifikasi lokasi...';

        _destinationController.text = _destinationName;
      }

      _mapPickTarget = null;
      _activeField = null;
      _hasSearched = false;
      _selectedRoute = null;
      _selectedRouteIndex = 0;
    });

    context.read<NavigasiBloc>().add(ResetNavigasiRequested());

    final details = await _placesRepository.reverseGeocode(
      position.latitude,
      position.longitude,
    );
    final name = details?.displayLabel;
    if (!mounted || _locationVersions[target] != version) return;
    _resolvingFields.remove(target);
    final label = name != null && name.trim().isNotEmpty
        ? name.trim()
        : 'Titik ${position.latitude.toStringAsFixed(5)}, ${position.longitude.toStringAsFixed(5)}';
    setState(() {
      if (target == NavigasiLocationField.origin) {
        _originName = label;
        _originController.text = label;
      } else {
        _destinationName = label;
        _destinationAddress = details?.formattedAddress ?? '';
        _destinationController.text = label;
      }
    });
    _searchIfReady();
  }

  // Both the drawer and the navigation panel can supply an address without a pin.
  void _setDestination(PlaceSelection place) {
    const field = NavigasiLocationField.destination;
    final version = _invalidateLocation(field);
    _destinationController.text = _destinationName = place.displayLabel;
    _destinationAddress = place.formattedAddress;
    _destinationPlaceId = place.placeId;
    _destination = null;
    _hasSearched = false;
    _selectedRoute = null;
    _selectedRouteIndex = 0;

    if (place is PlaceDetails) {
      _destination = LatLng(place.lat, place.lng);
    } else if (place is PlaceById) {
      _unresolvedDestination = place;
      _resolvingFields.add(field);
      unawaited(_resolveSavedDestination(place, version));
    }
  }

  Future<void> _resolveSavedDestination(PlaceById place, int version) async {
    const field = NavigasiLocationField.destination;
    final PlaceDetails details;
    try {
      details = await _placesRepository.resolveSavedPlace(place);
    } catch (_) {
      if (!mounted || _locationVersions[field] != version) return;
      setState(() => _resolvingFields.remove(field));
      return;
    }
    if (!mounted || _locationVersions[field] != version) return;
    setState(() {
      _resolvingFields.remove(field);
      _unresolvedDestination = null;
      _destination = LatLng(details.lat, details.lng);
    });
    _searchIfReady();
  }

  void _selectDestination(PlaceSelection place) {
    _dismissDropdown();
    setState(() {
      _mapPickTarget = null;
      _setDestination(place);
    });
    context.read<NavigasiBloc>().add(ResetNavigasiRequested());
    if (_origin == null &&
        !_loadingLocation &&
        !_resolvingFields.contains(NavigasiLocationField.origin)) {
      _showMessage(
        'Pilih lokasi awal terlebih dahulu atau aktifkan GPS untuk "Lokasi Anda".',
      );
    }
    _searchIfReady();
  }

  void _searchIfReady() {
    if (!mounted ||
        _mapPickTarget != null ||
        _resolvingFields.isNotEmpty ||
        _origin == null ||
        _destination == null) {
      return;
    }
    if (_hasSearched && context.read<NavigasiBloc>().state is! NavigasiError) {
      return;
    }

    final distanceMeters = Geolocator.distanceBetween(
      _origin!.latitude,
      _origin!.longitude,
      _destination!.latitude,
      _destination!.longitude,
    );

    if (distanceMeters < 20) {
      _showMessage('Lokasi awal dan tujuan terlalu dekat atau sama.');
      return;
    }

    setState(() {
      _hasSearched = true;
      _selectedRoute = null;
      _selectedRouteIndex = 0;
    });

    context.read<NavigasiBloc>().add(
      CariRuteRequested(
        NavigasiRequest(
          latAsal: _origin!.latitude,
          lngAsal: _origin!.longitude,
          latTujuan: _destination!.latitude,
          lngTujuan: _destination!.longitude,
          namaAsal: _originName.trim().isEmpty
              ? _defaultOriginLabel
              : _originName.trim(),
          namaTujuan: _destinationName.trim().isEmpty
              ? 'Tujuan'
              : _destinationName.trim(),
        ),
      ),
    );
  }

  Future<void> _saveDestination(PlaceDetails place) async {
    if (_saving) return;
    if (!await requireLogin(context) || !mounted) return;
    setState(() => _saving = true);
    try {
      final cubit = context.read<SavedPlacesCubit>();
      var address = place.formattedAddress;
      if (address.isEmpty) {
        final details = await _placesRepository.reverseGeocode(
          place.lat,
          place.lng,
        );
        if (!mounted) return;
        address = details?.formattedAddress ?? '';
      }
      await cubit.save(
        PlaceDetails(
          placeId: place.placeId,
          name: place.name,
          formattedAddress: address.isEmpty
              ? '${place.lat.toStringAsFixed(6)}, ${place.lng.toStringAsFixed(6)}'
              : address,
          lat: place.lat,
          lng: place.lng,
        ),
      );
      _showMessage('Lokasi tersimpan.');
    } catch (_) {
      _showMessage('Lokasi gagal disimpan. Coba lagi.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _bookmark(BuildContext context) {
    final point = _destination;
    if (point == null) return const SizedBox.shrink();
    final place = PlaceDetails(
      placeId: _destinationPlaceId,
      name: _destinationName,
      formattedAddress: _destinationAddress,
      lat: point.latitude,
      lng: point.longitude,
    );
    final saved =
        context.watch<SavedPlacesCubit?>()?.state.places.any(
          (item) => item.matches(place),
        ) ??
        false;
    return IconButton(
      tooltip: saved ? 'Lokasi tersimpan' : 'simpan lokasi',
      onPressed: saved || _saving ? null : () => _saveDestination(place),
      disabledColor: Theme.of(context).colorScheme.primary,
      color: Theme.of(context).colorScheme.primary,
      icon: _saving
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
            ),
    );
  }

  void _selectRoute(NavigasiRoute route, int index) {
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
      points.add(LatLng(segment.from.lat, segment.from.lng));
      points.add(LatLng(segment.to.lat, segment.to.lng));
      final feature = segment.geojsonFeature;
      final geometry = feature?['geometry'];
      final coords = geometry is Map ? geometry['coordinates'] : null;
      if (coords is List) {
        for (final c in coords) {
          if (c is List && c.length >= 2) {
            points.add(
              LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
            );
          }
        }
      }
    }

    if (points.isEmpty || _mapController == null) return;

    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final point in points) {
      if (point.latitude < minLat) minLat = point.latitude;
      if (point.latitude > maxLat) maxLat = point.latitude;
      if (point.longitude < minLng) minLng = point.longitude;
      if (point.longitude > maxLng) maxLng = point.longitude;
    }

    // Geser batas selatan agar rute tampil jelas di atas panel draggable.
    final latSpan = (maxLat - minLat).abs();
    final extraSouth = latSpan < 0.002 ? 0.003 : latSpan * 0.55;
    final extraNorth = latSpan < 0.002 ? 0.0015 : latSpan * 0.15;

    try {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat - extraSouth, minLng),
            northeast: LatLng(maxLat + extraNorth, maxLng),
          ),
          72,
        ),
      );
    } catch (_) {
      // Kamera dapat gagal menyesuaikan bounds pada frame awal.
    }
  }

  Set<Polyline> _buildPolylines(ColorScheme colors) {
    final result = <Polyline>{};

    // Render only the selected route to avoid misleading overlapping lines.
    final selected = _selectedRoute;
    if (selected == null) return result;

    for (var i = 0; i < selected.segments.length; i++) {
      final segment = selected.segments[i];
      final points = _extractPoints(segment.geojsonFeature);
      if (points.length < 2) continue;

      if (segment.isWalking) {
        final dashes = _walkingDashes(points);
        for (var j = 0; j < dashes.length; j++) {
          result.add(
            Polyline(
              polylineId: PolylineId('walk_${i}_$j'),
              points: dashes[j],
              color: colors.isDark
                  ? colors.onSurfaceVariant
                  : const Color(0xFF80868B),
              width: 5,
              zIndex: 20,
              startCap: Cap.roundCap,
              endCap: Cap.roundCap,
            ),
          );
        }
      } else {
        result.add(
          Polyline(
            polylineId: PolylineId('selected_$i'),
            points: points,
            color: colors.routeLine(trayekColor(segment.trayekColor)),
            width: 7,
            zIndex: 10,
            startCap: Cap.roundCap,
            endCap: Cap.roundCap,
          ),
        );
      }
    }

    return result;
  }

  // Split walking geometry into real gaps, supported on web and mobile.
  List<List<LatLng>> _walkingDashes(List<LatLng> points) {
    final result = <List<LatLng>>[];
    const dash = 8.0;
    const gap = 12.0;
    var remaining = dash;
    var drawing = true;
    var current = <LatLng>[points.first];
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final length = Geolocator.distanceBetween(
        a.latitude,
        a.longitude,
        b.latitude,
        b.longitude,
      );
      if (!length.isFinite || length < 0.001) continue;
      var offset = 0.0;
      while (offset < length - 0.000001) {
        final step = math.min(remaining, length - offset);
        offset += step;
        final t = offset / length;
        final point = LatLng(
          a.latitude + (b.latitude - a.latitude) * t,
          a.longitude + (b.longitude - a.longitude) * t,
        );
        if (drawing) current.add(point);
        remaining -= step;
        if (remaining <= 0.000001) {
          if (drawing && current.length > 1) result.add(current);
          drawing = !drawing;
          remaining = drawing ? dash : gap;
          current = drawing ? <LatLng>[point] : <LatLng>[];
        }
      }
    }
    if (drawing && current.length > 1) result.add(current);
    return result;
  }

  List<LatLng> _extractPoints(Map<String, dynamic>? feature) {
    if (feature == null) return const [];
    final geometry = feature['geometry'];
    if (geometry is! Map) return const [];
    final coordinates = geometry['coordinates'];
    if (coordinates is! List) return const [];

    final points = <LatLng>[];
    for (final coordinate in coordinates) {
      if (coordinate is! List || coordinate.length < 2) continue;
      final lng = (coordinate[0] as num).toDouble();
      final lat = (coordinate[1] as num).toDouble();
      points.add(LatLng(lat, lng));
    }
    return points;
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};

    if (_origin != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('origin'),
          position: _origin!,
          onTap: () => _onMapTap(_origin!),
          infoWindow: InfoWindow(
            title: _originName.isEmpty ? _defaultOriginLabel : _originName,
            snippet: 'Lokasi awal',
          ),
          anchor: const Offset(0.5, 0.5),
          icon:
              _originIcon ??
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
      );
    }

    if (_destination != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: _destination!,
          onTap: () => _onMapTap(_destination!),
          infoWindow: InfoWindow(
            title: _destinationName.isEmpty ? 'Tujuan' : _destinationName,
            snippet: 'Lokasi tujuan',
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      );
    }

    final selected = _selectedRoute;
    if (selected != null && _transferIcon != null) {
      for (var i = 1; i < selected.segments.length; i++) {
        final previous = selected.segments[i - 1];
        final next = selected.segments[i];
        if (!previous.isAngkot && !next.isAngkot) continue;
        markers.add(
          Marker(
            markerId: MarkerId('transfer_$i'),
            position: LatLng(next.from.lat, next.from.lng),
            anchor: const Offset(0.5, 0.5),
            icon: _transferIcon!,
            infoWindow: InfoWindow(title: next.from.name),
          ),
        );
      }
    }

    return markers;
  }

  void _showMessage(String message) {
    if (!mounted || _mapPickTarget != null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NavigasiBloc, NavigasiState>(
      listener: (context, state) {
        if (_hasSearched &&
            _origin != null &&
            _destination != null &&
            state is NavigasiSuccess &&
            state.response.routes.isNotEmpty) {
          final firstRoute = state.response.routes.first;
          setState(() {
            _selectedRoute = firstRoute;
            _selectedRouteIndex = 0;
          });
          _fitRouteBounds(firstRoute);
        }
      },
      builder: (context, state) {
        final colors = Theme.of(context).colorScheme;
        final hasBothEndpoints = _origin != null && _destination != null;
        final showSavedPlaces =
            context.watch<AuthCubit?>()?.state.isAuthenticated == true;
        final hideBottomSheet = _activeField != null || _mapPickTarget != null;

        return Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              GoogleMap(
                style: routeMapStyle(context),
                initialCameraPosition: const CameraPosition(
                  target: _bandung,
                  zoom: 13,
                ),
                onMapCreated: (controller) {
                  _mapController = controller;
                  if (_selectedRoute != null) {
                    _fitRouteBounds(_selectedRoute!);
                  } else if (_origin != null) {
                    controller.animateCamera(
                      CameraUpdate.newLatLngZoom(_origin!, 15),
                    );
                  }
                },
                onTap: _onMapTap,
                onCameraMove: (position) {
                  _cameraTarget = position.target;
                  if (_mapPickTarget != null) {
                    _pendingMapPoint = position.target;
                  }
                },

                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                compassEnabled: false,
                mapToolbarEnabled: false,
                markers: _buildMarkers(),
                polylines: _buildPolylines(colors),
              ),

              SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: PointerInterceptor(
                    child: NavigasiSearchCard(
                      onBack: widget.onBack,
                      originController: _originController,
                      destinationController: _destinationController,
                      originFocusNode: _originFocusNode,
                      destinationFocusNode: _destinationFocusNode,
                      activeField: _activeField,
                      mapPickTarget: _mapPickTarget,
                      showDropdown: _showDropdown,
                      places: _placesRepository,
                      isUsingCurrentLocation: _isUsingCurrentLocation,
                      hasOriginText: _originController.text.isNotEmpty,
                      loadingLocation:
                          _loadingLocation && _isUsingCurrentLocation,
                      hasDestinationText:
                          _destinationController.text.isNotEmpty,
                      onOriginChanged: (val) =>
                          _onFieldChanged(NavigasiLocationField.origin, val),
                      onDestinationChanged: (val) => _onFieldChanged(
                        NavigasiLocationField.destination,
                        val,
                      ),
                      onClearOrigin: () =>
                          _clearField(NavigasiLocationField.origin),
                      onClearDestination: () =>
                          _clearField(NavigasiLocationField.destination),
                      onToggleMapPickOrigin: () =>
                          _toggleMapPickMode(NavigasiLocationField.origin),
                      onToggleMapPickDestination: () =>
                          _toggleMapPickMode(NavigasiLocationField.destination),
                      onCancelMapPick: () {
                        setState(() => _mapPickTarget = null);
                        _searchIfReady();
                      },
                      onSelectPrediction: _onSelectPrediction,
                      onUseCurrentLocation: _useCurrentLocationAsOrigin,
                    ),
                  ),
                ),
              ),

              if (_mapPickTarget != null) ...[
                Center(
                  child: IgnorePointer(
                    child: Icon(
                      Icons.add_location_alt,
                      size: 40,
                      color: colors.routeAccent,
                    ),
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: MediaQuery.paddingOf(context).bottom + 24,
                  child: PointerInterceptor(
                    child: FilledButton(
                      onPressed: () =>
                          _confirmMapPoint(_pendingMapPoint ?? _cameraTarget),
                      child: const Text('Konfirmasi titik lokasi'),
                    ),
                  ),
                ),
              ],
              if (!hideBottomSheet)
                CustomSingleChildLayout(
                  delegate: _MapControlsLayout(
                    controller: _sheetController,
                    searchBottom: MediaQuery.paddingOf(context).top + 120,
                    initialSize: NavigasiResultsSheet.initialSize(
                      hasBothEndpoints: hasBothEndpoints,
                      showSavedPlaces: showSavedPlaces,
                    ),
                  ),
                  child: PointerInterceptor(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selectedRoute != null) ...[
                          FloatingActionButton.small(
                            heroTag: 'fit_route',
                            tooltip: 'Tampilkan seluruh rute',
                            backgroundColor: colors.mapControl,
                            foregroundColor: colors.routeAccent,
                            onPressed: () => _fitRouteBounds(_selectedRoute!),
                            child: const Icon(
                              Icons.center_focus_strong_rounded,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        FloatingActionButton.small(
                          heroTag: 'my_location',
                          tooltip: 'Gunakan Lokasi Anda',
                          backgroundColor: colors.mapControl,
                          foregroundColor: colors.routeAccent,
                          onPressed: _useCurrentLocationAsOrigin,
                          child: const Icon(Icons.my_location_rounded),
                        ),
                      ],
                    ),
                  ),
                ),

              if (!hideBottomSheet)
                NavigasiResultsSheet(
                  controller: _sheetController,
                  state: state,
                  hasBothEndpoints: hasBothEndpoints,
                  unresolvedDestination: _unresolvedDestination,
                  resolvingDestination: _resolvingFields.contains(
                    NavigasiLocationField.destination,
                  ),
                  destinationName: _destinationName,
                  selectedRouteIndex: _selectedRouteIndex,
                  onSelectRoute: _selectRoute,
                  onSelectDestination: _selectDestination,
                  showSavedPlaces: showSavedPlaces,
                  bookmark: _bookmark(context),
                  onPickDestinationOnMap: () =>
                      _toggleMapPickMode(NavigasiLocationField.destination),
                  onRetrySearch: _searchIfReady,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Follow the sheet during layout, including when it resizes during a search.
class _MapControlsLayout extends SingleChildLayoutDelegate {
  _MapControlsLayout({
    required this.controller,
    required this.searchBottom,
    required this.initialSize,
  }) : super(relayout: controller);

  final DraggableScrollableController controller;
  final double searchBottom;
  final double initialSize;

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final extent = controller.isAttached ? controller.size : initialSize;
    final top = size.height * (1 - extent) - childSize.height - 12;
    // Let the expanded sheet cover the controls instead of covering the search.
    return Offset(
      size.width - childSize.width - 16,
      top >= searchBottom ? top : size.height - childSize.height,
    );
  }

  @override
  bool shouldRelayout(_MapControlsLayout oldDelegate) =>
      controller != oldDelegate.controller ||
      initialSize != oldDelegate.initialSize ||
      searchBottom != oldDelegate.searchBottom;
}
