import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/navigation_account.dart';
import '../bloc/navigasi_bloc.dart';
import 'navigasi_page.dart';

class SearchHistoryPage extends StatefulWidget {
  const SearchHistoryPage({super.key});

  @override
  State<SearchHistoryPage> createState() => _SearchHistoryPageState();
}

class _SearchHistoryPageState extends State<SearchHistoryPage> {
  final _entries = <SearchEntry>[];
  int? _before;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
      if (reset) {
        _entries.clear();
        _before = null;
      }
    });
    try {
      final page = await context.read<NavigasiBloc>().repository.history(
        before: _before,
      );
      if (!mounted) return;
      setState(() {
        _entries.addAll(page.entries);
        _before = page.nextBefore;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _open(SearchEntry entry) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => NavigasiPage(
          initialSearch: entry.route,
          onBack: () => Navigator.pop(context),
        ),
      ),
    );
    if (mounted) await _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    String twoDigits(int number) => number.toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat perjalanan')),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _load(reset: true),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: _entries.length + 1,
            itemBuilder: (context, index) {
              if (index == _entries.length) {
                if (_loading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_failed || _before != null) {
                  return TextButton(
                    onPressed: _load,
                    child: Text(
                      _failed ? 'Gagal memuat. Coba lagi' : 'Muat lebih banyak',
                    ),
                  );
                }
                if (_entries.isEmpty) {
                  return const Center(
                    child: Text('Belum ada riwayat perjalanan.'),
                  );
                }
                return const SizedBox.shrink();
              }
              final item = _entries[index];
              final date = item.createdAt;
              Widget point(IconData icon, String title, Color color) => Row(
                children: [
                  Icon(icon, color: color, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              );
              return Card.outlined(
                color: dark ? colors.surface : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: dark
                        ? colors.outlineVariant
                        : const Color(0xFFD6E5FF),
                  ),
                ),
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${twoDigits(date.day)}/${twoDigits(date.month)}/${date.year} · ${twoDigits(date.hour)}.${twoDigits(date.minute)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      point(
                        Icons.trip_origin,
                        item.route.namaAsal ?? 'Lokasi Anda',
                        colors.primary,
                      ),
                      const SizedBox(height: 6),
                      point(
                        Icons.location_on_outlined,
                        item.route.namaTujuan ?? 'Tujuan',
                        colors.error,
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _open(item),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
