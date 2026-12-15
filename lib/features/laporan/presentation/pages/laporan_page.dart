import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/data/auth_repository.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../auth/presentation/cubit/auth_state.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../auth/presentation/pages/register_page.dart';
import '../../data/laporan_repository.dart';
import '../../data/models/laporan_item.dart';
import '../cubit/laporan_cubit.dart';
import '../cubit/laporan_state.dart';
import 'laporan_form_page.dart';

class _LaporanPalette {
  const _LaporanPalette({
    required this.isDark,
    required this.pageBg,
    required this.cardBg,
    required this.border,
    required this.brandBlue,
    required this.softBlueBg,
    required this.softBlueBorder,
    required this.softBlueText,
    required this.chipBg,
    required this.chipText,
    required this.textPrimary,
    required this.textSecondary,
  });

  final bool isDark;
  final Color pageBg;
  final Color cardBg;
  final Color border;
  final Color brandBlue;
  final Color softBlueBg;
  final Color softBlueBorder;
  final Color softBlueText;
  final Color chipBg;
  final Color chipText;
  final Color textPrimary;
  final Color textSecondary;

  factory _LaporanPalette.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return _LaporanPalette(
        isDark: true,
        pageBg: const Color(0xFF0F172A),
        cardBg: const Color(0xFF1E293B),
        border: const Color(0xFF334155),
        brandBlue: const Color(0xFF2563EB),
        softBlueBg: const Color(0xFF1E3A8A).withValues(alpha: .45),
        softBlueBorder: const Color(0xFF3B82F6),
        softBlueText: const Color(0xFF93C5FD),
        chipBg: const Color(0xFF0F172A),
        chipText: const Color(0xFFCBD5E1),
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFF94A3B8),
      );
    }

    return const _LaporanPalette(
      isDark: false,
      pageBg: Color(0xFFF8FAFC),
      cardBg: Color(0xFFFFFFFF),
      border: Color(0xFFE2E8F0),
      brandBlue: Color(0xFF2563EB),
      softBlueBg: Color(0xFFEFF6FF),
      softBlueBorder: Color(0xFFBFDBFE),
      softBlueText: Color(0xFF1D4ED8),
      chipBg: Color(0xFFF1F5F9),
      chipText: Color(0xFF334155),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
    );
  }
}

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  AuthCubit? _ownedAuthCubit;
  LaporanCubit? _ownedLaporanCubit;
  late final AuthCubit _authCubit;
  late final LaporanCubit _laporanCubit;

  @override
  void initState() {
    super.initState();
    final apiClient = ApiClient();
    try {
      _authCubit = context.read<AuthCubit>();
    } on ProviderNotFoundException {
      _ownedAuthCubit = AuthCubit(
        repository: AuthRepository(apiClient: apiClient),
      );
      _authCubit = _ownedAuthCubit!;
    }

    try {
      _laporanCubit = context.read<LaporanCubit>();
    } on ProviderNotFoundException {
      _ownedLaporanCubit = LaporanCubit(
        repository: LaporanRepository(apiClient: apiClient),
      );
      _laporanCubit = _ownedLaporanCubit!;
    }

    _laporanCubit.initialize(
      isAuthenticated: _authCubit.state.isAuthenticated,
    );
  }

  @override
  void dispose() {
    _ownedAuthCubit?.close();
    _ownedLaporanCubit?.close();
    super.dispose();
  }

  Future<void> _openLogin() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _authCubit,
          child: const LoginPage(),
        ),
      ),
    );
    if (result == true && mounted) {
      await _laporanCubit.refresh(isAuthenticated: true);
    }
  }

  Future<void> _openRegister() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _authCubit,
          child: const RegisterPage(),
        ),
      ),
    );
    if (result == true && mounted) {
      await _laporanCubit.refresh(isAuthenticated: true);
    }
  }

  Future<void> _openForm([LaporanItem? item]) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: _laporanCubit,
          child: LaporanFormPage(initialItem: item),
        ),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              item == null
                  ? 'Laporan berhasil dikirim!'
                  : 'Laporan berhasil diperbarui.',
            ),
          ),
        );
    }
  }

  Future<void> _confirmDelete(LaporanItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus laporan?'),
        content: Text(
          'Laporan "${item.judul}" akan dihapus permanen dan tidak bisa dikembalikan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final ok = await _laporanCubit.deleteLaporan(item.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                ok
                    ? 'Laporan berhasil dihapus.'
                    : (_laporanCubit.state.errorMessage ?? 'Gagal menghapus.'),
              ),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _LaporanPalette.of(context);

    return BlocListener<AuthCubit, AuthState>(
      bloc: _authCubit,
      listener: (context, authState) {
        if (authState.isAuthenticated) {
          _laporanCubit.refresh(isAuthenticated: true);
        } else {
          _laporanCubit.handleLoggedOut();
        }
      },
      child: BlocBuilder<AuthCubit, AuthState>(
        bloc: _authCubit,
        builder: (context, authState) {
          return BlocBuilder<LaporanCubit, LaporanState>(
            bloc: _laporanCubit,
            builder: (context, state) {
              return ColoredBox(
                color: palette.pageBg,
                child: SafeArea(
                  bottom: false,
                  child: Column(
                    children: [
                      _buildHeader(context, palette, authState, state),
                      if (state.isRefreshing)
                        LinearProgressIndicator(
                          minHeight: 2,
                          color: palette.brandBlue,
                          backgroundColor: palette.softBlueBg,
                        ),
                      Expanded(
                        child: RefreshIndicator(
                          color: palette.brandBlue,
                          onRefresh: () => _laporanCubit.refresh(
                            isAuthenticated: authState.isAuthenticated,
                          ),
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 1100,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _buildTopHero(
                                      context,
                                      palette,
                                      authState,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildTabs(context, palette, state),
                                    if (state.statusNote != null) ...[
                                      const SizedBox(height: 12),
                                      _InfoBanner(
                                        message: state.statusNote!,
                                        palette: palette,
                                      ),
                                    ],
                                    const SizedBox(height: 16),
                                    if (state.activeTab == LaporanTab.saya)
                                      _buildOwnTab(
                                        context,
                                        palette,
                                        authState,
                                        state,
                                      )
                                    else
                                      _buildPublicTab(
                                        context,
                                        palette,
                                        authState,
                                        state,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    _LaporanPalette palette,
    AuthState authState,
    LaporanState state,
  ) {
    final theme = Theme.of(context);
    final isOnline = state.fromApi;
    final badgeBg = isOnline
        ? (palette.isDark
            ? const Color(0xFF064E3B)
            : const Color(0xFFECFDF5))
        : (palette.isDark
            ? const Color(0xFF78350F)
            : const Color(0xFFFFFBEB));
    final badgeFg = isOnline
        ? (palette.isDark
            ? const Color(0xFF6EE7B7)
            : const Color(0xFF047857))
        : (palette.isDark
            ? const Color(0xFFFCD34D)
            : const Color(0xFFB45309));

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 12, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Kembali ke Beranda',
            onPressed: widget.onBack,
            color: palette.textPrimary,
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              'Pelaporan Layanan',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isOnline
                      ? Icons.cloud_done_outlined
                      : Icons.storage_rounded,
                  size: 14,
                  color: badgeFg,
                ),
                const SizedBox(width: 5),
                Text(
                  state.isRefreshing
                      ? 'Sinkron...'
                      : isOnline
                      ? 'Online'
                      : 'Lokal',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: badgeFg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Segarkan laporan',
            onPressed: state.isRefreshing
                ? null
                : () => _laporanCubit.refresh(
                    isAuthenticated: authState.isAuthenticated,
                  ),
            color: palette.textPrimary,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildTopHero(
    BuildContext context,
    _LaporanPalette palette,
    AuthState authState,
  ) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.softBlueBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.report_problem_outlined,
                  color: palette.brandBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pelaporan Layanan',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      'Telusuri laporan yang sudah ada atau pantau riwayat laporanmu.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (authState.isAuthenticated) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: palette.pageBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: palette.brandBlue,
                    child: Text(
                      authState.user!.name.isNotEmpty
                          ? authState.user!.name[0].toUpperCase()
                          : 'W',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          authState.user!.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        Text(
                          authState.user!.email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _authCubit.logout,
                    child: const Text('Keluar'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _openForm(),
              style: FilledButton.styleFrom(
                backgroundColor: palette.brandBlue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Buat Laporan Baru',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTabs(
    BuildContext context,
    _LaporanPalette palette,
    LaporanState state,
  ) {
    final tabs = <({LaporanTab tab, String label})>[
      (tab: LaporanTab.saya, label: 'Laporan Saya'),
      (tab: LaporanTab.publik, label: 'Laporan Publik'),
    ];

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          for (final item in tabs)
            Expanded(
              child: GestureDetector(
                onTap: () => _laporanCubit.selectTab(item.tab),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: state.activeTab == item.tab
                        ? palette.brandBlue
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: state.activeTab == item.tab
                            ? Colors.white
                            : palette.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOwnTab(
    BuildContext context,
    _LaporanPalette palette,
    AuthState authState,
    LaporanState state,
  ) {
    final theme = Theme.of(context);

    if (!authState.isAuthenticated) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.softBlueBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_person_outlined,
                color: palette.brandBlue,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Masuk untuk Melihat & Mengirim Laporan',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Gunakan akun Ngangkot yang sama dengan web, atau lihat tab '
              'Laporan Publik terlebih dahulu tanpa login.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _openLogin,
              style: FilledButton.styleFrom(
                backgroundColor: palette.brandBlue,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Masuk Sekarang',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _openRegister,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.brandBlue,
                side: BorderSide(color: palette.border),
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Daftar Akun Baru',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
    }

    final items = state.filteredOwnReports;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildSummaryCards(context, palette, state.summary),
        const SizedBox(height: 16),
        _buildOwnCategoryChips(context, palette, state),
        const SizedBox(height: 16),
        if (state.isLoading && items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: CircularProgressIndicator(color: palette.brandBlue),
            ),
          )
        else if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: palette.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 42,
                  color: palette.textSecondary,
                ),
                const SizedBox(height: 10),
                Text(
                  'Belum ada laporan',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Tekan Buat Laporan Baru untuk menyampaikan keluhan perjalanan.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _OwnLaporanCard(
              item: items[i],
              palette: palette,
              onDetail: () => _showDetailModal(context, items[i], palette),
              onEdit: items[i].canEdit ? () => _openForm(items[i]) : null,
              onDelete:
                  items[i].canEdit ? () => _confirmDelete(items[i]) : null,
            ),
          ],
      ],
    );
  }

  Widget _buildSummaryCards(
    BuildContext context,
    _LaporanPalette palette,
    LaporanSummary summary,
  ) {
    final theme = Theme.of(context);
    final cards = <({String label, int count, Color accent})>[
      (
        label: 'Menunggu',
        count: summary.pending,
        accent: palette.isDark
            ? const Color(0xFFFCD34D)
            : const Color(0xFFD97706),
      ),
      (
        label: 'Diproses',
        count: summary.diproses,
        accent: palette.brandBlue,
      ),
      (
        label: 'Selesai',
        count: summary.selesai,
        accent: palette.isDark
            ? const Color(0xFF6EE7B7)
            : const Color(0xFF047857),
      ),
    ];

    return Row(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${cards[i].count}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cards[i].accent,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      cards[i].label,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOwnCategoryChips(
    BuildContext context,
    _LaporanPalette palette,
    LaporanState state,
  ) {
    final theme = Theme.of(context);
    final filters = <({String? code, String label})>[
      (code: null, label: 'Semua'),
      (code: 'tarif', label: 'Tarif'),
      (code: 'perilaku_pengemudi', label: 'Perilaku Pengemudi'),
      (code: 'waktu_ngetem', label: 'Waktu Ngetem'),
      (code: 'kondisi_kendaraan', label: 'Kondisi Kendaraan'),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final filter in filters)
          ChoiceChip(
            label: Text(filter.label, overflow: TextOverflow.ellipsis),
            selected: state.selectedOwnCategory == filter.code,
            showCheckmark: false,
            backgroundColor: palette.chipBg,
            selectedColor: palette.softBlueBg,
            labelStyle: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: state.selectedOwnCategory == filter.code
                  ? palette.softBlueText
                  : palette.chipText,
            ),
            shape: const StadiumBorder(),
            side: BorderSide(
              color: state.selectedOwnCategory == filter.code
                  ? palette.softBlueBorder
                  : Colors.transparent,
            ),
            onSelected: (_) => _laporanCubit.selectOwnCategory(filter.code),
          ),
      ],
    );
  }

  Widget _buildPublicTab(
    BuildContext context,
    _LaporanPalette palette,
    AuthState authState,
    LaporanState state,
  ) {
    final theme = Theme.of(context);
    final selectedCode = state.selectedPublicCategory;
    final categories = state.publicCategories.isNotEmpty
        ? state.publicCategories
        : LaporanRepository.defaultPublicCategories;

    if (selectedCode == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: palette.cardBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Kategori Masalah',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Lihat laporan dan tanggapan yang sudah ada berdasarkan kategori '
              'sebelum membuat laporan baru.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < categories.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _PublicCategoryCard(
                info: categories[i],
                palette: palette,
                onTap: () =>
                    _laporanCubit.selectPublicCategory(categories[i].code),
              ),
            ],
          ],
        ),
      );
    }

    final activeInfo = categories.firstWhere(
      (item) => item.code == selectedCode,
      orElse: () => LaporanCategoryInfo(
        code: selectedCode,
        label: selectedCode,
        description: '',
        total: 0,
      ),
    );
    final items = state.filteredPublicReports;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _laporanCubit.selectPublicCategory(null),
              style: TextButton.styleFrom(
                foregroundColor: palette.brandBlue,
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Kembali ke Kategori'),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Laporan Kategori ${activeInfo.label}',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Menampilkan seluruh laporan penumpang secara anonim (identitas pelapor disembunyikan).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.softBlueBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.softBlueBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Sudah menemukan jawaban dari tanggapan di bawah? Jika masih berbeda, buat laporan baru.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.softBlueText,
                    ),
                  ),
                ),
                if (authState.isAuthenticated) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => _openForm(),
                    child: const Text('Buat Baru'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Belum ada laporan pada kategori ${activeInfo.label}.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
            )
          else
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              _PublicLaporanCard(item: items[i], palette: palette),
            ],
        ],
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.message, required this.palette});

  final String message;
  final _LaporanPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.softBlueBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.softBlueBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: palette.brandBlue,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: palette.softBlueText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _categoryIcon(String code) => switch (code) {
  'tarif' => Icons.account_balance_wallet_outlined,
  'perilaku_pengemudi' => Icons.person_outline_rounded,
  'waktu_ngetem' => Icons.schedule_rounded,
  'kondisi_kendaraan' => Icons.directions_bus_outlined,
  _ => Icons.label_outline_rounded,
};

Color _categoryAccent(String code, bool isDark) => switch (code) {
  'tarif' => isDark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
  'perilaku_pengemudi' =>
    isDark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB),
  'waktu_ngetem' =>
    isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED),
  'kondisi_kendaraan' =>
    isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
  _ => isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
};

({Color bg, Color fg}) _statusBadgeColors(String status, bool isDark) {
  return switch (status) {
    'selesai' => (
      bg: isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5),
      fg: isDark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
    ),
    'diproses' => (
      bg: isDark ? const Color(0xFF1E3A8A) : const Color(0xFFEFF6FF),
      fg: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
    ),
    _ => (
      bg: isDark ? const Color(0xFF78350F) : const Color(0xFFFFFBEB),
      fg: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
    ),
  };
}

class _PublicCategoryCard extends StatelessWidget {
  const _PublicCategoryCard({
    required this.info,
    required this.palette,
    required this.onTap,
  });

  final LaporanCategoryInfo info;
  final _LaporanPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = _categoryAccent(info.code, palette.isDark);

    return Material(
      color: palette.pageBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: palette.isDark ? .18 : .1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(_categoryIcon(info.code), color: accent, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            info.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.cardBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.border),
                          ),
                          child: Text(
                            '${info.total} laporan',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      info.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${info.answeredCount} sudah ditanggapi',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF059669),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: palette.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PublicLaporanCard extends StatelessWidget {
  const _PublicLaporanCard({required this.item, required this.palette});

  final LaporanItem item;
  final _LaporanPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = _statusBadgeColors(item.status, palette.isDark);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.pageBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: badge.bg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.statusLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: badge.fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                item.pelapor,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.judul,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.isi,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textSecondary,
              height: 1.5,
            ),
          ),
          if (item.tanggapanAdmin != null &&
              item.tanggapanAdmin!.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.softBlueBorder),
              ),
              child: Text(
                'Tanggapan Admin: ${item.tanggapanAdmin}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.textPrimary,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OwnLaporanCard extends StatelessWidget {
  const _OwnLaporanCard({
    required this.item,
    required this.palette,
    required this.onDetail,
    this.onEdit,
    this.onDelete,
  });

  final LaporanItem item;
  final _LaporanPalette palette;
  final VoidCallback onDetail;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badge = _statusBadgeColors(item.status, palette.isDark);

    return Material(
      color: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDetail,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badge.bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.statusLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badge.fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.kategoriLabel != null &&
                      item.kategoriLabel!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.softBlueBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.kategoriLabel!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.softBlueText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.judul,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.isi,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                  height: 1.5,
                ),
              ),
              if (item.buktiFotoUrl != null &&
                  item.buktiFotoUrl!.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                _LaporanPhotoPreview(
                  imageUrl: item.buktiFotoUrl!,
                  height: 150,
                  palette: palette,
                ),
              ],
              if (item.tanggapanAdmin != null &&
                  item.tanggapanAdmin!.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: palette.softBlueBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Tanggapan Admin: ${item.tanggapanAdmin}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.softBlueText,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: onDetail,
                    style: TextButton.styleFrom(
                      foregroundColor: palette.brandBlue,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text('Detail'),
                  ),
                  if (onEdit != null)
                    TextButton(
                      onPressed: onEdit,
                      style: TextButton.styleFrom(
                        foregroundColor: palette.textPrimary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('Edit'),
                    ),
                  if (onDelete != null)
                    TextButton(
                      onPressed: onDelete,
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text('Hapus'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showDetailModal(
  BuildContext context,
  LaporanItem item,
  _LaporanPalette outerPalette,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: outerPalette.cardBg,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (context) {
      final theme = Theme.of(context);
      final palette = _LaporanPalette.of(context);
      final badge = _statusBadgeColors(item.status, palette.isDark);

      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          32 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badge.bg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    item.statusLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: badge.fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (item.kategoriLabel != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.softBlueBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      item.kategoriLabel!,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.softBlueText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                IconButton(
                  tooltip: 'Tutup detail',
                  onPressed: () => Navigator.pop(context),
                  color: palette.textPrimary,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SelectableText(
              item.judul,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            SelectableText(
              item.isi,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: palette.textPrimary,
                height: 1.65,
              ),
            ),
            if (item.buktiFotoUrl != null &&
                item.buktiFotoUrl!.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              _LaporanPhotoPreview(
                imageUrl: item.buktiFotoUrl!,
                height: 220,
                palette: palette,
              ),
            ],
            if (item.tanggapanAdmin != null &&
                item.tanggapanAdmin!.trim().isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: palette.softBlueBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.softBlueBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tanggapan Admin',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.softBlueText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      item.tanggapanAdmin!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: palette.textPrimary,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _LaporanPhotoPreview extends StatelessWidget {
  const _LaporanPhotoPreview({
    required this.imageUrl,
    required this.height,
    required this.palette,
  });

  final String imageUrl;
  final double height;
  final _LaporanPalette palette;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: palette.pageBg,
          border: Border.all(color: palette.border),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Image.network(
          imageUrl,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.brandBlue,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.image_outlined,
                    size: 18,
                    color: palette.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Foto bukti terlampir',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
