import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/favorite_item.dart';
import '../models/recipe.dart';
import '../providers/favorite_provider.dart';
import '../providers/recipe_provider.dart';
import 'recipe_detail_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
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

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final favoriteProvider = context.watch<FavoriteProvider>();
    final recipeProvider = context.watch<RecipeProvider>();
    final favorites = favoriteProvider.favorites;
    final recipes = <String, Recipe>{
      for (final recipe in recipeProvider.allRecipes) recipe.favoriteKey: recipe,
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: Builder(
            builder: (context) {
              if (favoriteProvider.isLoading && favorites.isEmpty) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 220),
                    Center(child: CircularProgressIndicator()),
                  ],
                );
              }
              if (favoriteProvider.errorMessage != null && favorites.isEmpty) {
                return _FavoriteMessage(
                  icon: Icons.cloud_off_outlined,
                  title: 'Favorit belum dapat dimuat',
                  message: favoriteProvider.errorMessage!,
                  actionLabel: 'Coba lagi',
                  onAction: _refresh,
                );
              }
              if (favorites.isEmpty) {
                return const _FavoriteMessage(
                  icon: Icons.favorite_border_rounded,
                  title: 'Belum ada resep favorit',
                  message:
                      'Simpan resep yang ingin kamu coba. Resep favoritmu akan muncul di sini.',
                );
              }

              return CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    sliver: SliverToBoxAdapter(
                      child: _FavoritesHeader(count: favorites.length),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
                    sliver: SliverList.separated(
                      itemCount: favorites.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = favorites[index];
                        return _FavoriteRecipeCard(
                          item: item,
                          recipe: recipes[item.key],
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FavoritesHeader extends StatelessWidget {
  const _FavoritesHeader({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Koleksi Tersimpan',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text('Resep Favorit', style: textTheme.headlineLarge),
            ],
          ),
        ),
        Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count resep',
            style: textTheme.labelMedium?.copyWith(
              color: colors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _FavoriteRecipeCard extends StatelessWidget {
  const _FavoriteRecipeCard({required this.item, this.recipe});

  final FavoriteItem item;
  final Recipe? recipe;

  Recipe get _detailRecipe =>
      recipe ??
      Recipe(
        source: item.source,
        id: item.id,
        name: item.name,
        imageUrl: item.imageUrl,
        origin: item.origin,
        ownerName: item.ownerName,
        prepTimeMinutes: item.prepTimeMinutes,
        cookTimeMinutes: item.cookTimeMinutes,
        servings: item.servings,
        difficulty: item.difficulty,
        spicinessLevel: item.spicinessLevel,
      );

  String get _recipeName => recipe?.name ?? item.name;
  String? get _imageUrl => recipe?.imageUrl ?? item.imageUrl;
  String? get _origin => recipe?.origin ?? item.origin;
  String? get _ownerName => recipe?.ownerName ?? item.ownerName;
  int? get _prepTime => recipe?.prepTimeMinutes ?? item.prepTimeMinutes;
  int? get _cookTime => recipe?.cookTimeMinutes ?? item.cookTimeMinutes;
  int? get _servings => recipe?.servings ?? item.servings;
  RecipeDifficulty? get _difficulty => recipe?.difficulty ?? item.difficulty;
  int? get _spiciness => recipe?.spicinessLevel ?? item.spicinessLevel;
  double? get _calories => recipe?.nutrition?.calories ?? item.calories;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isCommunity = item.source == RecipeSource.user;
    final totalMinutes = (_prepTime ?? 0) + (_cookTime ?? 0);
    final meta = <String>[
      if (totalMinutes > 0) '$totalMinutes mnt',
      if (_servings != null) '${_servings!} porsi',
      if (_spiciness != null) _heatLabel(_spiciness),
      if (_difficulty != null) _difficultyLabel(_difficulty),
      if (_calories != null) '${_calories!.round()} kkal',
    ].join(' · ');
    final dateLabel = _formatSavedDate(item.savedAt);
    final savedLabel = isCommunity && _ownerName?.isNotEmpty == true
        ? 'oleh $_ownerName${dateLabel == null ? '' : ' · $dateLabel'}'
        : 'Disimpan${dateLabel == null ? '' : ' $dateLabel'}';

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
            builder: (_) => RecipeDetailScreen(recipe: _detailRecipe),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: _FavoriteImage(url: _imageUrl),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isCommunity
                                  ? colors.primary
                                  : colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(999),
                              border: isCommunity
                                  ? null
                                  : Border.all(color: colors.outlineVariant),
                            ),
                            child: Text(
                              isCommunity ? 'Milikku' : 'Nusantara',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelSmall?.copyWith(
                                color: isCommunity
                                    ? colors.onPrimary
                                    : colors.tertiary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        if (_origin?.isNotEmpty == true) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _origin!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _recipeName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      savedLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              _RemoveFavoriteButton(item: item),
            ],
          ),
        ),
      ),
    );
  }
}

class _RemoveFavoriteButton extends StatelessWidget {
  const _RemoveFavoriteButton({required this.item});

  final FavoriteItem item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: 34,
      height: 34,
      child: IconButton(
        visualDensity: VisualDensity.compact,
        padding: EdgeInsets.zero,
        tooltip: 'Hapus dari favorit',
        onPressed: () async {
          final provider = context.read<FavoriteProvider>();
          final removed = await provider.removeFavorite(item.key);
          if (!removed && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  provider.errorMessage ?? 'Favorit belum dapat dihapus.',
                ),
              ),
            );
          }
        },
        icon: Icon(Icons.favorite, color: colors.primary, size: 19),
      ),
    );
  }
}

class _FavoriteImage extends StatelessWidget {
  const _FavoriteImage({required this.url});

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

class _FavoriteMessage extends StatelessWidget {
  const _FavoriteMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 112),
        Center(child: Icon(icon, size: 56, color: colors.primary)),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel!),
            ),
          ),
        ],
      ],
    );
  }
}

String? _formatSavedDate(DateTime? date) {
  if (date == null) return null;
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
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
  if (level == null) return '';
  if (level == 0) return 'Tidak Pedas';
  if (level <= 2) return 'Sedikit Pedas';
  return 'Pedas';
}
