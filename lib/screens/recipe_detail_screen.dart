import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/routes.dart';
import '../models/ingredient.dart';
import '../models/note.dart';
import '../models/recipe.dart';
import '../models/recipe_step.dart';
import '../providers/favorite_provider.dart';
import '../providers/note_provider.dart';
import '../providers/recipe_provider.dart';
import '../providers/theme_provider.dart';

class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({required this.recipe, super.key});

  final Recipe recipe;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late Recipe _recipe;
  late int _servings;
  int _activeTab = 0;
  final _noteController = TextEditingController();
  final _noteFocus = FocusNode();
  final _detailScrollController = ScrollController();
  final _noteFieldKey = GlobalKey();
  bool _loadingDetail = true;
  bool _noteLoaded = false;
  bool _loadingNote = false;
  bool _savingNote = false;
  String? _detailErrorMessage;
  Note? _loadedNote;

  static const _tabNames = ['Bahan', 'Langkah', 'Gizi', 'Catatan'];

  @override
  void initState() {
    super.initState();
    _recipe = widget.recipe;
    _servings = widget.recipe.servings ?? 4;
    _tabs = TabController(length: _tabNames.length, vsync: this);
    _tabs.addListener(_onTabChanged);
    _noteFocus.addListener(_onNoteFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FavoriteProvider>().loadFavorites();
      _loadFullRecipe();
    });
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    _detailScrollController.dispose();
    _noteController.dispose();
    _noteFocus.removeListener(_onNoteFocusChanged);
    _noteFocus.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabs.indexIsChanging || !mounted) return;
    setState(() => _activeTab = _tabs.index);
    if (_activeTab == 3 && !_noteLoaded) _loadNote();
  }

  void _onNoteFocusChanged() {
    if (!_noteFocus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _noteFieldKey.currentContext;
      if (!mounted || target == null) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        alignment: 0.2,
      );
    });
  }

  Future<void> _loadFullRecipe() async {
    setState(() {
      _loadingDetail = true;
      _detailErrorMessage = null;
    });
    final provider = context.read<RecipeProvider>();
    final detail = await provider.loadDetail(
      source: _recipe.source,
      id: _recipe.id,
    );
    if (!mounted) return;
    if (detail != null) {
      setState(() {
        _recipe = detail;
        _servings = detail.servings ?? _servings;
      });
    } else {
      _detailErrorMessage =
          provider.detailErrorMessage ?? 'Detail resep belum dapat dimuat.';
    }
    setState(() => _loadingDetail = false);
  }

  Future<void> _loadNote() async {
    setState(() => _loadingNote = true);
    final note = await context.read<NoteProvider>().getNote(_recipe.favoriteKey);
    if (!mounted) return;
    _loadedNote = note;
    _noteController.text = note?.text ?? '';
    setState(() {
      _noteLoaded = true;
      _loadingNote = false;
    });
  }

  Future<void> _saveNote() async {
    if (_noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis catatan terlebih dahulu.')),
      );
      return;
    }
    setState(() => _savingNote = true);
    final provider = context.read<NoteProvider>();
    final text = _noteController.text.trim();
    final saved = await provider.saveNote(
      _recipe.favoriteKey,
      text,
    );
    if (!mounted) return;
    if (saved) {
      _loadedNote = Note(
        key: _recipe.favoriteKey,
        text: text,
        title: _loadedNote?.title,
        kind: _loadedNote?.kind ?? 'recipe',
        recipeKey: _recipe.favoriteKey,
        recipeName: _recipe.name,
        labels: _loadedNote?.labels ?? const <String>[],
        updatedAt: DateTime.now(),
      );
      if (_noteController.text != text) {
        _noteController.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      }
    }
    setState(() => _savingNote = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? 'Catatan resep tersimpan.'
              : provider.errorMessage ?? 'Catatan belum dapat disimpan.',
        ),
      ),
    );
  }

  Future<void> _openNoteForm() async {
    final saved = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.noteForm,
      arguments: NoteFormRouteArgs(note: _loadedNote, recipe: _recipe),
    );
    if (saved == true && mounted) {
      _noteLoaded = false;
      await _loadNote();
    }
  }

  void _changeServings(int amount) {
    setState(() => _servings = (_servings + amount).clamp(1, 99));
  }

  void _startCooking() {
    Navigator.of(context).pushNamed<void>(
      AppRoutes.cookingMode,
      arguments: _recipe,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final recipeTextScale = context.watch<ThemeProvider>().recipeTextScale;
    final totalMinutes = _totalMinutes(_recipe);
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHero(colors, textTheme),
            _buildRecipeSummary(colors, textTheme, totalMinutes),
            Container(
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  bottom: BorderSide(color: colors.outlineVariant),
                ),
              ),
              child: TabBar(
                controller: _tabs,
                tabs: [for (final name in _tabNames) Tab(text: name)],
              ),
            ),
            if (_loadingDetail)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: SingleChildScrollView(
                controller: _detailScrollController,
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  28 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: _activeTab == 0 || _activeTab == 1
                    ? MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(recipeTextScale),
                        ),
                        child: _buildSelectedTab(colors, textTheme),
                      )
                    : _buildSelectedTab(colors, textTheme),
              ),
            ),
            if (!keyboardVisible)
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border(
                      top: BorderSide(color: colors.outlineVariant),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _startCooking,
                      icon: const Icon(Icons.soup_kitchen_outlined),
                      label: const Text('Mulai Memasak'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(ColorScheme colors, TextTheme textTheme) {
    final theme = context.watch<ThemeProvider>();
    return SizedBox(
      height: 292,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _DetailImage(url: _recipe.imageUrl),
          const DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0x26000000),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.black26, Colors.transparent, Colors.black87],
                stops: [0, 0.48, 1],
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _HeroAction(
                  icon: Icons.arrow_back_rounded,
                  label: 'Kembali',
                  onTap: () => Navigator.maybePop(context),
                ),
                Row(
                  children: [
                    _HeroAction(
                      icon: theme.isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      label: theme.isDark
                          ? 'Gunakan tema terang'
                          : 'Gunakan tema gelap',
                      onTap: theme.toggleTheme,
                    ),
                    const SizedBox(width: 8),
                    _DetailFavoriteButton(recipe: _recipe),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_recipe.origin != null && _recipe.origin!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _recipe.origin!,
                      style: textTheme.labelSmall?.copyWith(
                        color: colors.onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Text(
                  _recipe.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineLarge?.copyWith(
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Colors.black38, blurRadius: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeSummary(
    ColorScheme colors,
    TextTheme textTheme,
    int? totalMinutes,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _MetaPill(
                      icon: Icons.schedule_outlined,
                      label: totalMinutes == null
                          ? 'Waktu —'
                          : '$totalMinutes menit',
                    ),
                    _MetaPill(
                      icon: Icons.restaurant_outlined,
                      label: '$_servings porsi',
                    ),
                    _MetaPill(
                      icon: Icons.local_fire_department_outlined,
                      label: _heatLabel(_recipe.spicinessLevel),
                    ),
                    _MetaPill(
                      icon: Icons.bar_chart_rounded,
                      label: _difficultyLabel(_recipe.difficulty),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: 'Sumber: ',
                    children: [
                      TextSpan(
                        text: _recipe.sourceName ??
                            (_recipe.source == RecipeSource.api
                                ? 'api-resep-masakan'
                                : 'Komunitas'),
                        style: TextStyle(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_recipe.source == RecipeSource.api ||
                          _recipe.sourceUrl?.isNotEmpty == true)
                        const TextSpan(text: ' ↗'),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              if (_recipe.categoryName != null)
                Flexible(
                  child: Text(
                    _recipe.categoryName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedTab(ColorScheme colors, TextTheme textTheme) {
    if (_loadingDetail) {
      return const _DetailLoading();
    }
    if (_detailErrorMessage != null) {
      return _DetailError(
        message: _detailErrorMessage!,
        onRetry: _loadFullRecipe,
      );
    }
    switch (_activeTab) {
      case 1:
        return _buildSteps(colors, textTheme);
      case 2:
        return _buildNutrition(colors, textTheme);
      case 3:
        return _buildNotes(colors, textTheme);
      default:
        return _buildIngredients(colors, textTheme);
    }
  }

  Widget _buildIngredients(ColorScheme colors, TextTheme textTheme) {
    final groups = [..._recipe.ingredientGroups]
      ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    if (groups.isEmpty) {
      return const _DetailEmpty(
        icon: Icons.inventory_2_outlined,
        message: 'Bahan resep ini belum tersedia.',
      );
    }

    final originalServings = _recipe.servings ?? _servings;
    final baseServings = originalServings < 1 ? 1 : originalServings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Atur Porsi', style: textTheme.titleMedium),
                    Text(
                      'Takaran bahan menyesuaikan',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _ServingControl(
                value: _servings,
                onDecrease: () => _changeServings(-1),
                onIncrease: () => _changeServings(1),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (final group in groups) ...[
          Text(group.name, style: textTheme.headlineMedium),
          const SizedBox(height: 8),
          _DetailCard(
            child: Column(
              children: [
                for (var i = 0; i < group.ingredients.length; i++) ...[
                  _IngredientRow(
                    ingredient: group.ingredients[i],
                    amount: _formatIngredient(
                      group.ingredients[i],
                      baseServings: baseServings,
                    ),
                  ),
                  if (i != group.ingredients.length - 1)
                    Divider(height: 1, color: colors.outlineVariant),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }

  Widget _buildSteps(ColorScheme colors, TextTheme textTheme) {
    final steps = [..._recipe.steps]
      ..sort((a, b) => a.stepNumber.compareTo(b.stepNumber));
    if (steps.isEmpty) {
      return const _DetailEmpty(
        icon: Icons.format_list_numbered_rounded,
        message: 'Langkah memasak resep ini belum tersedia.',
      );
    }
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          _StepCard(step: steps[i], fallbackNumber: i + 1),
          if (i != steps.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildNutrition(ColorScheme colors, TextTheme textTheme) {
    final nutrition = _recipe.nutrition;
    if (nutrition == null) {
      return const _DetailEmpty(
        icon: Icons.monitor_heart_outlined,
        message: 'Informasi gizi resep ini belum tersedia.',
      );
    }

    final serving = nutrition.serving ?? 'Per porsi';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: 'Informasi nilai gizi: ',
            children: [
              TextSpan(
                text: serving,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            _NutritionCard(
              title: 'Kalori',
              subtitle: 'Energi total',
              value: _formatNutrition(nutrition.calories, 'kkal'),
            ),
            _NutritionCard(
              title: 'Protein',
              subtitle: 'Daging sapi',
              value: _formatNutrition(nutrition.protein, 'g'),
            ),
            _NutritionCard(
              title: 'Lemak',
              subtitle: 'Santan & daging',
              value: _formatNutrition(nutrition.fat, 'g'),
            ),
            _NutritionCard(
              title: 'Karbohidrat',
              subtitle: 'Rempah alami',
              value: _formatNutrition(nutrition.carbohydrates, 'g'),
            ),
          ],
        ),
        if (nutrition.notes != null && nutrition.notes!.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            nutrition.notes!,
            style: textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildNotes(ColorScheme colors, TextTheme textTheme) {
    if (_loadingNote) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 44),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Catatan Pribadi', style: textTheme.titleMedium),
            ),
            TextButton.icon(
              onPressed: _openNoteForm,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Form Catatan'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          key: _noteFieldKey,
          controller: _noteController,
          focusNode: _noteFocus,
          minLines: 5,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Tulis catatan untuk resep ini…',
            alignLabelWithHint: true,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              borderSide: BorderSide(color: colors.outlineVariant),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              borderSide: BorderSide(color: colors.primary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              borderSide: BorderSide(color: colors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: const BorderRadius.all(Radius.circular(24)),
              borderSide: BorderSide(color: colors.error, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton(
            onPressed: _savingNote ? null : _saveNote,
            child: _savingNote
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Simpan Catatan'),
          ),
        ),
      ],
    );
  }

  String _formatIngredient(
    Ingredient ingredient, {
    required int baseServings,
  }) {
    final amount = ingredient.amount;
    if (amount == null) {
      return ingredient.notes?.isNotEmpty == true
          ? ingredient.notes!
          : 'Secukupnya';
    }
    final scaled = amount * _servings / baseServings;
    final amountText = scaled == scaled.roundToDouble()
        ? scaled.toInt().toString()
        : scaled.toStringAsFixed(1);
    return [amountText, ingredient.unit].whereType<String>().join(' ');
  }

  String _formatNutrition(double? value, String unit) {
    if (value == null) return '—';
    final number = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    return '$number $unit';
  }
}

class _DetailImage extends StatelessWidget {
  const _DetailImage({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (url == null || url!.isEmpty) {
      return ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Icon(Icons.restaurant, size: 46, color: colors.outline),
      );
    }
    return Image.network(
      url!,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(
        color: colors.surfaceContainerHigh,
        child: Icon(Icons.restaurant, size: 46, color: colors.outline),
      ),
    );
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      shape: const CircleBorder(),
      child: IconButton(
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 40, height: 40),
        padding: EdgeInsets.zero,
        onPressed: onTap,
        tooltip: label,
        icon: Icon(icon, size: 18),
        color: iconColor ?? Theme.of(context).colorScheme.primary,
      ),
    );
  }
}

class _DetailFavoriteButton extends StatelessWidget {
  const _DetailFavoriteButton({required this.recipe});

  final Recipe recipe;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FavoriteProvider>();
    final isFavorite = provider.isFavorite(recipe.favoriteKey);
    return _HeroAction(
      icon: isFavorite ? Icons.favorite : Icons.favorite_border,
      label: isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
      iconColor: isFavorite ? const Color(0xFFB4232F) : null,
      onTap: () async {
        final saved = await context.read<FavoriteProvider>().toggleFavorite(recipe);
        if (!saved && context.mounted) {
          final message = context.read<FavoriteProvider>().errorMessage;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message ?? 'Favorit belum dapat disimpan.')),
          );
        }
      },
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.primary),
          const SizedBox(width: 5),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _ServingControl extends StatelessWidget {
  const _ServingControl({
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onDecrease,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.remove, size: 18),
            tooltip: 'Kurangi porsi',
          ),
          Text('$value', style: Theme.of(context).textTheme.titleMedium),
          IconButton.filled(
            onPressed: onIncrease,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add, size: 18),
            tooltip: 'Tambah porsi',
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: child,
    );
  }
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({required this.ingredient, required this.amount});

  final Ingredient ingredient;
  final String amount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              ingredient.name,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            amount,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: colors.primary,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.step, required this.fallbackNumber});

  final RecipeStep step;
  final int fallbackNumber;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return _DetailCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              child: Text('${step.stepNumber > 0 ? step.stepNumber : fallbackNumber}'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (step.title.isNotEmpty)
                    Text(step.title, style: textTheme.titleMedium),
                  if (step.title.isNotEmpty) const SizedBox(height: 6),
                  Text(step.instruction, style: textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionCard extends StatelessWidget {
  const _NutritionCard({
    required this.title,
    required this.subtitle,
    required this.value,
  });

  final String title;
  final String subtitle;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return _DetailCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(title, style: textTheme.titleMedium),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: textTheme.headlineMedium?.copyWith(
                color: colors.primary,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailEmpty extends StatelessWidget {
  const _DetailEmpty({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(icon, size: 42, color: colors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _DetailLoading extends StatelessWidget {
  const _DetailLoading();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          CircularProgressIndicator(color: colors.primary),
          const SizedBox(height: 14),
          Text(
            'Memuat detail resep…',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, size: 42, color: colors.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }
}

int? _totalMinutes(Recipe recipe) {
  final total = (recipe.prepTimeMinutes ?? 0) + (recipe.cookTimeMinutes ?? 0);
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
      return '—';
  }
}

String _heatLabel(int? level) {
  if (level == null || level == 0) return 'Tidak Pedas';
  if (level == 1) return 'Sedikit Pedas';
  if (level == 2) return 'Sedang';
  return 'Pedas';
}
