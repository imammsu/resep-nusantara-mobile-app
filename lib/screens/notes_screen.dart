import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/routes.dart';
import '../models/note.dart';
import '../models/recipe.dart';
import '../providers/note_provider.dart';
import '../providers/recipe_provider.dart';
import '../widgets/theme_toggle_button.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  int _filter = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<NoteProvider>().loadNotes();
    });
  }

  Future<void> _openForm({Note? note}) async {
    final saved = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.noteForm,
      arguments: NoteFormRouteArgs(note: note),
    );
    if (saved == true && mounted) {
      await context.read<NoteProvider>().loadNotes(forceRefresh: true);
    }
  }

  Future<void> _deleteNote(Note note) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus catatan?'),
        content: const Text('Catatan yang dihapus tidak dapat dikembalikan.'),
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

    final provider = context.read<NoteProvider>();
    final deleted = await provider.deleteNote(note.key);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? 'Catatan berhasil dihapus.'
              : provider.errorMessage ?? 'Catatan belum dapat dihapus.',
        ),
      ),
    );
  }

  Future<void> _openRecipe(Note note, List<Recipe> recipes) async {
    final key = note.recipeKey ?? (note.key.startsWith('api:') || note.key.startsWith('user:') ? note.key : null);
    Recipe? recipe;
    for (final item in recipes) {
      if (item.favoriteKey == key) {
        recipe = item;
        break;
      }
    }
    if (recipe == null && key != null) {
      final separator = key.indexOf(':');
      if (separator > 0 && separator < key.length - 1) {
        final source = key.substring(0, separator) == RecipeSource.user.name
            ? RecipeSource.user
            : RecipeSource.api;
        final id = key.substring(separator + 1);
        recipe = await context.read<RecipeProvider>().loadDetail(
          source: source,
          id: id,
        );
      }
    }
    if (!mounted) return;
    if (recipe == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resep terkait belum tersedia.')),
      );
      return;
    }
    Navigator.of(context).pushNamed<void>(
      AppRoutes.recipeDetail,
      arguments: recipe,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context),
      child: Builder(
        builder: (context) {
          final colors = Theme.of(context).colorScheme;
          final provider = context.watch<NoteProvider>();
          final recipeProvider = context.watch<RecipeProvider>();
          final recipes = <Recipe>[
            ...recipeProvider.allRecipes,
            ...recipeProvider.myRecipes,
          ];
          final notes = provider.notes.where((note) {
            final recipeNote = _isRecipeNote(note);
            return _filter == 0 ||
                (_filter == 1 && recipeNote) ||
                (_filter == 2 && !recipeNote);
          }).toList(growable: false);

          return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  Material(
                    color: colors.surface,
                    shape: CircleBorder(side: BorderSide(color: colors.outlineVariant)),
                    child: IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      tooltip: 'Kembali',
                      style: IconButton.styleFrom(
                        fixedSize: const Size(40, 40),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tersimpan di Akun',
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            height: 16 / 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          'Catatan Pribadi',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 24,
                            height: 30 / 24,
                            fontWeight: FontWeight.w700,
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Catatan'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const ThemeToggleButton(compact: true),
                ],
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  _NoteFilterChip(label: 'Semua', selected: _filter == 0, onTap: () => setState(() => _filter = 0)),
                  const SizedBox(width: 8),
                  _NoteFilterChip(label: 'Catatan Resep', selected: _filter == 1, onTap: () => setState(() => _filter = 1)),
                  const SizedBox(width: 8),
                  _NoteFilterChip(label: 'Catatan Lainnya', selected: _filter == 2, onTap: () => setState(() => _filter = 2)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: provider.isLoading && provider.notes.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : provider.errorMessage != null && provider.notes.isEmpty
                  ? _LoadError(message: provider.errorMessage!, onRetry: () => provider.loadNotes(forceRefresh: true))
                  : notes.isEmpty
                  ? _EmptyNotes(onAdd: () => _openForm(), filter: _filter)
                  : RefreshIndicator(
                      onRefresh: () => provider.loadNotes(forceRefresh: true),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        itemCount: notes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final note = notes[index];
                          return _NoteCard(
                            note: note,
                            recipeNote: _isRecipeNote(note),
                            recipe: _findRecipeForNote(note, recipes),
                            onOpenRecipe: _hasRecipeLink(note)
                                ? () => _openRecipe(note, recipes)
                                : null,
                            onEdit: () => _openForm(note: note),
                            onDelete: () => _deleteNote(note),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
          );
        },
      ),
    );
  }

  bool _isRecipeNote(Note note) =>
      note.kind == 'recipe' ||
      note.recipeKey != null ||
      note.key.startsWith('api:') ||
      note.key.startsWith('user:');

  bool _hasRecipeLink(Note note) =>
      note.recipeKey != null ||
      note.key.startsWith('api:') ||
      note.key.startsWith('user:');

  Recipe? _findRecipeForNote(Note note, List<Recipe> recipes) {
    final key = note.recipeKey ?? note.key;
    for (final recipe in recipes) {
      if (recipe.favoriteKey == key) return recipe;
    }
    return null;
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.recipeNote,
    required this.recipe,
    required this.onOpenRecipe,
    required this.onEdit,
    required this.onDelete,
  });

  final Note note;
  final bool recipeNote;
  final Recipe? recipe;
  final VoidCallback? onOpenRecipe;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final title = recipeNote
        ? note.recipeName ??
            recipe?.name ??
            (onOpenRecipe != null
                ? _recipeNameFromKey(note.recipeKey ?? note.key)
                : note.title?.trim().isNotEmpty == true
                ? note.title!.trim()
                : 'Catatan Resep')
        : note.title?.trim().isNotEmpty == true
        ? note.title!.trim()
        : 'Catatan Dapur';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NoteKindBadge(recipeNote: recipeNote),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Diperbarui ${_formatDate(note.updatedAt)}',
            style: GoogleFonts.outfit(
              fontSize: 12,
              height: 16 / 12,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            note.text,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.outfit(
              fontSize: 14,
              height: 20 / 14,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (onOpenRecipe != null)
                TextButton(
                  onPressed: onOpenRecipe,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 30),
                    alignment: Alignment.centerLeft,
                    foregroundColor: colors.primary,
                    textStyle: GoogleFonts.outfit(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Buka Resep'),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_forward_rounded, size: 15),
                    ],
                  ),
                )
              else
                const Spacer(),
              const Spacer(),
              _SmallNoteAction(label: 'Edit', onTap: onEdit),
              const SizedBox(width: 8),
              _SmallNoteAction(label: 'Hapus', onTap: onDelete, destructive: true),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'tanggal tidak tersedia';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final local = date.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  String _recipeNameFromKey(String key) {
    final raw = key.contains(':') ? key.split(':').last : key;
    return raw
        .replaceAll('-', ' ')
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}

class _NoteKindBadge extends StatelessWidget {
  const _NoteKindBadge({required this.recipeNote});

  final bool recipeNote;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = recipeNote
        ? colors.primaryContainer
        : colors.secondaryContainer;
    final foreground = recipeNote
        ? colors.onPrimaryContainer
        : colors.onSecondaryContainer;
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          recipeNote ? 'Catatan Resep' : 'Lainnya',
          style: GoogleFonts.outfit(
            fontSize: 11,
            height: 14 / 11,
            fontWeight: FontWeight.w600,
            color: foreground,
          ),
        ),
      ),
    );
  }
}

class _SmallNoteAction extends StatelessWidget {
  const _SmallNoteAction({required this.label, required this.onTap, this.destructive = false});

  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(50, 28),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        foregroundColor: destructive ? colors.onSurfaceVariant : colors.primary,
        backgroundColor: destructive
            ? colors.surfaceContainerHigh
            : colors.surfaceContainerLowest,
        side: BorderSide(
          color: destructive ? Colors.transparent : colors.outlineVariant,
        ),
        textStyle: GoogleFonts.outfit(
          fontSize: 11,
          height: 14 / 11,
          fontWeight: FontWeight.w500,
        ),
      ),
      child: Text(label),
    );
  }
}

class _NoteFilterChip extends StatelessWidget {
  const _NoteFilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      visualDensity: const VisualDensity(horizontal: -1, vertical: -2),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      labelPadding: const EdgeInsets.symmetric(horizontal: 10),
      showCheckmark: false,
      selectedColor: colors.primary,
      backgroundColor: colors.surfaceContainerLowest,
      labelStyle: GoogleFonts.outfit(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: selected ? colors.onPrimary : colors.onSurfaceVariant,
      ),
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
      shape: const StadiumBorder(),
    );
  }
}

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes({required this.onAdd, required this.filter});

  final VoidCallback onAdd;
  final int filter;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_note_rounded, size: 44, color: colors.primary),
            const SizedBox(height: 12),
            Text(filter == 0 ? 'Belum ada catatan' : 'Catatan tidak ditemukan', style: textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              filter == 0 ? 'Simpan pengingat bumbu dan tips dapurmu di sini.' : 'Coba pilih kategori catatan yang lain.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            if (filter == 0) ...[
              const SizedBox(height: 16),
              FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add_rounded), label: const Text('Tambah Catatan')),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Coba Lagi')),
        ],
      ),
    ),
  );
}
