import 'package:flutter/material.dart';

import '../config/routes.dart';
import '../models/ingredient.dart';
import '../models/ingredient_group.dart';
import '../models/recipe.dart';
import '../models/recipe_step.dart';
import '../widgets/theme_toggle_button.dart';

class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({required this.recipe, super.key});

  final Recipe recipe;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  late final List<RecipeStep> _steps;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _steps = [...widget.recipe.steps]
      ..sort((a, b) => a.stepNumber.compareTo(b.stepNumber));
  }

  void _goToStep(int index) {
    if (index < 0 || index >= _steps.length) return;
    setState(() => _currentStep = index);
  }

  void _finishCooking() {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Selamat menikmati masakanmu!')),
    );
  }

  Future<void> _showIngredients() async {
    final colors = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colors.surface,
      builder: (context) => _IngredientsSheet(groups: widget.recipe.ingredientGroups),
    );
  }

  Future<void> _openNoteForm() async {
    final saved = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.noteForm,
      arguments: NoteFormRouteArgs(recipe: widget.recipe),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan resep berhasil disimpan.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasSteps = _steps.isNotEmpty;
    final step = hasSteps ? _steps[_currentStep] : null;
    final progress = hasSteps ? (_currentStep + 1) / _steps.length : 0.0;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              hasSteps
                                  ? 'Langkah ${_currentStep + 1} dari ${_steps.length}'
                                  : 'Mode Memasak',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.recipe.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleMedium?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _recipeMetadata(widget.recipe),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      const ThemeToggleButton(compact: true),
                      const SizedBox(width: 4),
                      Material(
                        color: colors.surfaceContainerLowest,
                        shape: CircleBorder(
                          side: BorderSide(color: colors.outlineVariant),
                        ),
                        child: IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          tooltip: 'Tutup mode memasak',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                       backgroundColor: colors.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: hasSteps
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 220),
                              child: _StepCard(
                                key: ValueKey(_currentStep),
                                step: step!,
                                number: _currentStep + 1,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _showIngredients,
                                  icon: const Icon(
                                    Icons.menu_book_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Daftar Bahan'),
                                  style: _secondaryButtonStyle(colors),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _openNoteForm,
                                  icon: const Icon(
                                    Icons.edit_note_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Catatan'),
                                  style: _secondaryButtonStyle(colors),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : _buildEmptyState(colors, textTheme),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: hasSteps
                    ? Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _currentStep == 0
                                  ? null
                                  : () => _goToStep(_currentStep - 1),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                 backgroundColor: colors.surfaceContainerHigh,
                                foregroundColor: colors.onSurfaceVariant,
                                disabledForegroundColor:
                                    colors.onSurfaceVariant,
                                side: BorderSide(
                                  color: colors.outlineVariant,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text('Sebelumnya'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _currentStep == _steps.length - 1
                                  ? _finishCooking
                                  : () => _goToStep(_currentStep + 1),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                _currentStep == _steps.length - 1
                                    ? 'Selesai'
                                    : 'Berikutnya',
                              ),
                            ),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Kembali ke resep'),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colors, TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.format_list_numbered_rounded,
              size: 52,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Langkah memasak belum tersedia',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Kembali ke detail resep untuk melihat informasi lainnya.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step, required this.number, super.key});

  final RecipeStep step;
  final int number;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: colors.primary,
            foregroundColor: colors.onPrimary,
            child: Text(
              '$number',
              style: textTheme.titleMedium?.copyWith(
                color: colors.onPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            step.title.isEmpty ? 'Langkah $number' : step.title,
            style: textTheme.headlineMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            step.instruction,
            style: textTheme.bodyLarge?.copyWith(
              color: colors.onSurface,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _IngredientsSheet extends StatelessWidget {
  const _IngredientsSheet({required this.groups});

  final List<IngredientGroup> groups;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final ingredients = groups.expand((group) => group.ingredients).toList();
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Daftar Bahan', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 14),
            if (ingredients.isEmpty)
              const Text('Bahan untuk resep ini belum tersedia.')
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: groups.fold<int>(
                    0,
                    (count, group) => count + 1 + group.ingredients.length,
                  ),
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    color: colors.outlineVariant,
                  ),
                  itemBuilder: (context, index) => _ingredientRow(index),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _ingredientRow(int flatIndex) {
    var index = flatIndex;
    for (final group in groups) {
      if (index == 0) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            group.name,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      }
      index--;
      if (index < group.ingredients.length) {
        final ingredient = group.ingredients[index];
        return _IngredientTile(ingredient: ingredient);
      }
      index -= group.ingredients.length;
    }
    return const SizedBox.shrink();
  }
}

class _IngredientTile extends StatelessWidget {
  const _IngredientTile({required this.ingredient});

  final Ingredient ingredient;

  @override
  Widget build(BuildContext context) {
    final amount = ingredient.amount == null
        ? ''
        : '${_formatAmount(ingredient.amount!)} ${ingredient.unit ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(ingredient.name)),
          if (amount.isNotEmpty)
            Text(amount, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}

String _formatAmount(double value) =>
    value == value.roundToDouble() ? value.toInt().toString() : value.toString();

ButtonStyle _secondaryButtonStyle(ColorScheme colors) =>
    OutlinedButton.styleFrom(
      minimumSize: const Size(0, 38),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      foregroundColor: colors.primary,
      backgroundColor: colors.surfaceContainerLow,
      side: BorderSide(color: colors.outlineVariant),
      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      shape: const StadiumBorder(),
    );

String _recipeMetadata(Recipe recipe) {
  final items = <String>[];
  final minutes = (recipe.prepTimeMinutes ?? 0) + (recipe.cookTimeMinutes ?? 0);
  if (minutes > 0) items.add('$minutes mnt');
  if (recipe.servings != null) items.add('${recipe.servings} porsi');
  final spice = _spiceLabel(recipe.spicinessLevel);
  if (spice != null) items.add(spice);
  final difficulty = _difficultyLabel(recipe.difficulty);
  if (difficulty != null) items.add(difficulty);
  return items.join(' · ');
}

String? _spiceLabel(int? level) {
  if (level == null) return null;
  if (level <= 0) return 'Tidak Pedas';
  if (level == 1) return 'Sedikit Pedas';
  if (level == 2) return 'Sedang';
  return 'Pedas';
}

String? _difficultyLabel(RecipeDifficulty? difficulty) {
  switch (difficulty) {
    case RecipeDifficulty.easy:
      return 'Mudah';
    case RecipeDifficulty.medium:
      return 'Sedang';
    case RecipeDifficulty.hard:
      return 'Sulit';
    case null:
      return null;
  }
}
