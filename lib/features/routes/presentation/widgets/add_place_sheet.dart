import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/place_prediction.dart';
import '../../data/models/popular_destinations.dart';
import '../../data/repositories/places_repository.dart';
import '../bloc/saved_places_cubit.dart';

class AddPlaceSheet extends StatefulWidget {
  const AddPlaceSheet({super.key, required this.places});

  final PlacesRepository places;

  @override
  State<AddPlaceSheet> createState() => _AddPlaceSheetState();
}

class _AddPlaceSheetState extends State<AddPlaceSheet> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _addressFocus = FocusNode();
  Timer? _debounce;
  CancelToken? _search;
  PlaceDetails? _selected;
  List<PlacePrediction> _predictions = [];
  bool _loading = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _search?.cancel();
    _addressFocus.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  void _query(String input) {
    _debounce?.cancel();
    _search?.cancel();
    final query = input.trim();
    setState(() {
      _error = null;
      _selected = null;
      _name.clear();
      _predictions = [];
      _loading = query.length >= 3;
    });
    if (!_loading) return;
    final token = _search = CancelToken();
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final results = await widget.places.autocomplete(
          query,
          cancelToken: token,
        );
        if (!mounted || token.isCancelled) return;
        setState(() {
          _loading = false;
          _predictions = results;
        });
      } catch (_) {
        if (!mounted || token.isCancelled) return;
        setState(() {
          _loading = false;
          _error = 'Gagal memuat lokasi. Coba ketik lagi.';
        });
      }
    });
  }

  Future<void> _resolve(PlacePrediction prediction) async {
    final token = _search;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final place = await widget.places.getPlaceDetails(prediction.placeId);
      if (!mounted || token?.isCancelled == true) return;
      _choose(
        PlaceDetails(
          name: place.name.isEmpty ? prediction.mainText : place.name,
          formattedAddress: place.formattedAddress.isEmpty
              ? prediction.secondaryText
              : place.formattedAddress,
          lat: place.lat,
          lng: place.lng,
        ),
      );
    } catch (_) {
      if (!mounted || token?.isCancelled == true) return;
      setState(() {
        _loading = false;
        _error = 'Detail lokasi tidak tersedia. Pilih lagi.';
      });
    }
  }

  void _choose(PlaceDetails place) {
    _addressFocus.unfocus();
    setState(() {
      _selected = place;
      _name.text = place.displayLabel;
      _address.text = place.formattedAddress.isEmpty
          ? '${place.lat}, ${place.lng}'
          : place.formattedAddress;
      _loading = false;
      _error = null;
    });
  }

  Future<void> _save() async {
    final place = _selected!;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<SavedPlacesCubit>().save(
        PlaceDetails(
          name: _name.text.trim(),
          formattedAddress: _address.text,
          lat: place.lat,
          lng: place.lng,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Lokasi gagal disimpan. Coba lagi.';
      });
    }
  }

  Widget _suggestions() {
    final query = _address.text.trim();
    if (_loading) return const LinearProgressIndicator();
    if (query.isNotEmpty && query.length < 3) {
      return const ListTile(title: Text('Ketik minimal 3 karakter.'));
    }
    if (query.isNotEmpty && _predictions.isEmpty) {
      return _error == null
          ? const ListTile(title: Text('Lokasi tidak ditemukan.'))
          : const SizedBox.shrink();
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 200),
      child: ListView(
        shrinkWrap: true,
        primary: false,
        children: [
          if (query.isEmpty)
            for (final place in kPopularDestinations)
              _option(place.name, place.formattedAddress, () => _choose(place))
          else
            for (final item in _predictions)
              _option(item.mainText, item.secondaryText, () => _resolve(item)),
        ],
      ),
    );
  }

  Widget _option(String name, String address, VoidCallback select) => ListTile(
    dense: true,
    leading: const Icon(Icons.location_on_outlined),
    title: Text(name),
    subtitle: Text(address, maxLines: 2, overflow: TextOverflow.ellipsis),
    onTap: select,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duplicate = _selected == null
        ? null
        : context
              .watch<SavedPlacesCubit>()
              .state
              .places
              .where((item) => item.matches(_selected!))
              .firstOrNull;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tambah lokasi',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _name,
                enabled: _selected != null && !_saving,
                maxLength: 255,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nama Lokasi',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _address,
                focusNode: _addressFocus,
                autofocus: true,
                enabled: !_saving,
                onChanged: _query,
                decoration: InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: const OutlineInputBorder(),
                  suffixIcon: _address.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus alamat',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _address.clear();
                            _query('');
                            _addressFocus.requestFocus();
                          },
                        ),
                ),
              ),
              if (_selected == null) _suggestions(),
              if (duplicate != null)
                Text(
                  'Lokasi ini sudah tersimpan sebagai “${duplicate.place.name}”.',
                ),
              if (_error != null)
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed:
                    _selected == null ||
                        duplicate != null ||
                        _name.text.trim().isEmpty ||
                        _saving
                    ? null
                    : _save,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text(_saving ? 'Menyimpan…' : 'Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
