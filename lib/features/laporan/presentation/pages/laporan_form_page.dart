import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/laporan_item.dart';
import '../cubit/laporan_cubit.dart';

class LaporanFormPage extends StatefulWidget {
  const LaporanFormPage({super.key, this.initialItem});

  final LaporanItem? initialItem;

  @override
  State<LaporanFormPage> createState() => _LaporanFormPageState();
}

class _LaporanFormPageState extends State<LaporanFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _judulController;
  late final TextEditingController _isiController;

  Uint8List? _photoBytes;
  String? _photoName;
  bool _picking = false;
  bool _submitting = false;

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    _judulController = TextEditingController(
      text: widget.initialItem?.judul ?? '',
    );
    _isiController = TextEditingController(
      text: widget.initialItem?.isi ?? '',
    );
  }

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() => _picking = true);
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null || !mounted) return;

      final ext = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'gif'].contains(ext)) {
        _showSnack('Format gambar harus JPG, PNG, atau GIF.');
        return;
      }

      final bytes = await file.readAsBytes();
      if (!mounted) return;

      if (bytes.length > 2 * 1024 * 1024) {
        _showSnack('Ukuran gambar maksimal 2 MB.');
        return;
      }

      setState(() {
        _photoBytes = bytes;
        _photoName = file.name;
      });
    } on UnimplementedError {
      if (mounted) {
        _showSnack(
          'Plugin pilih foto belum termuat. Stop (q) lalu jalankan ulang flutter run.',
        );
      }
    } catch (error) {
      if (mounted) _showSnack('Gagal memilih foto: $error');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final cubit = context.read<LaporanCubit>();

    final ok = _isEditing
        ? await cubit.updateLaporan(
            id: widget.initialItem!.id,
            judul: _judulController.text,
            isi: _isiController.text,
            photoBytes: _photoBytes,
            photoName: _photoName,
          )
        : await cubit.createLaporan(
            judul: _judulController.text,
            isi: _isiController.text,
            photoBytes: _photoBytes,
            photoName: _photoName,
          );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      final msg = cubit.state.errorMessage ?? 'Gagal menyimpan laporan.';
      _showSnack(msg);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final inputBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textPrimary = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    const brandBlue = Color(0xFF2563EB);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: pageBg,
        foregroundColor: textPrimary,
        elevation: 0,
        title: Text(_isEditing ? 'Edit Laporan' : 'Buat Laporan Baru'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: border),
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Judul Laporan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _judulController,
                      style: TextStyle(color: textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Mis. Ongkos melebihi tarif jarak dekat',
                        hintStyle: TextStyle(color: textSecondary),
                        filled: true,
                        fillColor: inputBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: brandBlue,
                            width: 1.8,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.isEmpty) return 'Judul laporan wajib diisi.';
                        if (text.length > 255) {
                          return 'Judul laporan maksimal 255 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Isi Keluhan',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _isiController,
                      minLines: 4,
                      maxLines: 7,
                      style: TextStyle(color: textPrimary),
                      decoration: InputDecoration(
                        hintText:
                            'Jelaskan kejadian, rute/trayek, atau kendala yang kamu alami (minimal 20 karakter)...',
                        hintStyle: TextStyle(color: textSecondary),
                        filled: true,
                        fillColor: inputBg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: brandBlue,
                            width: 1.8,
                          ),
                        ),
                      ),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        if (text.isEmpty) return 'Isi laporan wajib diisi.';
                        if (text.length < 20) {
                          return 'Isi laporan minimal 20 karakter.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Foto Bukti (Opsional, maks. 2 MB)',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_photoBytes != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          _photoBytes!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ] else if (widget.initialItem?.buktiFotoUrl != null &&
                        widget.initialItem!.buktiFotoUrl!.trim().isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 160,
                          width: double.infinity,
                          color: inputBg,
                          child: Image.network(
                            widget.initialItem!.buktiFotoUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Text(
                                'Foto bukti tersimpan',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Foto bukti tersimpan. Pilih foto baru jika ingin mengganti.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _picking || _submitting
                                ? null
                                : _pickPhoto,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: brandBlue,
                              side: BorderSide(color: border),
                              padding: const EdgeInsets.symmetric(
                                vertical: 13,
                                horizontal: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: Text(
                              _photoName ??
                                  ((widget.initialItem?.buktiFotoUrl ?? '')
                                          .isNotEmpty
                                      ? 'Ganti Foto Bukti'
                                      : 'Pilih Foto Bukti'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (_photoName != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Hapus foto',
                            onPressed: () {
                              setState(() {
                                _photoBytes = null;
                                _photoName = null;
                              });
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _submitting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: brandBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEditing
                                  ? 'Simpan Perubahan'
                                  : 'Kirim Laporan',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
