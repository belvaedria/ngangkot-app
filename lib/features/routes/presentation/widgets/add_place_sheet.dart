import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/place_prediction.dart';
import '../../data/repositories/places_repository.dart';
import '../bloc/saved_places_cubit.dart';
import 'places_dropdown.dart';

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
  int _addressVersion = 0;
  PlaceDetails? _selected;
  bool _loading = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _addressFocus.dispose();
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  void _addressChanged(String _) {
    setState(() {
      _addressVersion++;
      _selected = null;
      _loading = false;
      _error = null;
      _name.clear();
    });
  }

  Future<void> _resolve(PlacePrediction prediction) async {
    final version = ++_addressVersion;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final place = await widget.places.resolvePrediction(prediction);
      if (!mounted || version != _addressVersion) return;
      _choose(place);
    } catch (_) {
      if (!mounted || version != _addressVersion) return;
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14));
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
                decoration: InputDecoration(
                  labelText: 'Nama Lokasi',
                  prefixIcon: const Icon(Icons.bookmark_outline_rounded),
                  border: border,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _address,
                focusNode: _addressFocus,
                autofocus: true,
                enabled: !_saving,
                onChanged: _addressChanged,
                decoration: InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: border,
                  suffixIcon: _address.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus alamat',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _address.clear();
                            _addressChanged('');
                            _addressFocus.requestFocus();
                          },
                        ),
                ),
              ),
              if (_selected == null) ...[
                const SizedBox(height: 8),
                PlacesDropdown(
                  places: widget.places,
                  query: _address.text,
                  onSelect: _resolve,
                  resolving: _loading,
                  maxHeight: 200,
                ),
              ],
              if (duplicate != null)
                Text(
                  'Lokasi ini sudah tersimpan sebagai “${duplicate.place.name}”.',
                ),
              if (_error != null)
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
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
