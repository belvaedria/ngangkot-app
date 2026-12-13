import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../data/education_repository.dart';
import '../../data/models/education_article.dart';
import '../cubit/education_cubit.dart';
import '../cubit/education_state.dart';

class _EduPalette {
  const _EduPalette({
    required this.isDark,
    required this.pageBg,
    required this.cardBg,
    required this.inputBg,
    required this.border,
    required this.brandBlue,
    required this.softBlueBg,
    required this.softBlueBorder,
    required this.softBlueText,
    required this.chipBg,
    required this.chipText,
    required this.textPrimary,
    required this.textSecondary,
    required this.offlineBannerBg,
    required this.offlineBannerText,
  });

  final bool isDark;
  final Color pageBg;
  final Color cardBg;
  final Color inputBg;
  final Color border;
  final Color brandBlue;
  final Color softBlueBg;
  final Color softBlueBorder;
  final Color softBlueText;
  final Color chipBg;
  final Color chipText;
  final Color textPrimary;
  final Color textSecondary;
  final Color offlineBannerBg;
  final Color offlineBannerText;

  factory _EduPalette.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return _EduPalette(
        isDark: true,
        pageBg: const Color(0xFF0F172A),
        cardBg: const Color(0xFF1E293B),
        inputBg: const Color(0xFF0F172A),
        border: const Color(0xFF334155),
        brandBlue: const Color(0xFF2563EB),
        softBlueBg: const Color(0xFF1E3A8A).withValues(alpha: .45),
        softBlueBorder: const Color(0xFF3B82F6),
        softBlueText: const Color(0xFF93C5FD),
        chipBg: const Color(0xFF0F172A),
        chipText: const Color(0xFFCBD5E1),
        textPrimary: const Color(0xFFF8FAFC),
        textSecondary: const Color(0xFF94A3B8),
        offlineBannerBg: const Color(0xFF1E3A8A).withValues(alpha: .35),
        offlineBannerText: const Color(0xFFBFDBFE),
      );
    }

    return const _EduPalette(
      isDark: false,
      pageBg: Color(0xFFF8FAFC),
      cardBg: Color(0xFFFFFFFF),
      inputBg: Color(0xFFFFFFFF),
      border: Color(0xFFE2E8F0),
      brandBlue: Color(0xFF2563EB),
      softBlueBg: Color(0xFFEFF6FF),
      softBlueBorder: Color(0xFFBFDBFE),
      softBlueText: Color(0xFF1D4ED8),
      chipBg: Color(0xFFF1F5F9),
      chipText: Color(0xFF334155),
      textPrimary: Color(0xFF0F172A),
      textSecondary: Color(0xFF475569),
      offlineBannerBg: Color(0xFFEFF6FF),
      offlineBannerText: Color(0xFF1E40AF),
    );
  }
}

class EducationPage extends StatefulWidget {
  const EducationPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  final _searchController = TextEditingController();
  EducationCubit? _ownedCubit;
  late final EducationCubit _cubit;

  static const _topicChips = <({String label, String keyword})>[
    (label: 'Semua', keyword: ''),
    (label: 'Tarif & Ongkos', keyword: 'tarif'),
    (label: 'Pemula', keyword: 'pemula'),
    (label: 'Keamanan', keyword: 'keamanan'),
    (label: 'Jam Sibuk', keyword: 'jam sibuk'),
    (label: 'Sistem Estafet', keyword: 'estafet'),
    (label: 'Barang', keyword: 'barang'),
  ];

  @override
  void initState() {
    super.initState();
    try {
      _cubit = context.read<EducationCubit>();
    } on ProviderNotFoundException {
      _ownedCubit = EducationCubit(
        repository: EducationRepository(apiClient: ApiClient()),
      );
      _cubit = _ownedCubit!;
    }
    _cubit.initialize();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedCubit?.close();
    super.dispose();
  }

  void _syncSearchController(String query) {
    if (_searchController.text != query) {
      _searchController.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = _EduPalette.of(context);

    return BlocConsumer<EducationCubit, EducationState>(
      bloc: _cubit,
      listener: (context, state) {
        _syncSearchController(state.query);
      },
      builder: (context, state) {
        final cubit = _cubit;
        final articles = state.filteredArticles;
        final query = state.query.trim();

        return ColoredBox(
          color: palette.pageBg,
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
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
                          'Pusat Edukasi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      _SyncBadge(
                        dataSource: state.dataSource,
                        isRefreshing: state.isRefreshing,
                      ),
                      IconButton(
                        tooltip: 'Segarkan materi',
                        onPressed: state.isRefreshing ? null : cubit.refresh,
                        color: palette.textPrimary,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                ),
                if (state.isRefreshing)
                  LinearProgressIndicator(
                    minHeight: 2,
                    color: palette.brandBlue,
                    backgroundColor: palette.softBlueBg,
                  ),
                Expanded(
                  child: RefreshIndicator(
                    color: palette.brandBlue,
                    onRefresh: cubit.refresh,
                    child: SingleChildScrollView(
                      key: const PageStorageKey('education-scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeroCard(context, palette, cubit, state),
                              const SizedBox(height: 20),
                              _buildQuickSummarySection(context, palette),
                              const SizedBox(height: 20),
                              _buildCategoryTabs(context, palette, cubit, state),
                              if (state.statusNote != null) ...[
                                const SizedBox(height: 12),
                                _OfflineBanner(
                                  message: state.statusNote!,
                                  palette: palette,
                                ),
                              ],
                              const SizedBox(height: 16),
                              if (state.isLoading && articles.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 48,
                                  ),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: palette.brandBlue,
                                    ),
                                  ),
                                )
                              else if (articles.isEmpty)
                                _buildEmptyState(
                                  context,
                                  palette,
                                  hasQuery: query.isNotEmpty,
                                  onReset: cubit.clearSearch,
                                )
                              else if (state.selectedCategory ==
                                  EducationCategory.faq)
                                _FaqAccordionList(
                                  items: articles,
                                  palette: palette,
                                  expandedIds: state.expandedFaqIds,
                                  onToggle: cubit.toggleFaq,
                                )
                              else
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    final columns = constraints.maxWidth >= 960
                                        ? 3
                                        : constraints.maxWidth >= 600
                                        ? 2
                                        : 1;
                                    final width =
                                        (constraints.maxWidth -
                                            16 * (columns - 1)) /
                                        columns;
                                    return Wrap(
                                      spacing: 16,
                                      runSpacing: 16,
                                      children: [
                                        for (final article in articles)
                                          SizedBox(
                                            width: width,
                                            child: _ArticleCard(
                                              article: article,
                                              palette: palette,
                                              onOpen: () =>
                                                  _openArticle(context, article),
                                            ),
                                          ),
                                      ],
                                    );
                                  },
                                ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.center,
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    'Tersimpan lokal untuk akses cepat saat offline.',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.textSecondary,
                                    ),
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
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    _EduPalette palette,
    EducationCubit cubit,
    EducationState state,
  ) {
    final theme = Theme.of(context);
    final currentQuery = state.query.trim().toLowerCase();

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
                  Icons.auto_stories_rounded,
                  color: palette.brandBlue,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Pusat Edukasi Ngangkot',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Temukan tips berguna, panduan perjalanan, dan jawaban seputar '
            'angkot Bandung agar perjalanan lebih aman dan nyaman.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textSecondary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: cubit.updateQuery,
            textInputAction: TextInputAction.search,
            style: TextStyle(color: palette.textPrimary),
            decoration: InputDecoration(
              hintText: 'Cari jawaban seputar angkot... (mis. tarif, estafet)',
              hintStyle: TextStyle(color: palette.textSecondary),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: palette.textSecondary,
              ),
              suffixIcon: state.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: cubit.clearSearch,
                      color: palette.textSecondary,
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: palette.inputBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: palette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(color: palette.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide(
                  color: palette.brandBlue,
                  width: 1.8,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Topik populer:',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              for (final chip in _topicChips)
                ChoiceChip(
                  label: Text(
                    chip.label,
                    overflow: TextOverflow.ellipsis,
                  ),
                  selected: chip.keyword.isEmpty
                      ? currentQuery.isEmpty
                      : currentQuery == chip.keyword,
                  showCheckmark: false,
                  backgroundColor: palette.chipBg,
                  selectedColor: palette.softBlueBg,
                  labelStyle: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: (chip.keyword.isEmpty
                            ? currentQuery.isEmpty
                            : currentQuery == chip.keyword)
                        ? palette.softBlueText
                        : palette.chipText,
                  ),
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: (chip.keyword.isEmpty
                            ? currentQuery.isEmpty
                            : currentQuery == chip.keyword)
                        ? palette.softBlueBorder
                        : Colors.transparent,
                  ),
                  onSelected: (_) => cubit.selectTopicChip(chip.keyword),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSummarySection(
    BuildContext context,
    _EduPalette palette,
  ) {
    final theme = Theme.of(context);
    final dark = palette.isDark;

    final cards = <({
      IconData icon,
      Color accent,
      String label,
      String value,
      String note,
    })>[
      (
        icon: Icons.account_balance_wallet_outlined,
        accent: dark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB),
        label: 'Perkiraan Tarif',
        value: 'Rp3.000 – Rp5.000',
        note: 'Perkiraan sesuai jarak, siapkan uang pecahan kecil.',
      ),
      (
        icon: Icons.schedule_rounded,
        accent: dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
        label: 'Jam Operasional Umum',
        value: '05.00 – 20.00 WIB',
        note: 'Jam sibuk pagi 06.30–08.30 & sore 16.30–18.30 WIB.',
      ),
      (
        icon: Icons.payments_outlined,
        accent: dark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
        label: 'Cara Bayar & Turun',
        value: 'Estafet & "Kiri, Bang!"',
        note: 'Bayar saat turun lewat penumpang depan, ketuk kaca sopan.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RINGKASAN CEPAT NAIK ANGKOT BANDUNG',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 780 ? 3 : 1;
            final width =
                (constraints.maxWidth - 12 * (columns - 1)) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final item in cards)
                  SizedBox(
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: item.accent.withValues(
                                alpha: dark ? .18 : .1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(item.icon, color: item.accent, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.value,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.note,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildCategoryTabs(
    BuildContext context,
    _EduPalette palette,
    EducationCubit cubit,
    EducationState state,
  ) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          for (final category in EducationCategory.values)
            Expanded(
              child: GestureDetector(
                onTap: () => cubit.selectCategory(category),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: category == state.selectedCategory
                        ? palette.brandBlue
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      category.label,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: category == state.selectedCategory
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

  Widget _buildEmptyState(
    BuildContext context,
    _EduPalette palette, {
    required bool hasQuery,
    required VoidCallback onReset,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 48,
            color: palette.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            'Materi tidak ditemukan',
            style: theme.textTheme.titleMedium?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            hasQuery
                ? 'Coba kata kunci lain atau tampilkan semua materi.'
                : 'Belum ada materi pada kategori ini.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textSecondary,
            ),
          ),
          if (hasQuery) ...[
            const SizedBox(height: 8),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: palette.brandBlue),
              onPressed: onReset,
              child: const Text('Tampilkan semua materi'),
            ),
          ],
        ],
      ),
    );
  }
}

class _SyncBadge extends StatelessWidget {
  const _SyncBadge({required this.dataSource, required this.isRefreshing});

  final EducationDataSource dataSource;
  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final isOnline = dataSource == EducationDataSource.api;
    final bg = isOnline
        ? (dark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5))
        : (dark ? const Color(0xFF78350F) : const Color(0xFFFFFBEB));
    final fg = isOnline
        ? (dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857))
        : (dark ? const Color(0xFFFCD34D) : const Color(0xFFB45309));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOnline ? Icons.cloud_done_outlined : Icons.storage_rounded,
            size: 14,
            color: fg,
          ),
          const SizedBox(width: 5),
          Text(
            isRefreshing
                ? 'Sinkron...'
                : isOnline
                ? 'Online'
                : 'Lokal',
            style: theme.textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.message, required this.palette});

  final String message;
  final _EduPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.offlineBannerBg,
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
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.offlineBannerText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

({IconData icon, String tag}) _resolveTopicMeta(EducationArticle article) {
  final lower = article.title.toLowerCase();
  if (lower.contains('pemula') || lower.contains('pertama kali')) {
    return (icon: Icons.explore_outlined, tag: 'Pemula');
  }
  if (lower.contains('etika')) {
    return (icon: Icons.groups_outlined, tag: 'Etika');
  }
  if (lower.contains('keamanan') || lower.contains('aman')) {
    return (icon: Icons.verified_user_outlined, tag: 'Keamanan');
  }
  if (lower.contains('pembayaran') || lower.contains('bayar')) {
    return (icon: Icons.credit_card_outlined, tag: 'Pembayaran');
  }
  if (lower.contains('ongkos') ||
      lower.contains('tarif') ||
      lower.contains('hemat')) {
    return (icon: Icons.account_balance_wallet_outlined, tag: 'Tarif');
  }
  if (lower.contains('jam sibuk')) {
    return (icon: Icons.schedule_rounded, tag: 'Jam Sibuk');
  }
  if (lower.contains('operasional') || lower.contains('jam')) {
    return (icon: Icons.schedule_rounded, tag: 'Operasional');
  }
  if (lower.contains('komunikasi') || lower.contains('supir')) {
    return (icon: Icons.chat_bubble_outline_rounded, tag: 'Komunikasi');
  }
  if (lower.contains('rute')) {
    return (icon: Icons.map_outlined, tag: 'Rute');
  }
  if (lower.contains('kode trayek') || lower.contains('trayek')) {
    return (icon: Icons.local_offer_outlined, tag: 'Kode Trayek');
  }
  if (lower.contains('barang')) {
    return (icon: Icons.work_outline_rounded, tag: 'Barang');
  }

  return article.category == EducationCategory.panduan
      ? (icon: Icons.menu_book_rounded, tag: 'Panduan')
      : (icon: Icons.lightbulb_outline_rounded, tag: 'Tips');
}

Color _categoryColor(EducationCategory category, bool dark) =>
    switch (category) {
      EducationCategory.tips =>
        dark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB),
      EducationCategory.panduan =>
        dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
      EducationCategory.faq =>
        dark ? const Color(0xFFFCD34D) : const Color(0xFFD97706),
    };

class _ArticleCard extends StatelessWidget {
  const _ArticleCard({
    required this.article,
    required this.palette,
    required this.onOpen,
  });

  final EducationArticle article;
  final _EduPalette palette;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = palette.isDark;
    final accent = _categoryColor(article.category, dark);
    final meta = _resolveTopicMeta(article);

    return Material(
      color: palette.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: dark ? .18 : .1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(meta.icon, color: accent, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: dark ? .18 : .1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        meta.tag,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                article.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                  height: 1.38,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                article.content.replaceAll('\n', ' '),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onOpen,
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    padding: EdgeInsets.zero,
                  ),
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Baca selengkapnya'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FaqAccordionList extends StatelessWidget {
  const _FaqAccordionList({
    required this.items,
    required this.palette,
    required this.expandedIds,
    required this.onToggle,
  });

  final List<EducationArticle> items;
  final _EduPalette palette;
  final Set<String> expandedIds;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = palette.isDark;
    final accent = _categoryColor(EducationCategory.faq, dark);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final item = items[i];
              final isExpanded = expandedIds.contains(item.id);
              final label = item.targetLabel;
              return Material(
                color: palette.cardBg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(
                    color: isExpanded ? palette.brandBlue : palette.border,
                    width: isExpanded ? 1.5 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InkWell(
                      onTap: () => onToggle(item.id),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: dark ? .18 : .1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.help_outline_rounded,
                                color: accent,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (label != null && label.isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent.withValues(
                                          alpha: dark ? .18 : .1,
                                        ),
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        label,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: accent,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                  ],
                                  Text(
                                    item.title,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: palette.textPrimary,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            AnimatedRotation(
                              turns: isExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 180),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (isExpanded) ...[
                      Divider(height: 1, color: palette.border),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                        child: SelectableText(
                          item.content,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.textPrimary,
                            fontStyle: FontStyle.normal,
                            height: 1.65,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

void _openArticle(BuildContext context, EducationArticle article) {
  final outerPalette = _EduPalette.of(context);
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: outerPalette.cardBg,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      minChildSize: .4,
      maxChildSize: .95,
      builder: (context, scrollController) {
        final theme = Theme.of(context);
        final palette = _EduPalette.of(context);
        final meta = _resolveTopicMeta(article);

        return SingleChildScrollView(
          controller: scrollController,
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
                      color: palette.softBlueBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${article.category.label} · ${meta.tag}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.softBlueText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Tutup bacaan',
                    onPressed: () => Navigator.pop(context),
                    color: palette.textPrimary,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                article.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              SelectableText(
                article.content,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: palette.textPrimary,
                  height: 1.75,
                ),
              ),
              if (article.content.contains('Rp')) ...[
                const SizedBox(height: 24),
                Divider(color: palette.border),
                const SizedBox(height: 12),
                Text(
                  'Informasi ongkos pada materi ini merupakan perkiraan, '
                  'bukan tarif resmi. Konfirmasikan ongkos kepada pengemudi '
                  'sebelum perjalanan.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
