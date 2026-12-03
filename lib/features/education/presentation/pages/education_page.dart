import 'package:flutter/material.dart';

import '../../data/education_seed.dart';
import '../../data/models/education_article.dart';

class EducationPage extends StatefulWidget {
  const EducationPage({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  final _searchController = TextEditingController();
  EducationCategory _category = EducationCategory.tips;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectCategory(EducationCategory category) {
    setState(() {
      _category = category;
      _query = '';
      _searchController.clear();
    });
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = _query.trim().toLowerCase();
    final articles = educationArticles.where((article) {
      return article.category == _category &&
          (query.isEmpty ||
              article.title.toLowerCase().contains(query) ||
              article.content.toLowerCase().contains(query));
    }).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali ke Beranda',
                  onPressed: widget.onBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Pusat Edukasi',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: const PageStorageKey('education-scroll'),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.auto_stories_rounded,
                              color: colors.primary,
                              size: 32,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Kenali angkot,\nnyaman di perjalanan.',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Temukan tips berguna dan jawaban seputar angkot '
                              'untuk perjalanan yang aman dan nyaman.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Cari materi edukasi',
                          hintText: 'Contoh: ongkos atau keamanan',
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Hapus pencarian',
                                  onPressed: _clearSearch,
                                  icon: const Icon(Icons.close_rounded),
                                ),
                          filled: true,
                          fillColor: colors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: colors.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide(
                              color: colors.outlineVariant,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          for (final category in EducationCategory.values)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: category == EducationCategory.faq
                                      ? 0
                                      : 8,
                                ),
                                child: ChoiceChip(
                                  label: SizedBox(
                                    width: double.infinity,
                                    child: Text(
                                      category.label,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  selected: category == _category,
                                  showCheckmark: false,
                                  selectedColor: colors.primary,
                                  labelStyle: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: category == _category
                                        ? colors.onPrimary
                                        : colors.onSurfaceVariant,
                                  ),
                                  shape: const StadiumBorder(),
                                  side: BorderSide(
                                    color: category == _category
                                        ? colors.primary
                                        : colors.outlineVariant,
                                  ),
                                  onSelected: (_) => _selectCategory(category),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '${_category.label} untuk perjalananmu',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${articles.length} materi${query.isEmpty ? '' : ' ditemukan'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (articles.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Column(
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 48,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Materi tidak ditemukan',
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Coba kata kunci lain pada kategori ini.',
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _clearSearch,
                                child: const Text('Tampilkan semua materi'),
                              ),
                            ],
                          ),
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
                                (constraints.maxWidth - 16 * (columns - 1)) /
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
                                      onOpen: () =>
                                          _openArticle(context, article),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _categoryIcon(EducationCategory category) => switch (category) {
  EducationCategory.tips => Icons.lightbulb_outline_rounded,
  EducationCategory.panduan => Icons.menu_book_rounded,
  EducationCategory.faq => Icons.help_outline_rounded,
};

Color _categoryColor(EducationCategory category, bool dark) =>
    switch (category) {
      EducationCategory.tips =>
        dark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB),
      EducationCategory.panduan =>
        dark ? const Color(0xFF6EE7B7) : const Color(0xFF047857),
      EducationCategory.faq =>
        dark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
    };

class _ArticleCard extends StatelessWidget {
  const _ArticleCard({required this.article, required this.onOpen});

  final EducationArticle article;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = _categoryColor(
      article.category,
      theme.brightness == Brightness.dark,
    );
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(_categoryIcon(article.category), color: accent),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    article.category.label,
                    style: theme.textTheme.labelLarge?.copyWith(color: accent),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                article.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                article.content.replaceAll('\n', ' '),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: onOpen,
                style: TextButton.styleFrom(foregroundColor: accent),
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: const Text('Baca selengkapnya'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _openArticle(BuildContext context, EducationArticle article) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: 720),
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .82,
      minChildSize: .4,
      maxChildSize: .95,
      builder: (context, scrollController) {
        final theme = Theme.of(context);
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
                  Expanded(
                    child: Text(
                      article.category.label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup bacaan',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SelectableText(
                article.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              SelectableText(
                article.content,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.8),
              ),
              if (article.content.contains('Rp')) ...[
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Informasi ongkos pada materi ini merupakan perkiraan, '
                  'bukan tarif resmi. Konfirmasikan ongkos kepada pengemudi '
                  'sebelum perjalanan.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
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
