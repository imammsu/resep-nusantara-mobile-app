import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../models/recipe.dart';
import '../providers/recipe_provider.dart';
import '../widgets/theme_toggle_button.dart';

class MyRecipesScreen extends StatefulWidget {
  const MyRecipesScreen({super.key});

  @override
  State<MyRecipesScreen> createState() => _MyRecipesScreenState();
}

class _MyRecipesScreenState extends State<MyRecipesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RecipeProvider>().loadMyRecipes();
    });
  }

  Future<void> _refresh() {
    return context.read<RecipeProvider>().loadMyRecipes(refresh: true);
  }

  Future<void> _deleteRecipe(Recipe recipe) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus resep?'),
        content: Text('Resep "${recipe.name}" akan dihapus dari koleksimu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    final provider = context.read<RecipeProvider>();
    final deleted = await provider.deleteRecipe(recipe.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Resep berhasil dihapus.'
              : provider.errorMessage ?? 'Resep belum dapat dihapus.',
        ),
      ),
    );
  }

  Future<void> _editRecipe(Recipe recipe) async {
    final updated = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.recipeForm,
      arguments: recipe,
    );
    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan resep tersimpan.')),
      );
    }
  }

  void _cookRecipe(Recipe recipe) {
    Navigator.of(context).pushNamed<void>(
      AppRoutes.cookingMode,
      arguments: recipe,
    );
  }

  void _openDetail(Recipe recipe) {
    Navigator.of(context).pushNamed<void>(
      AppRoutes.recipeDetail,
      arguments: recipe,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final recipes = provider.myRecipes;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _MyRecipesHeader(count: recipes.length),
              const SizedBox(height: 18),
              _CommunityTip(colors: colors),
              const SizedBox(height: 12),
              if (provider.isLoading && recipes.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 44),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (provider.errorMessage != null && recipes.isEmpty)
                _MyRecipesMessage(
                  icon: Icons.cloud_off_outlined,
                  title: 'Resep belum dapat dimuat',
                  message: provider.errorMessage!,
                  actionLabel: 'Coba lagi',
                  onAction: _refresh,
                )
              else if (recipes.isEmpty)
                const _MyRecipesMessage(
                  icon: Icons.menu_book_outlined,
                  title: 'Belum ada resep',
                  message: 'Resep yang kamu tambahkan akan muncul di sini.',
                )
              else
                for (final recipe in recipes) ...[
                  _MyRecipeCard(
                    recipe: recipe,
                    onTap: () => _openDetail(recipe),
                    onCook: () => _cookRecipe(recipe),
                    onEdit: () => _editRecipe(recipe),
                    onDelete: () => _deleteRecipe(recipe),
                  ),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MyRecipesHeader extends StatelessWidget {
  const _MyRecipesHeader({required this.count});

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
                'Karya Komunitasmu',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text('Resepku', style: textTheme.headlineLarge),
            ],
          ),
        ),
        const ThemeToggleButton(compact: true),
        Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count resep',
            style: textTheme.labelMedium?.copyWith(color: colors.primary),
          ),
        ),
      ],
    );
  }
}

class _CommunityTip extends StatelessWidget {
  const _CommunityTip({required this.colors});

  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.lightbulb_outline_rounded, color: colors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Ketuk tombol + di tengah bawah kapan saja untuk menambahkan resep baru ke komunitas.',
              style: textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyRecipeCard extends StatelessWidget {
  const _MyRecipeCard({
    required this.recipe,
    required this.onTap,
    required this.onCook,
    required this.onEdit,
    required this.onDelete,
  });

  final Recipe recipe;
  final VoidCallback onTap;
  final VoidCallback onCook;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final totalMinutes =
        (recipe.prepTimeMinutes ?? 0) + (recipe.cookTimeMinutes ?? 0);
    final metadata = <String>[
      if (totalMinutes > 0) '$totalMinutes mnt',
      if (recipe.servings != null) '${recipe.servings} porsi',
      if (recipe.difficulty != null) _difficultyLabel(recipe.difficulty),
      if (recipe.spicinessLevel != null) _heatLabel(recipe.spicinessLevel),
    ].join(' · ');

    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(17),
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: _MyRecipeImage(url: recipe.imageUrl),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Milikku',
                                style: textTheme.labelSmall?.copyWith(
                                  color: colors.onPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                recipe.origin ?? '',
                                textAlign: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          recipe.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        if (metadata.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            metadata,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (recipe.nutrition?.calories != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: colors.outlineVariant,
                                  ),
                                ),
                                child: Text(
                                  '${recipe.nutrition!.calories!.round()} kkal',
                                  style: textTheme.labelSmall,
                                ),
                              ),
                            if (recipe.categoryName?.isNotEmpty == true) ...[
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  recipe.categoryName!,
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
                      ],
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Divider(height: 1, color: colors.outlineVariant),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _RecipeActionButton(
                    label: 'Masak',
                    icon: Icons.play_arrow_rounded,
                    onPressed: onCook,
                    filled: true,
                    color: colors.primary,
                  ),
                  const Spacer(),
                  _RecipeActionButton(
                    label: 'Ubah',
                    icon: Icons.edit_outlined,
                    onPressed: onEdit,
                  ),
                  const SizedBox(width: 8),
                  _RecipeActionButton(
                    label: 'Hapus',
                    icon: Icons.delete_outline_rounded,
                    onPressed: onDelete,
                    destructive: true,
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

class _RecipeActionButton extends StatelessWidget {
  const _RecipeActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
    this.destructive = false,
    this.color,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;
  final bool destructive;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = destructive ? colors.error : color ?? colors.primary;
    final background = destructive
        ? colors.errorContainer.withValues(alpha: 0.6)
        : filled
        ? foreground
        : colors.surfaceContainerLow;

    return Material(
      color: background,
      shape: StadiumBorder(
        side: BorderSide(
          color: filled || destructive ? background : colors.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: filled ? colors.onPrimary : foreground),
              const SizedBox(width: 4),
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: filled ? colors.onPrimary : foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyRecipeImage extends StatelessWidget {
  const _MyRecipeImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (url == null || url!.isEmpty) {
      return ColoredBox(color: colors.surfaceContainerHigh);
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(color: colors.surfaceContainerHigh),
    );
  }
}

class _MyRecipesMessage extends StatelessWidget {
  const _MyRecipesMessage({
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
  final Future<void> Function()? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 44, color: colors.primary),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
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
  if (level == 1) return 'Sedikit Pedas';
  if (level == 2) return 'Sedang';
  return 'Pedas';
}
