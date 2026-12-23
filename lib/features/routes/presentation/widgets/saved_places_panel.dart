import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';

import '../../data/models/navigation_account.dart';
import '../../data/models/place_prediction.dart';
import '../../data/repositories/places_repository.dart';
import '../bloc/saved_places_cubit.dart';
import 'add_place_sheet.dart';
import 'destination_section.dart';

class SavedPlacesPanel extends StatelessWidget {
  const SavedPlacesPanel({
    super.key,
    required this.onSelect,
    this.compact = false,
  });

  final ValueChanged<PlaceSelection> onSelect;
  final bool compact;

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
    final state = context.watch<SavedPlacesCubit>().state;
    final addButton = TextButton.icon(
      onPressed: () => _add(context),
      icon: const Icon(Icons.add, size: 17),
      label: const Text('Tambah'),
    );
    Widget? status;
    if (state.loading) {
      status = const LinearProgressIndicator();
    } else if (state.failed) {
      status = TextButton.icon(
        onPressed: context.read<SavedPlacesCubit>().refresh,
        icon: const Icon(Icons.refresh),
        label: const Text('Gagal memuat. Coba lagi'),
      );
    } else if (state.places.isEmpty) {
      status = const Padding(
        padding: EdgeInsets.all(10),
        child: Text('Belum ada lokasi tersimpan.'),
      );
    }

    if (compact) {
      return DestinationSection(
        title: 'LOKASI TERSIMPAN',
        icon: Icons.bookmark_outline_rounded,
        places: state.places.map((item) => item.place),
        onSelect: onSelect,
        action: addButton,
        status: status,
      );
    }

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
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                bookmark(),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Lokasi tersimpan',
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                addButton,
              ],
            ),
            if (status != null)
              status
            else
              Container(
                margin: const EdgeInsets.only(top: 6),
                decoration: BoxDecoration(
                  border: border,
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
                        contentPadding: const EdgeInsets.only(
                          left: 12,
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
                        trailing: IconButton(
                          tooltip: 'Hapus ${item.place.name}',
                          onPressed: () => _remove(context, item),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: ink,
                          ),
                        ),
                        onTap: () => onSelect(item.place),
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
