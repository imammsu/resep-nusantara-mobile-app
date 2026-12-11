import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/ingredient.dart';
import '../models/ingredient_group.dart';
import '../models/nutrition.dart';
import '../models/recipe.dart';
import '../models/recipe_step.dart';
import '../providers/recipe_provider.dart';
import '../widgets/theme_toggle_button.dart';

class RecipeFormScreen extends StatefulWidget {
  const RecipeFormScreen({this.initialRecipe, super.key});

  final Recipe? initialRecipe;

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _prepTime = TextEditingController();
  final _cookTime = TextEditingController();
  final _servings = TextEditingController(text: '2');
  final _imageUrl = TextEditingController();
  final _nutritionServing = TextEditingController();
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _fat = TextEditingController();
  final _carbohydrates = TextEditingController();
  late final List<_IngredientInput> _ingredients;
  late final List<_StepInput> _steps;

  String? _categorySlug;
  String? _origin;
  RecipeDifficulty _difficulty = RecipeDifficulty.easy;
  int _spiciness = 2;
  bool _saving = false;

  static const _origins = [
    'Aceh',
    'Sumatera Utara',
    'Sumatera Barat',
    'Riau',
    'Jambi',
    'Sumatera Selatan',
    'Bengkulu',
    'Lampung',
    'Kepulauan Bangka Belitung',
    'Kepulauan Riau',
    'DKI Jakarta',
    'Jawa Barat',
    'Jawa Tengah',
    'DI Yogyakarta',
    'Jawa Timur',
    'Banten',
    'Bali',
    'Nusa Tenggara Barat',
    'Nusa Tenggara Timur',
    'Kalimantan Barat',
    'Kalimantan Tengah',
    'Kalimantan Selatan',
    'Kalimantan Timur',
    'Kalimantan Utara',
    'Sulawesi Utara',
    'Sulawesi Tengah',
    'Sulawesi Selatan',
    'Sulawesi Tenggara',
    'Gorontalo',
    'Sulawesi Barat',
    'Maluku',
    'Maluku Utara',
    'Papua',
    'Papua Barat',
  ];

  @override
  void initState() {
    super.initState();
    _initializeFromRecipe(widget.initialRecipe);
    _imageUrl.addListener(_onImageUrlChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<RecipeProvider>();
      if (provider.categories.isEmpty) provider.loadCategories();
    });
  }

  void _initializeFromRecipe(Recipe? recipe) {
    if (recipe == null) {
      _ingredients = [_IngredientInput()];
      _steps = [_StepInput()];
      return;
    }

    _name.text = recipe.name;
    _description.text = recipe.description ?? '';
    _prepTime.text = recipe.prepTimeMinutes?.toString() ?? '';
    _cookTime.text = recipe.cookTimeMinutes?.toString() ?? '';
    _servings.text = recipe.servings?.toString() ?? '';
    _imageUrl.text = recipe.imageUrl ?? '';
    _categorySlug = recipe.categorySlug;
    _origin = recipe.origin;
    _difficulty = recipe.difficulty ?? RecipeDifficulty.easy;
    _spiciness = recipe.spicinessLevel ?? 2;

    final nutrition = recipe.nutrition;
    _nutritionServing.text = nutrition?.serving ?? '';
    _calories.text = nutrition?.calories?.toString() ?? '';
    _protein.text = nutrition?.protein?.toString() ?? '';
    _fat.text = nutrition?.fat?.toString() ?? '';
    _carbohydrates.text = nutrition?.carbohydrates?.toString() ?? '';

    final ingredients = recipe.ingredientGroups
        .expand((group) => group.ingredients)
        .toList(growable: false);
    _ingredients = ingredients.isEmpty
        ? [_IngredientInput()]
        : [
            for (final ingredient in ingredients)
              _IngredientInput(
                amount: ingredient.amount?.toString() ?? '',
                unit: ingredient.unit ?? '',
                name: ingredient.name,
              ),
          ];
    final steps = [...recipe.steps]
      ..sort((a, b) => a.stepNumber.compareTo(b.stepNumber));
    _steps = steps.isEmpty
        ? [_StepInput()]
        : [
            for (final step in steps)
              _StepInput(title: step.title, instruction: step.instruction),
          ];
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _prepTime.dispose();
    _cookTime.dispose();
    _servings.dispose();
    _imageUrl.removeListener(_onImageUrlChanged);
    _imageUrl.dispose();
    _nutritionServing.dispose();
    _calories.dispose();
    _protein.dispose();
    _fat.dispose();
    _carbohydrates.dispose();
    for (final item in _ingredients) {
      item.dispose();
    }
    for (final step in _steps) {
      step.dispose();
    }
    super.dispose();
  }

  void _onImageUrlChanged() {
    if (mounted) setState(() {});
  }

  void _addIngredient() => setState(() => _ingredients.add(_IngredientInput()));

  void _removeIngredient(int index) {
    if (_ingredients.length == 1) {
      _ingredients[index].clear();
      setState(() {});
      return;
    }
    final removed = _ingredients.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  void _addStep() => setState(() => _steps.add(_StepInput()));

  void _removeStep(int index) {
    if (_steps.length == 1) {
      _steps[index].clear();
      setState(() {});
      return;
    }
    final removed = _steps.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  Future<void> _saveRecipe(List<Category> categories) async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final ingredients = _ingredients
        .where((item) => item.name.text.trim().isNotEmpty)
        .map(
          (item) => Ingredient(
            name: item.name.text.trim(),
            amount: double.tryParse(item.amount.text.trim()),
            unit: item.unit.text.trim().isEmpty ? null : item.unit.text.trim(),
          ),
        )
        .toList(growable: false);
    final steps = _steps
        .where((step) => step.instruction.text.trim().isNotEmpty)
        .toList(growable: false);

    if (ingredients.isEmpty || steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi setidaknya satu bahan dan satu langkah memasak.'),
        ),
      );
      return;
    }

    Category? category;
    for (final item in categories) {
      if (item.slug == _categorySlug) {
        category = item;
        break;
      }
    }
    final nutrition = _nutritionValue();
    final recipe = Recipe(
      source: RecipeSource.user,
      id: widget.initialRecipe?.id ?? '',
      name: _name.text.trim(),
      description: _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      categorySlug: category?.slug ?? widget.initialRecipe?.categorySlug,
      categoryName: category?.name ?? widget.initialRecipe?.categoryName,
      origin: _origin,
      difficulty: _difficulty,
      spicinessLevel: _spiciness,
      prepTimeMinutes: int.tryParse(_prepTime.text.trim()),
      cookTimeMinutes: int.tryParse(_cookTime.text.trim()),
      servings: int.tryParse(_servings.text.trim()),
      imageUrl: _imageUrl.text.trim().isEmpty ? null : _imageUrl.text.trim(),
      ingredientGroups: [
        IngredientGroup(
          name: 'Bahan Utama',
          orderIndex: 0,
          ingredients: ingredients,
        ),
      ],
      steps: [
        for (var index = 0; index < steps.length; index++)
          RecipeStep(
            stepNumber: index + 1,
            title: steps[index].title.text.trim().isEmpty
                ? 'Langkah ${index + 1}'
                : steps[index].title.text.trim(),
            instruction: steps[index].instruction.text.trim(),
          ),
      ],
      nutrition: nutrition,
      ownerId: widget.initialRecipe?.ownerId,
      ownerName: widget.initialRecipe?.ownerName,
      createdAt: widget.initialRecipe?.createdAt,
      updatedAt: DateTime.now(),
      sourceName: widget.initialRecipe?.sourceName,
      sourceUrl: widget.initialRecipe?.sourceUrl,
    );

    setState(() => _saving = true);
    final provider = context.read<RecipeProvider>();
    final saved = widget.initialRecipe == null
        ? await provider.addRecipe(recipe)
        : await provider.updateRecipe(recipe);
    if (!mounted) return;
    setState(() => _saving = false);
    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Resep belum dapat disimpan.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  Nutrition? _nutritionValue() {
    final values = [
      _calories.text,
      _protein.text,
      _fat.text,
      _carbohydrates.text,
    ];
    if (_nutritionServing.text.trim().isEmpty &&
        values.every((value) => value.trim().isEmpty)) {
      return null;
    }
    return Nutrition(
      serving: _nutritionServing.text.trim().isEmpty
          ? null
          : _nutritionServing.text.trim(),
      calories: double.tryParse(_calories.text.trim()),
      protein: double.tryParse(_protein.text.trim()),
      fat: double.tryParse(_fat.text.trim()),
      carbohydrates: double.tryParse(_carbohydrates.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final categories = context.watch<RecipeProvider>().categories;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
          _buildHeader(colors, textTheme),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                  children: [
                    _buildBasicInfo(colors, textTheme, categories),
                    const SizedBox(height: 18),
                    _buildIngredients(colors, textTheme),
                    const SizedBox(height: 18),
                    _buildSteps(colors, textTheme),
                    const SizedBox(height: 18),
                    _buildNutrition(colors, textTheme),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border(top: BorderSide(color: colors.outlineVariant)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : () => _saveRecipe(categories),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(
                      _saving
                          ? 'Menyimpan…'
                          : widget.initialRecipe == null
                          ? 'Simpan Resep'
                          : 'Simpan Perubahan',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ColorScheme colors, TextTheme textTheme) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Material(
            color: colors.surfaceContainerLowest,
            shape: CircleBorder(side: BorderSide(color: colors.outlineVariant)),
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.arrow_back_rounded, size: 19),
              tooltip: 'Kembali',
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              widget.initialRecipe == null ? 'Tambah Resep' : 'Ubah Resep',
              style: textTheme.headlineMedium,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Komunitas',
              style: textTheme.labelSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const ThemeToggleButton(compact: true),
        ],
      ),
    );
  }

  Widget _buildBasicInfo(
    ColorScheme colors,
    TextTheme textTheme,
    List<Category> categories,
  ) {
    return _FormSection(
      title: 'Informasi Dasar',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FieldLabel('Nama Resep *'),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Nama resep wajib diisi.'
                : null,
            decoration: _inputDecoration(
              colors,
              hint: 'Contoh: Ayam Geprek Sambal Bawang',
            ),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Deskripsi Singkat'),
          TextFormField(
            controller: _description,
            minLines: 2,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
              colors,
              hint: 'Ceritakan cita rasa atau asal resep ini…',
              radius: 18,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Kategori'),
                    DropdownButtonFormField<String>(
                      key: ValueKey('${categories.length}-$_categorySlug'),
                      initialValue: categories.any(
                        (category) => category.slug == _categorySlug,
                      )
                          ? _categorySlug
                          : null,
                      isExpanded: true,
                      decoration: _inputDecoration(colors),
                      hint: Text(
                        categories.isEmpty ? 'Memuat…' : 'Pilih kategori',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      items: [
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category.slug,
                            child: Text(
                              category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: categories.isEmpty
                          ? null
                          : (value) => setState(() => _categorySlug = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _FieldLabel('Daerah Asal'),
                    DropdownButtonFormField<String>(
                      initialValue: _origin,
                      isExpanded: true,
                      decoration: _inputDecoration(colors),
                      hint: const Text('Pilih daerah'),
                      items: [
                        for (final origin in _origins)
                          DropdownMenuItem(
                            value: origin,
                            child: Text(
                              origin,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _origin = value),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _NumberField(
                  label: 'Siap (mnt)',
                  controller: _prepTime,
                  colors: colors,
                  allowEmpty: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NumberField(
                  label: 'Masak (mnt)',
                  controller: _cookTime,
                  colors: colors,
                  allowEmpty: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _NumberField(
                  label: 'Porsi',
                  controller: _servings,
                  colors: colors,
                  allowEmpty: false,
                  minimum: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Tingkat Kesulitan'),
          const SizedBox(height: 6),
          _OptionRow<RecipeDifficulty>(
            selected: _difficulty,
            options: const [
              (RecipeDifficulty.easy, 'Mudah'),
              (RecipeDifficulty.medium, 'Sedang'),
              (RecipeDifficulty.hard, 'Sulit'),
            ],
            onSelected: (value) => setState(() => _difficulty = value),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('Tingkat Pedas'),
          const SizedBox(height: 6),
          _OptionRow<int>(
            selected: _spiciness,
            options: const [(0, 'Tidak Pedas'), (2, 'Sedang'), (3, 'Pedas')],
            onSelected: (value) => setState(() => _spiciness = value),
          ),
          const SizedBox(height: 14),
          const _FieldLabel('URL Foto Resep (opsional, https://)'),
          TextFormField(
            controller: _imageUrl,
            keyboardType: TextInputType.url,
            decoration: _inputDecoration(
              colors,
              hint: 'https://contoh.com/foto-masakan.jpg',
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return null;
              final uri = Uri.tryParse(text);
              if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
                return 'Masukkan URL https yang valid.';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          _PhotoPreview(url: _imageUrl.text, colors: colors, textTheme: textTheme),
        ],
      ),
    );
  }

  Widget _buildIngredients(ColorScheme colors, TextTheme textTheme) {
    return _FormSection(
      title: 'Daftar Bahan *',
      trailing: _AddButton(label: 'Tambah', onTap: _addIngredient),
      child: Column(
        children: [
          for (var index = 0; index < _ingredients.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            _IngredientInputRow(
              input: _ingredients[index],
              colors: colors,
              onRemove: () => _removeIngredient(index),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSteps(ColorScheme colors, TextTheme textTheme) {
    return _FormSection(
      title: 'Langkah Memasak *',
      trailing: _AddButton(label: 'Tambah', onTap: _addStep),
      child: Column(
        children: [
          for (var index = 0; index < _steps.length; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            _StepInputCard(
              number: index + 1,
              input: _steps[index],
              colors: colors,
              onRemove: () => _removeStep(index),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNutrition(ColorScheme colors, TextTheme textTheme) {
    return _FormSection(
      title: 'Informasi Gizi',
      trailing: Text(
        'Opsional',
        style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Takaran Sajian'),
          TextField(
            controller: _nutritionServing,
            decoration: _inputDecoration(colors, hint: 'Contoh: Per 100g sajian'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DecimalField(
                  label: 'Kalori (kkal)',
                  controller: _calories,
                  colors: colors,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DecimalField(
                  label: 'Protein (g)',
                  controller: _protein,
                  colors: colors,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _DecimalField(
                  label: 'Lemak (g)',
                  controller: _fat,
                  colors: colors,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DecimalField(
                  label: 'Karbohidrat (g)',
                  controller: _carbohydrates,
                  colors: colors,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IngredientInput {
  _IngredientInput({String amount = '', String unit = '', String name = ''}) {
    this.amount.text = amount;
    this.unit.text = unit;
    this.name.text = name;
  }

  final amount = TextEditingController();
  final unit = TextEditingController();
  final name = TextEditingController();

  void clear() {
    amount.clear();
    unit.clear();
    name.clear();
  }

  void dispose() {
    amount.dispose();
    unit.dispose();
    name.dispose();
  }
}

class _StepInput {
  _StepInput({String title = '', String instruction = ''}) {
    this.title.text = title;
    this.instruction.text = instruction;
  }

  final title = TextEditingController();
  final instruction = TextEditingController();

  void clear() {
    title.clear();
    instruction.clear();
  }

  void dispose() {
    title.dispose();
    instruction.dispose();
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    required this.child,
    this.trailing,
  });

  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: textTheme.titleMedium)),
              ?trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.controller,
    required this.colors,
    required this.allowEmpty,
    this.minimum,
  });

  final String label;
  final TextEditingController controller;
  final ColorScheme colors;
  final bool allowEmpty;
  final int? minimum;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) {
              return allowEmpty ? null : 'Wajib';
            }
            final number = int.tryParse(text);
            if (number == null || number < (minimum ?? 0)) return 'Cek';
            return null;
          },
          decoration: _inputDecoration(colors, hint: '0'),
        ),
      ],
    );
  }
}

class _DecimalField extends StatelessWidget {
  const _DecimalField({
    required this.label,
    required this.controller,
    required this.colors,
  });

  final String label;
  final TextEditingController controller;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label),
        TextFormField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isNotEmpty && double.tryParse(text) == null) {
              return 'Cek';
            }
            return null;
          },
          decoration: _inputDecoration(colors),
        ),
      ],
    );
  }
}

class _IngredientInputRow extends StatelessWidget {
  const _IngredientInputRow({
    required this.input,
    required this.colors,
    required this.onRemove,
  });

  final _IngredientInput input;
  final ColorScheme colors;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 56,
          child: TextField(
            controller: input.amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            decoration: _inputDecoration(
              colors,
              hint: '1',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 9,
              ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        SizedBox(
          width: 72,
          child: TextField(
            controller: input.unit,
            textAlign: TextAlign.center,
            decoration: _inputDecoration(
              colors,
              hint: 'unit',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 9,
              ),
            ),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: TextFormField(
            controller: input.name,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
              colors,
              hint: 'Nama bahan',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 9,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        _RemoveFieldButton(
          onPressed: onRemove,
          backgroundColor: colors.surfaceContainerLow,
        ),
      ],
    );
  }
}

class _StepInputCard extends StatelessWidget {
  const _StepInputCard({
    required this.number,
    required this.input,
    required this.colors,
    required this.onRemove,
  });

  final int number;
  final _StepInput input;
  final ColorScheme colors;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                child: Text(
                  '$number',
                  style: textTheme.labelMedium?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: input.title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _inputDecoration(
                    colors,
                    hint: 'Judul langkah',
                    fillColor: colors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 9,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _RemoveFieldButton(
                onPressed: onRemove,
                backgroundColor: colors.surface,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: input.instruction,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: _inputDecoration(
              colors,
              hint: 'Jelaskan langkah memasaknya…',
              fillColor: colors.surface,
              radius: 20,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RemoveFieldButton extends StatelessWidget {
  const _RemoveFieldButton({
    required this.onPressed,
    required this.backgroundColor,
  });

  final VoidCallback onPressed;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: backgroundColor,
      shape: const CircleBorder(),
      child: IconButton(
        onPressed: onPressed,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
        padding: EdgeInsets.zero,
        tooltip: 'Hapus',
        icon: Icon(
          Icons.close_rounded,
          size: 17,
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.selected,
    required this.options,
    required this.onSelected,
  });

  final T selected;
  final List<(T, String)> options;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var index = 0; index < options.length; index++) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onSelected(options[index].$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 40,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: selected == options[index].$1
                      ? colors.surfaceContainerLow
                      : colors.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected == options[index].$1
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      selected == options[index].$1
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      size: 17,
                      color: selected == options[index].$1
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        options[index].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 16, color: colors.primary),
            const SizedBox(width: 3),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoPreview extends StatelessWidget {
  const _PhotoPreview({
    required this.url,
    required this.colors,
    required this.textTheme,
  });

  final String url;
  final ColorScheme colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final validUrl = uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 64,
              height: 52,
              child: validUrl
                  ? Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _emptyPreview(),
                    )
                  : _emptyPreview(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pratinjau Foto', style: textTheme.labelLarge),
                Text(
                  validUrl
                      ? 'Foto resep siap ditampilkan'
                      : 'Gunakan tautan https:// yang valid',
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyPreview() => ColoredBox(
    color: colors.surfaceContainerHigh,
    child: Icon(Icons.image_outlined, color: colors.outline),
  );
}

InputDecoration _inputDecoration(
  ColorScheme colors, {
  String? hint,
  double radius = 999,
  Color? fillColor,
  EdgeInsetsGeometry? contentPadding,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(radius),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  return InputDecoration(
    hintText: hint,
    isDense: true,
    filled: true,
    fillColor: fillColor ?? colors.surfaceContainerLow,
    contentPadding:
        contentPadding ??
        const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: colors.primary, width: 1.4),
    ),
    errorBorder: border.copyWith(
      borderSide: BorderSide(color: colors.error),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(color: colors.error, width: 1.4),
    ),
  );
}
