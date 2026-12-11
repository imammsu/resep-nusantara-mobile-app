import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/note.dart';
import '../models/recipe.dart';
import '../providers/note_provider.dart';
import '../providers/recipe_provider.dart';
import '../widgets/theme_toggle_button.dart';

class NoteFormScreen extends StatefulWidget {
  const NoteFormScreen({super.key, this.note, this.recipe});

  final Note? note;
  final Recipe? recipe;

  @override
  State<NoteFormScreen> createState() => _NoteFormScreenState();
}

class _NoteFormScreenState extends State<NoteFormScreen> {
  static const _quickLabels = <String>[
    'Takaran Bumbu',
    'Tips Dapur',
    'Belanja Bahan',
    'Favorit Keluarga',
  ];

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _textController = TextEditingController();
  final Set<String> _selectedLabels = <String>{'Takaran Bumbu'};
  Recipe? _selectedRecipe;
  bool _recipeNote = true;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    if (note == null) {
      _selectedRecipe = widget.recipe;
      if (widget.recipe != null) _titleController.text = widget.recipe!.name;
      return;
    }
    _titleController.text = note.title ??
        note.recipeName ??
        _findRecipe(context, note.recipeKey ?? note.key)?.name ??
        '';
    _textController.text = note.text;
    _recipeNote = note.kind == 'recipe' ||
        note.recipeKey != null ||
        note.key.startsWith('api:') ||
        note.key.startsWith('user:');
    _selectedLabels
      ..clear()
      ..addAll(note.labels);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<NoteProvider>();
    final recipe =
        _selectedRecipe ??
        widget.recipe ??
        _findRecipe(context, widget.note?.recipeKey);
    final legacyRecipeKey = widget.note?.key.startsWith('api:') == true ||
            widget.note?.key.startsWith('user:') == true
        ? widget.note?.key
        : null;
    final key = widget.note?.key ??
        'note:${DateTime.now().microsecondsSinceEpoch}';
    final saved = await provider.saveNoteEntry(
      Note(
        key: key,
        title: _titleController.text.trim(),
        text: _textController.text.trim(),
        kind: _recipeNote ? 'recipe' : 'other',
        recipeKey: _recipeNote
            ? recipe?.favoriteKey ?? widget.note?.recipeKey ?? legacyRecipeKey
            : null,
        recipeName: _recipeNote ? recipe?.name ?? widget.note?.recipeName : null,
        labels: _selectedLabels.toList(growable: false),
        updatedAt: DateTime.now(),
      ),
    );
    if (!mounted) return;

    if (saved) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Catatan belum dapat disimpan.'),
        ),
      );
    }
  }

  Recipe? _findRecipe(BuildContext context, String? key) {
    if (key == null) return null;
    final provider = context.read<RecipeProvider>();
    for (final recipe in [...provider.allRecipes, ...provider.myRecipes]) {
      if (recipe.favoriteKey == key) return recipe;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final noteProvider = context.watch<NoteProvider>();
    final recipes = _availableRecipes(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Catatan Pribadi', style: Theme.of(context).textTheme.bodySmall),
            Text(
              widget.note == null ? 'Tulis Catatan Baru' : 'Edit Catatan',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
        actions: const [ThemeToggleButton(compact: true)],
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Jenis Catatan', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Pilih apakah catatan ini terhubung ke resep tertentu atau pengingat dapur umum.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _TypeButton(
                                selected: _recipeNote,
                                icon: Icons.restaurant_menu_rounded,
                                label: 'Catatan Resep',
                                onTap: () => setState(() => _recipeNote = true),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _TypeButton(
                                selected: !_recipeNote,
                                icon: Icons.edit_note_rounded,
                                label: 'Catatan Lainnya',
                                onTap: () => setState(() => _recipeNote = false),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_recipeNote) ...[
                          _FieldLabel('Terkait Resep (Opsional)'),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<Recipe>(
                            initialValue: _selectedRecipe ??
                                _findRecipe(context, widget.note?.recipeKey),
                            isExpanded: true,
                            decoration: const InputDecoration(
                              hintText: 'Pilih resep',
                              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            ),
                            icon: const Icon(Icons.keyboard_arrow_down_rounded),
                            items: recipes
                                .map(
                                  (recipe) => DropdownMenuItem<Recipe>(
                                    value: recipe,
                                    child: Text(recipe.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  ),
                                )
                                .toList(),
                            onChanged: recipes.isEmpty
                                ? null
                                : (recipe) => setState(() => _selectedRecipe = recipe),
                          ),
                          const SizedBox(height: 16),
                        ],
                        _FieldLabel('Judul Catatan'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _titleController,
                          textCapitalization: TextCapitalization.sentences,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Judul catatan wajib diisi'
                              : null,
                          decoration: const InputDecoration(
                            hintText: 'Contoh: Kurangi cabai untuk porsi keluarga',
                            contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(child: _FieldLabel('Isi Catatan')),
                            ValueListenableBuilder<TextEditingValue>(
                              valueListenable: _textController,
                              builder: (context, value, _) => Text(
                                '${value.text.length} / 500',
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _textController,
                          minLines: 5,
                          maxLines: 5,
                          maxLength: 500,
                          textCapitalization: TextCapitalization.sentences,
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'Isi catatan wajib diisi'
                              : null,
                          decoration: const InputDecoration(
                            hintText: 'Tulis penyesuaian bumbu, takaran, durasi masak, atau pengingat belanja...',
                            alignLabelWithHint: true,
                            counterText: '',
                            contentPadding: EdgeInsets.all(14),
                            border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(22)),
                              borderSide: BorderSide(color: AppTheme.outline),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(22)),
                              borderSide: BorderSide(
                                color: AppTheme.primary,
                                width: 1.5,
                              ),
                            ),
                            errorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(22)),
                              borderSide: BorderSide(color: Color(0xFFBA1A1A)),
                            ),
                            focusedErrorBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.all(Radius.circular(22)),
                              borderSide: BorderSide(
                                color: Color(0xFFBA1A1A),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _FieldLabel('Label Cepat'),
                        const SizedBox(height: 7),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _quickLabels.map((label) {
                            final selected = _selectedLabels.contains(label);
                            return FilterChip(
                              label: Text(label),
                              selected: selected,
                              showCheckmark: false,
                              onSelected: (value) => setState(() {
                                if (value) {
                                  _selectedLabels.add(label);
                                } else {
                                  _selectedLabels.remove(label);
                                }
                              }),
                              backgroundColor: colors.surfaceContainerLow,
                              selectedColor: colors.primary,
                              labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: selected ? colors.onPrimary : colors.onSurfaceVariant,
                              ),
                              side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
                              shape: const StadiumBorder(),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.maybePop(context),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: noteProvider.isLoading ? null : _save,
                        icon: noteProvider.isLoading
                            ? const SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.check_rounded, size: 18),
                        label: Text(
                          widget.note == null
                              ? 'Simpan Catatan'
                              : 'Simpan Perubahan',
                        ),
                      ),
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

  List<Recipe> _availableRecipes(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final recipes = <Recipe>[
      ...provider.allRecipes,
      ...provider.myRecipes,
      if (widget.recipe != null) widget.recipe!,
    ];
    final byKey = <String, Recipe>{};
    for (final recipe in recipes) {
      byKey[recipe.favoriteKey] = recipe;
    }
    return byKey.values.toList();
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: child,
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 14),
  );
}

class _TypeButton extends StatelessWidget {
  const _TypeButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        foregroundColor: selected ? colors.onPrimary : colors.onSurfaceVariant,
        backgroundColor: selected ? colors.primary : colors.surfaceContainerLow,
        side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
        shape: const StadiumBorder(),
        textStyle: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}
