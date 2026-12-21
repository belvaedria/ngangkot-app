import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../data/models/place_prediction.dart';
import '../../data/repositories/places_repository.dart';
import 'place_prediction_tile.dart';

/// Shared by the navigation search fields and the saved-place address field.
class PlacesDropdown extends StatefulWidget {
  const PlacesDropdown({
    super.key,
    required this.places,
    required this.query,
    required this.onSelect,
    this.onUseCurrentLocation,
    this.resolving = false,
    this.maxHeight,
  });

  final PlacesRepository places;
  final String query;
  final ValueChanged<PlacePrediction> onSelect;
  final VoidCallback? onUseCurrentLocation;
  final bool resolving;
  final double? maxHeight;

  @override
  State<PlacesDropdown> createState() => _PlacesDropdownState();
}

class _PlacesDropdownState extends State<PlacesDropdown> {
  Timer? _debounce;
  CancelToken? _request;
  List<PlacePrediction> _predictions = const [];
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void didUpdateWidget(PlacesDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.query.trim() != oldWidget.query.trim() ||
        widget.places != oldWidget.places) {
      _search();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _request?.cancel();
    super.dispose();
  }

  void _search() {
    _debounce?.cancel();
    _request?.cancel();
    final query = widget.query.trim();
    _predictions = const [];
    _failed = false;
    _loading = query.length >= PlacesRepository.minQueryLength;
    if (!_loading) return;
    final token = _request = CancelToken();
    _debounce = Timer(PlacesRepository.searchDelay, () async {
      try {
        final results = await widget.places.autocomplete(
          query,
          cancelToken: token,
        );
        if (!mounted || token.isCancelled) return;
        setState(() {
          _predictions = results;
          _loading = false;
        });
      } catch (_) {
        if (!mounted || token.isCancelled) return;
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final height =
        widget.maxHeight ??
        (MediaQuery.sizeOf(context).height * .42).clamp(240.0, 360.0);
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      shadowColor: colors.shadow.withValues(alpha: .14),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height),
        child: ListView(
          shrinkWrap: true,
          primary: false,
          padding: const EdgeInsets.symmetric(vertical: 4),
          children: [
            if (widget.onUseCurrentLocation != null)
              ListTile(
                dense: true,
                leading: Icon(Icons.my_location_rounded, color: colors.primary),
                title: const Text('Lokasi Anda'),
                subtitle: const Text('Gunakan posisi GPS perangkat saat ini'),
                onTap: widget.onUseCurrentLocation,
              ),
            if (_loading || widget.resolving)
              ListTile(
                dense: true,
                leading: const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                title: Text(
                  widget.resolving
                      ? 'Memuat detail lokasi…'
                      : 'Mencari lokasi dari Google Maps…',
                ),
              )
            else if (_failed)
              TextButton.icon(
                onPressed: () => setState(_search),
                icon: const Icon(Icons.refresh),
                label: const Text('Gagal memuat lokasi. Coba lagi'),
              )
            else if (_predictions.isEmpty)
              ListTile(
                dense: true,
                leading: const Icon(Icons.location_on_outlined),
                title: Text(
                  widget.query.trim().length < PlacesRepository.minQueryLength
                      ? 'Ketik minimal ${PlacesRepository.minQueryLength} karakter.'
                      : 'Lokasi tidak ditemukan. Coba kata kunci lain.',
                ),
              )
            else
              for (final item in _predictions)
                PlacePredictionTile(
                  prediction: item,
                  onSelect: widget.onSelect,
                ),
          ],
        ),
      ),
    );
  }
}
