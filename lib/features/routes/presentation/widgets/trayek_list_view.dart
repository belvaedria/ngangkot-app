import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/external_link.dart';
import '../bloc/trayek_bloc.dart';
import '../bloc/trayek_event.dart';
import '../bloc/trayek_state.dart';
import '../pages/trayek_detail_page.dart';
import '../route_colors.dart';

class TrayekListView extends StatelessWidget {
  const TrayekListView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrayekBloc, TrayekState>(
      builder: (context, state) {
        if (state is TrayekInitial || state is TrayekLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is TrayekError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 44),
                  const SizedBox(height: 12),
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      context.read<TrayekBloc>().add(const TrayekRequested());
                    },
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is TrayekLoaded) {
          if (state.trayeks.isEmpty) {
            return const Center(child: Text('Belum ada data trayek.'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: state.trayeks.length + 1,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              if (index == state.trayeks.length) {
                return const _TrayekSource();
              }
              final trayek = state.trayeks[index];
              final badgeColor = trayekColor(trayek.warnaAngkot);

              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: badgeColor,
                    foregroundColor: textOnTrayek(badgeColor),
                    child: Text(
                      trayek.kodeTrayek.length >= 2
                          ? trayek.kodeTrayek.substring(
                              trayek.kodeTrayek.length - 2,
                            )
                          : trayek.kodeTrayek,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    trayek.namaTrayek,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => TrayekDetailPage(initialTrayek: trayek),
                      ),
                    );
                  },
                ),
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}

class _TrayekSource extends StatelessWidget {
  const _TrayekSource();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Center(
      child: TextButton(
        style: TextButton.styleFrom(
          foregroundColor: color,
          textStyle: theme.textTheme.bodySmall,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        ),
        onPressed: () => ExternalLink.transportForBandung.open(context),
        child: const Column(
          children: [
            Text('Sumber informasi trayek'),
            SizedBox(height: 3),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 3,
              children: [
                Text(
                  'Transport for Bandung (FDTB)',
                  style: TextStyle(decoration: TextDecoration.underline),
                ),
                Icon(Icons.north_east_rounded, size: 14),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
