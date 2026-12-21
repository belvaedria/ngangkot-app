import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../data/models/navigation_account.dart';
import '../../data/models/place_prediction.dart';
import '../../data/repositories/places_repository.dart';
import '../bloc/saved_places_cubit.dart';
import 'add_place_sheet.dart';

class SavedPlacesPanel extends StatefulWidget {
  const SavedPlacesPanel({
    super.key,
    required this.onSelect,
    this.compact = false,
  });

  final ValueChanged<PlaceDetails> onSelect;
  final bool compact;

  @override
  State<SavedPlacesPanel> createState() => _SavedPlacesPanelState();
}

class _SavedPlacesPanelState extends State<SavedPlacesPanel> {
  int? _opening;

  Future<void> _open(SavedPlace item) async {
    if (_opening != null) return;
    final place = item.place;
    if (place is PlaceDetails) {
      widget.onSelect(place);
      return;
    }
    setState(() => _opening = item.id);
    try {
      final details = await context.read<PlacesRepository>().resolveSavedPlace(
        place as PlaceById,
      );
      if (!mounted ||
          !context.read<SavedPlacesCubit>().state.places.contains(item)) {
        return;
      }
      widget.onSelect(details);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koordinat belum tersedia. Coba lagi nanti.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  Future<void> _add(BuildContext context) async {
    final places = context.read<PlacesRepository>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surface
          : Colors.white,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PointerInterceptor(child: AddPlaceSheet(places: places)),
    );
    if (saved == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Lokasi tersimpan.')));
    }
  }

  Future<void> _remove(BuildContext context, SavedPlace item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus lokasi?'),
        content: Text('Hapus “${item.place.name}” dari lokasi tersimpan?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    try {
      await context.read<SavedPlacesCubit>().remove(item.id);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menghapus lokasi. Coba lagi.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = widget.compact;
    final state = context.watch<SavedPlacesCubit>().state;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final border = Border.all(
      color: dark ? theme.colorScheme.outlineVariant : const Color(0xFFD6E5FF),
    );
    final blue = dark ? theme.colorScheme.primary : const Color(0xFF1769E0);
    final ink = dark ? theme.colorScheme.onSurface : const Color(0xFF102A43);

    Widget bookmark() => Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: dark
            ? theme.colorScheme.primaryContainer
            : const Color(0xFFE3EFFF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.bookmark_outline_rounded, color: blue, size: 20),
    );

    return Material(
      color: dark ? theme.colorScheme.surface : Colors.white,
      shape: RoundedRectangleBorder(
        side: border.top,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 10 : 14),
        child: Column(
          children: [
            Row(
              children: [
                if (!compact) ...[bookmark(), const SizedBox(width: 10)],
                Expanded(
                  child: Text(
                    'Lokasi tersimpan',
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 14 : 16,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _add(context),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            if (state.loading)
              const LinearProgressIndicator()
            else if (state.failed)
              TextButton.icon(
                onPressed: context.read<SavedPlacesCubit>().refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Gagal memuat. Coba lagi'),
              )
            else if (state.places.isEmpty)
              const Padding(
                padding: EdgeInsets.all(10),
                child: Text('Belum ada lokasi tersimpan.'),
              )
            else
              Container(
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  border: compact ? null : border,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    for (final item in state.places) ...[
                      if (item != state.places.first)
                        Divider(
                          height: 1,
                          color: border.top.color,
                          indent: 6,
                          endIndent: 6,
                        ),
                      ListTile(
                        dense: compact,
                        contentPadding: EdgeInsets.only(
                          left: compact ? 0 : 12,
                          right: 4,
                        ),
                        leading: bookmark(),
                        horizontalTitleGap: 10,
                        title: Text(
                          item.place.name,
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          item.place.formattedAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        trailing: _opening == item.id
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : compact
                            ? const Icon(Icons.chevron_right_rounded)
                            : IconButton(
                                tooltip: 'Hapus ${item.place.name}',
                                onPressed: () => _remove(context, item),
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: ink,
                                ),
                              ),
                        onTap: _opening == null ? () => _open(item) : null,
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
