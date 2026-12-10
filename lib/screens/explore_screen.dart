import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../models/category.dart';
import '../models/recipe.dart';
import '../models/recipe_filter.dart';
import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/recipe_provider.dart';
import 'recipe_detail_screen.dart';
import '../providers/theme_provider.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  RecipeFilter _filter = const RecipeFilter();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RecipeProvider>().initializeExplore();
      context.read<FavoriteProvider>().loadFavorites();
    });
  }

  Future<void> _refresh() async {
    await Future.wait<bool>([
      context.read<RecipeProvider>().initializeExplore(refresh: true),
      context.read<FavoriteProvider>().loadFavorites(),
    ]);
  }

  Future<void> _showFilterSheet() async {
    final categories = context.read<RecipeProvider>().categories;
    final result = await showModalBottomSheet<RecipeFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _ExploreFilterSheet(initial: _filter, categories: categories),
    );
    if (result != null && mounted) _applyFilter(result);
  }

  void _showRandomRecipe(List<Recipe> recipes) {
    if (recipes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada resep untuk dipilih.')),
      );
      return;
    }
    final recipe = recipes[math.Random().nextInt(recipes.length)];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ide masak hari ini',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(recipe.name, style: Theme.of(context).textTheme.titleLarge),
              if (recipe.origin != null) ...[
                const SizedBox(height: 4),
                Text(recipe.origin!),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recipeProvider = context.watch<RecipeProvider>();
    final auth = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final communityRecipes = recipeProvider.communityRecipes
        .where(_filter.matches)
        .toList(growable: false);
    final apiRecipes = recipeProvider.apiRecipes
        .where(_filter.matches)
        .toList(growable: false);
    final allRecipes = <Recipe>[...communityRecipes, ...apiRecipes];
    final firstName = auth.profile?.nama.trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Halo, ${firstName == null || firstName.isEmpty ? 'Teman' : firstName}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  _RoundAction(
                    icon: themeProvider.isDark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    label: themeProvider.isDark
                        ? 'Gunakan tema terang'
                        : 'Gunakan tema gelap',
                    onTap: () => context.read<ThemeProvider>().toggleTheme(),
                  ),
                  const SizedBox(width: 8),
                  _RoundAction(
                    icon: Icons.edit_note_outlined,
                    label: 'Tambah catatan',
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.noteForm),
                  ),
                  const SizedBox(width: 8),
                  _RoundAction(
                    icon: Icons.casino_outlined,
                    label: 'Pilih resep acak',
                    onTap: () => _showRandomRecipe(allRecipes),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text('Mau masak\napa hari ini?', style: textTheme.displayLarge),
              const SizedBox(height: 12),
              _SearchField(
                onChanged: (query) =>
                    _applyFilter(_filter.copyWith(query: query)),
                onFilterTap: _showFilterSheet,
                filterCount: _filter.activeCount,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _CategoryChip(
                      label: 'Semua',
                      selected: _filter.categorySlug == null,
                      onTap: () => _applyFilter(
                        _filter.copyWith(clearCategorySlug: true),
                      ),
                    ),
                    for (final category in recipeProvider.categories)
                      _CategoryChip(
                        label: category.name,
                        selected: _filter.categorySlug == category.slug,
                        onTap: () => _applyFilter(
                          _filter.copyWith(categorySlug: category.slug),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _SourceChip(
                      label: 'Semua Sumber',
                      source: RecipeSourceFilter.all,
                      selected: _filter.sourceFilter,
                      onTap: _selectSource,
                    ),
                    _SourceChip(
                      label: 'Komunitas',
                      source: RecipeSourceFilter.community,
                      selected: _filter.sourceFilter,
                      onTap: _selectSource,
                    ),
                    _SourceChip(
                      label: 'Nusantara',
                      source: RecipeSourceFilter.api,
                      selected: _filter.sourceFilter,
                      onTap: _selectSource,
                    ),
                  ],
                ),
              ),
              if (recipeProvider.isInitializing && allRecipes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 56),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (recipeProvider.exploreInitialized &&
                  allRecipes.isEmpty &&
                  recipeProvider.errorMessage != null)
                _LoadError(
                  message: recipeProvider.errorMessage!,
                  onRetry: _refresh,
                )
              else ...[
                if (recipeProvider.apiErrorMessage != null)
                  _InlineNotice(
                    message:
                        'Sumber Nusantara: ${recipeProvider.apiErrorMessage}',
                  ),
                if (recipeProvider.communityErrorMessage != null)
                  _InlineNotice(
                    message:
                        'Sumber Komunitas: ${recipeProvider.communityErrorMessage}',
                  ),
                if (_filter.sourceFilter != RecipeSourceFilter.api)
                  _RecipeSection(
                    title: 'Resep Komunitas Terbaru',
                    count: communityRecipes.length,
                    recipes: communityRecipes,
                    emptyMessage: 'Belum ada resep komunitas yang cocok.',
                  ),
                if (_filter.sourceFilter != RecipeSourceFilter.community)
                  _RecipeSection(
                    title: 'Khas Nusantara',
                    count: apiRecipes.length,
                    recipes: apiRecipes,
                    emptyMessage: 'Resep Nusantara belum tersedia.',
                  ),
                if (recipeProvider.isLoadingPage)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (recipeProvider.hasPreviousPage ||
                    recipeProvider.hasNextPage)
                  _PaginationControls(
                    currentPage: recipeProvider.currentPage,
                    totalPages: recipeProvider.totalPages,
                    hasPreviousPage: recipeProvider.hasPreviousPage,
                    hasNextPage: recipeProvider.hasNextPage,
                    isLoading: recipeProvider.isLoadingPage,
                    onPrevious: () => _goToPage(recipeProvider.currentPage - 1),
                    onNext: () => _goToPage(recipeProvider.currentPage + 1),
                  ),
                if (allRecipes.isEmpty &&
                    recipeProvider.exploreInitialized &&
                    recipeProvider.errorMessage == null)
                  const _EmptySearch(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _applyFilter(RecipeFilter filter) {
    setState(() => _filter = filter);
    final provider = context.read<RecipeProvider>();
    provider.applyFilter(filter);
    if (provider.currentPage != 1) {
      provider.loadExplorePage(page: 1);
    }
  }

  void _selectSource(RecipeSourceFilter source) {
    _applyFilter(_filter.copyWith(sourceFilter: source));
  }

  Future<void> _goToPage(int page) async {
    final provider = context.read<RecipeProvider>();
    if (page < 1 || provider.isLoadingPage) return;
    final loaded = await provider.loadExplorePage(page: page);
    if (!loaded || !mounted) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({
    required this.onChanged,
    required this.onFilterTap,
    required this.filterCount,
  });

  final ValueChanged<String> onChanged;
  final VoidCallback onFilterTap;
  final int filterCount;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      decoration: InputDecoration(
        hintText: 'Cari soto, rendang, atau ayam…',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: Padding(
          padding: const EdgeInsets.all(4),
          child: IconButton.filledTonal(
            tooltip: widget.filterCount == 0
                ? 'Filter lanjutan'
                : 'Filter lanjutan, ${widget.filterCount} aktif',
            onPressed: widget.onFilterTap,
            icon: const Icon(Icons.tune_rounded),
            style: IconButton.styleFrom(
              backgroundColor: colors.surface,
              foregroundColor: colors.onSurface,
              side: BorderSide(color: colors.outlineVariant),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 40,
      height: 40,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: colors.surfaceContainerLowest,
            shape: CircleBorder(side: BorderSide(color: colors.outlineVariant)),
            child: IconButton(
              onPressed: onTap,
              tooltip: label,
              icon: Icon(icon, size: 20),
              padding: EdgeInsets.zero,
              color: colors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? colors.onPrimary : colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
        backgroundColor: colors.surfaceContainerLow,
        selectedColor: colors.primary,
        side: BorderSide(
          color: selected ? colors.primary : colors.outlineVariant,
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
    );
  }
}

class _SourceChip extends StatelessWidget {
  const _SourceChip({
    required this.label,
    required this.source,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final RecipeSourceFilter source;
  final RecipeSourceFilter selected;
  final ValueChanged<RecipeSourceFilter> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSelected = source == selected;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(source),
        showCheckmark: false,
        labelStyle: TextStyle(
          color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
        backgroundColor: colors.surfaceContainerLow,
        selectedColor: colors.primary,
        side: BorderSide(
          color: isSelected ? colors.primary : colors.outlineVariant,
        ),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
    );
  }
}

class _RecipeSection extends StatelessWidget {
  const _RecipeSection({
    required this.title,
    required this.count,
    required this.recipes,
    required this.emptyMessage,
  });

  final String title;
  final int count;
  final List<Recipe> recipes;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(title, style: textTheme.headlineMedium)),
            Text(
              '$count resep',
              style: textTheme.labelMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (recipes.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              emptyMessage,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          )
        else
          GridView.builder(
            itemCount: recipes.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.76,
            ),
            itemBuilder: (context, index) =>
                _RecipeCard(recipe: recipes[index]),
          ),
      ],
    );
  }
}

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isCommunity = recipe.source == RecipeSource.user;
    final minutes = _totalMinutes(recipe);
    final calories = recipe.nutrition?.calories?.round();
    final difficulty = _difficultyLabel(recipe.difficulty);
    final heatColor = (recipe.spicinessLevel ?? 0) > 0
        ? const Color(0xFFC62828)
        : colors.tertiary;

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => RecipeDetailScreen(recipe: recipe),
          ),
        ),
        borderRadius: BorderRadius.circular(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 4,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _RecipeImage(url: recipe.imageUrl),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: _SourceBadge(isCommunity: isCommunity),
                  ),
                  Positioned(
                    top: 7,
                    right: 7,
                    child: _FavoriteButton(recipe: recipe),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      recipe.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(height: 1.15),
                    ),
                    if (recipe.origin != null && recipe.origin!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 1),
                        child: Text(
                          recipe.origin!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.2,
                          ),
                        ),
                      ),
                    if (isCommunity &&
                        recipe.ownerName != null &&
                        recipe.ownerName!.isNotEmpty)
                      Text(
                        'oleh ${recipe.ownerName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          height: 1.2,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      [
                        if (minutes != null) '$minutes mnt',
                        if (calories != null) '$calories kkal',
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        fontFamily: 'monospace',
                        color: colors.onSurfaceVariant,
                        height: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(
                          (recipe.spicinessLevel ?? 0) > 0
                              ? Icons.local_fire_department_outlined
                              : Icons.eco_outlined,
                          size: 14,
                          color: heatColor,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            _heatLabel(recipe.spicinessLevel),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(
                              color: heatColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          difficulty,
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeImage extends StatelessWidget {
  const _RecipeImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (url == null || url!.isEmpty) {
      return ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Icon(Icons.restaurant, color: colors.outline, size: 30),
      );
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Icon(Icons.restaurant, color: colors.outline, size: 30),
      ),
    );
  }
}

class _SourceBadge extends StatelessWidget {
  const _SourceBadge({required this.isCommunity});

  final bool isCommunity;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isCommunity
        ? colors.onSecondaryContainer
        : colors.tertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isCommunity ? colors.secondaryContainer : colors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isCommunity ? 'Komunitas' : 'Nusantara',
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final isFavorite = context.select<FavoriteProvider, bool>(
      (provider) => provider.isFavorite(recipe.favoriteKey),
    );
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface.withValues(alpha: 0.96),
      shape: const CircleBorder(),
      child: IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        padding: EdgeInsets.zero,
        tooltip: isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
        onPressed: () async {
          final ok = await context.read<FavoriteProvider>().toggleFavorite(
            recipe,
          );
          if (!ok && context.mounted) {
            final message = context.read<FavoriteProvider>().errorMessage;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(message ?? 'Favorit belum dapat disimpan.'),
              ),
            );
          }
        },
        icon: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          color: isFavorite ? const Color(0xFFC62828) : colors.onSurface,
          size: 19,
        ),
      ),
    );
  }
}

class _PaginationControls extends StatelessWidget {
  const _PaginationControls({
    required this.currentPage,
    required this.totalPages,
    required this.hasPreviousPage,
    required this.hasNextPage,
    required this.isLoading,
    required this.onPrevious,
    required this.onNext,
  });

  final int currentPage;
  final int? totalPages;
  final bool hasPreviousPage;
  final bool hasNextPage;
  final bool isLoading;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final pageDescription = totalPages == null
        ? 'Halaman $currentPage'
        : 'Halaman $currentPage dari $totalPages';

    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              _PaginationButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Halaman sebelumnya',
                enabled: hasPreviousPage && !isLoading,
                onPressed: onPrevious,
              ),
              Expanded(
                child: Center(
                  child: Semantics(
                    label: pageDescription,
                    liveRegion: isLoading,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 112),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: 0.10),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: 0.18),
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.menu_book_rounded,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              totalPages == null
                                  ? 'Halaman $currentPage'
                                  : 'Halaman $currentPage / $totalPages',
                              style: textTheme.labelLarge?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _PaginationButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Halaman berikutnya',
                enabled: hasNextPage && !isLoading,
                onPressed: onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaginationButton extends StatelessWidget {
  const _PaginationButton({
    required this.icon,
    required this.tooltip,
    required this.enabled,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      onPressed: enabled ? onPressed : null,
      tooltip: tooltip,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      style: IconButton.styleFrom(
        backgroundColor: enabled
            ? colors.primary
            : colors.surfaceContainerHighest,
        foregroundColor: enabled ? colors.onPrimary : colors.onSurfaceVariant,
        disabledBackgroundColor: colors.surfaceContainerHighest,
        disabledForegroundColor: colors.onSurfaceVariant.withValues(
          alpha: 0.45,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      icon: Icon(icon, size: 24),
    );
  }
}

class _ExploreFilterSheet extends StatefulWidget {
  const _ExploreFilterSheet({required this.initial, required this.categories});

  final RecipeFilter initial;
  final List<Category> categories;

  @override
  State<_ExploreFilterSheet> createState() => _ExploreFilterSheetState();
}

class _ExploreFilterSheetState extends State<_ExploreFilterSheet> {
  static const _regions = <String>[
    'Semua Daerah',
    'Sumatera',
    'Jawa',
    'Bali & Nusa Tenggara',
    'Sulawesi',
    'Kalimantan',
    'Maluku & Papua',
    'Tanpa daerah khusus',
  ];

  late RecipeSourceFilter _source = widget.initial.sourceFilter;
  late String? _categorySlug = widget.initial.categorySlug;
  late String? _wilayah = widget.initial.wilayah;
  late RecipeDifficulty? _difficulty = widget.initial.difficulty;
  late RecipeSpicinessFilter? _spiciness = widget.initial.spiciness;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Filter Lanjutan',
                    style: textTheme.headlineMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Tutup',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Daerah Asal', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _wilayah ?? _regions.first,
              decoration: const InputDecoration(hintText: 'Semua Daerah'),
              items: _regions
                  .map(
                    (region) => DropdownMenuItem<String>(
                      value: region,
                      child: Text(region),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                setState(() {
                  _wilayah = value == _regions.first ? null : value;
                });
              },
            ),
            const SizedBox(height: 16),
            Text('Kategori Makanan', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterOption<String?>(
                  label: 'Semua',
                  value: null,
                  selected: _categorySlug,
                  onSelected: (value) => setState(() => _categorySlug = value),
                ),
                for (final category in widget.categories)
                  _FilterOption<String?>(
                    label: category.name,
                    value: category.slug,
                    selected: _categorySlug,
                    onSelected: (value) =>
                        setState(() => _categorySlug = value),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Sumber Resep', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _FilterOption<RecipeSourceFilter>(
                  label: 'Semua',
                  value: RecipeSourceFilter.all,
                  selected: _source,
                  onSelected: (value) => setState(() => _source = value),
                ),
                _FilterOption<RecipeSourceFilter>(
                  label: 'Komunitas',
                  value: RecipeSourceFilter.community,
                  selected: _source,
                  onSelected: (value) => setState(() => _source = value),
                ),
                _FilterOption<RecipeSourceFilter>(
                  label: 'Nusantara',
                  value: RecipeSourceFilter.api,
                  selected: _source,
                  onSelected: (value) => setState(() => _source = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Tingkat Kesulitan', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _FilterOption<RecipeDifficulty?>(
                  label: 'Semua',
                  value: null,
                  selected: _difficulty,
                  onSelected: (value) => setState(() => _difficulty = value),
                ),
                _FilterOption<RecipeDifficulty?>(
                  label: 'Mudah',
                  value: RecipeDifficulty.easy,
                  selected: _difficulty,
                  onSelected: (value) => setState(() => _difficulty = value),
                ),
                _FilterOption<RecipeDifficulty?>(
                  label: 'Sedang',
                  value: RecipeDifficulty.medium,
                  selected: _difficulty,
                  onSelected: (value) => setState(() => _difficulty = value),
                ),
                _FilterOption<RecipeDifficulty?>(
                  label: 'Sulit',
                  value: RecipeDifficulty.hard,
                  selected: _difficulty,
                  onSelected: (value) => setState(() => _difficulty = value),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Tingkat Pedas', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                _FilterOption<RecipeSpicinessFilter?>(
                  label: 'Semua',
                  value: null,
                  selected: _spiciness,
                  onSelected: (value) => setState(() => _spiciness = value),
                ),
                _FilterOption<RecipeSpicinessFilter?>(
                  label: 'Tidak Pedas',
                  value: RecipeSpicinessFilter.notSpicy,
                  selected: _spiciness,
                  onSelected: (value) => setState(() => _spiciness = value),
                ),
                _FilterOption<RecipeSpicinessFilter?>(
                  label: 'Sedang',
                  value: RecipeSpicinessFilter.medium,
                  selected: _spiciness,
                  onSelected: (value) => setState(() => _spiciness = value),
                ),
                _FilterOption<RecipeSpicinessFilter?>(
                  label: 'Pedas',
                  value: RecipeSpicinessFilter.spicy,
                  selected: _spiciness,
                  onSelected: (value) => setState(() => _spiciness = value),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () =>
                        Navigator.pop(context, const RecipeFilter()),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(
                      context,
                      widget.initial.copyWith(
                        categorySlug: _categorySlug,
                        wilayah: _wilayah,
                        sourceFilter: _source,
                        difficulty: _difficulty,
                        spiciness: _spiciness,
                        clearCategorySlug: _categorySlug == null,
                        clearWilayah: _wilayah == null,
                        clearDifficulty: _difficulty == null,
                        clearSpiciness: _spiciness == null,
                        clearSpicinessLevel: true,
                      ),
                    ),
                    child: const Text('Terapkan Filter'),
                  ),
                ),
              ],
            ),
            SizedBox(height: 4, child: ColoredBox(color: colors.surface)),
          ],
        ),
      ),
    );
  }
}

class _FilterOption<T> extends StatelessWidget {
  const _FilterOption({
    required this.label,
    required this.value,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final T value;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isSelected = value == selected;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(value),
      showCheckmark: false,
      selectedColor: colors.primary,
      backgroundColor: colors.surfaceContainerLow,
      labelStyle: TextStyle(
        color: isSelected ? colors.onPrimary : colors.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
      side: BorderSide(
        color: isSelected ? colors.primary : colors.outlineVariant,
      ),
      shape: const StadiumBorder(),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(message, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36),
      child: Column(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 38,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _EmptySearch extends StatelessWidget {
  const _EmptySearch();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 36,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(
              'Resep tidak ditemukan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Coba kata kunci atau filter yang berbeda.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

int? _totalMinutes(Recipe recipe) {
  final prep = recipe.prepTimeMinutes ?? 0;
  final cook = recipe.cookTimeMinutes ?? 0;
  final total = prep + cook;
  return total == 0 ? null : total;
}

String _difficultyLabel(RecipeDifficulty? difficulty) {
  switch (difficulty) {
    case RecipeDifficulty.easy:
      return 'Mudah';
    case RecipeDifficulty.medium:
      return 'Sedang';
    case RecipeDifficulty.hard:
      return 'Sulit';
    case null:
      return '';
  }
}

String _heatLabel(int? level) {
  if (level == null || level == 0) return 'Tidak Pedas';
  if (level <= 2) return 'Sedikit Pedas';
  return 'Pedas';
}
