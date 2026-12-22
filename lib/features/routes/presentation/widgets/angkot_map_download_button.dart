import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/external_link.dart';

class AngkotMapDownloadButton extends StatefulWidget {
  const AngkotMapDownloadButton({super.key});

  @override
  State<AngkotMapDownloadButton> createState() =>
      _AngkotMapDownloadButtonState();
}

class _AngkotMapDownloadButtonState extends State<AngkotMapDownloadButton> {
  // The public PDF is hosted outside Ngangkot. Keep account headers off it.
  final _client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      responseType: ResponseType.bytes,
    ),
  );
  bool _busy = false;

  @override
  void dispose() {
    _client.close(force: true);
    super.dispose();
  }

  Future<void> _download() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response = await _client.get<Uint8List>(ExternalLink.angkotMap.url);
      if (!mounted) return;
      final bytes = response.data;
      if (bytes == null ||
          !listEquals(bytes.take(5).toList(), '%PDF-'.codeUnits)) {
        throw const FormatException('Berkas peta bukan PDF.');
      }

      final saved = await FilePicker.saveFile(
        fileName: 'Peta-Angkutan-Kota-Bandung-FDTB.pdf',
        mimeType: 'application/pdf',
        bytes: bytes,
      );
      // On web the browser handles the download and returns no file URI.
      if (!mounted || (!kIsWeb && saved == null)) return;
      _notify(
        kIsWeb ? 'Unduhan peta dimulai.' : 'Peta tersimpan di perangkat.',
      );
    } on Exception {
      if (mounted) {
        _notify('Gagal mengunduh peta. Coba lagi atau buka peta di browser.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: _busy ? 'Mengunduh peta…' : 'Unduh peta angkot (PDF)',
      onPressed: _busy ? null : _download,
      icon: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.download_rounded),
    );
  }
}
