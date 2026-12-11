import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../config/routes.dart';
import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/note_provider.dart';
import '../providers/recipe_provider.dart';
import '../providers/theme_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FavoriteProvider>().loadFavorites();
      context.read<RecipeProvider>().loadMyRecipes();
      context.read<NoteProvider>().loadNotes();
    });
  }

  Future<void> _confirmLogout() async {
    final colors = Theme.of(context).colorScheme;
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        backgroundColor: colors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: const Color(0xFFF3DEE2),
                  child: Icon(Icons.logout_rounded, color: colors.primary),
                ),
                const SizedBox(height: 16),
                Text(
                  'Keluar dari akun?',
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Kamu bisa masuk kembali kapan saja.',
                  textAlign: TextAlign.center,
                  style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(46),
                          shape: const StadiumBorder(),
                        ),
                        child: const Text('Keluar'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (yes == true && mounted) await context.read<AuthProvider>().logout();
  }

  Future<void> _clearCache() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus cache lokal?'),
        content: const Text(
          'Cache resep di perangkat akan dihapus. Data akun dan resep di cloud tetap aman.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus Cache'),
          ),
        ],
      ),
    );
    if (shouldClear != true || !mounted) return;

    final provider = context.read<RecipeProvider>();
    final cleared = await provider.clearLocalCache();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cleared
              ? 'Cache lokal berhasil dihapus.'
              : provider.errorMessage ?? 'Cache lokal belum dapat dihapus.',
        ),
      ),
    );
  }

  Future<void> _editProfile() async {
    final updated = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.editProfile,
    );
    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final auth = context.watch<AuthProvider>();
    final profile = auth.profile;
    final favoriteCount = context.watch<FavoriteProvider>().favorites.length;
    final recipeCount = context.watch<RecipeProvider>().myRecipes.length;
    final noteCount = context.watch<NoteProvider>().cachedNoteCount;
    final theme = context.watch<ThemeProvider>();
    final name = profile?.nama.trim().isNotEmpty == true
        ? profile!.nama.trim()
        : 'Pengguna Resep Nusantara';
    final email = profile?.email.isNotEmpty == true
        ? profile!.email
        : auth.user?.email ?? '';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Text('Profil Saya', style: textTheme.headlineLarge),
            const SizedBox(height: 14),
            _ProfileCard(
              name: name,
              email: email,
              joinedDate: profile?.createdAt,
              initials: _initials(name),
              favoriteCount: favoriteCount,
              recipeCount: recipeCount,
              noteCount: noteCount,
              onEdit: _editProfile,
            ),
            const SizedBox(height: 22),
            Text('Tampilan', style: textTheme.headlineMedium),
            const SizedBox(height: 10),
            _DisplaySettingsCard(
              colors: colors,
              isDark: theme.isDark,
              textSize: theme.recipeTextScale <= 0.95
                  ? 0
                  : theme.recipeTextScale >= 1.1
                  ? 2
                  : 1,
              onThemeChanged: (_) => theme.toggleTheme(),
              onTextSizeChanged: (value) => theme.setRecipeTextScale(
                const [0.9, 1.0, 1.15][value],
              ),
            ),
            const SizedBox(height: 22),
            Text('Data & Tentang', style: textTheme.headlineMedium),
            const SizedBox(height: 10),
            _DataAboutCard(onClearCache: _clearCache),
            const SizedBox(height: 18),
            _LogoutButton(onPressed: _confirmLogout),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.email,
    required this.joinedDate,
    required this.initials,
    required this.favoriteCount,
    required this.recipeCount,
    required this.noteCount,
    required this.onEdit,
  });

  final String name;
  final String email;
  final DateTime? joinedDate;
  final String initials;
  final int favoriteCount;
  final int recipeCount;
  final int noteCount;
  final VoidCallback onEdit;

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
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                child: Text(
                  initials,
                  style: textTheme.titleLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleLarge,
                    ),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      joinedDate == null
                          ? 'Bergabung dengan komunitas'
                          : 'Bergabung sejak ${_formatMonth(joinedDate!)} ${joinedDate!.year}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ProfileStat(
                  value: favoriteCount,
                  label: 'Favorit',
                  icon: Icons.favorite_border_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ProfileStat(
                  value: recipeCount,
                  label: 'Resepku',
                  icon: Icons.menu_book_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ProfileStat(
                  value: noteCount,
                  label: 'Catatan',
                  icon: Icons.edit_note_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onEdit,
              child: const Text('Ubah Profil'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({
    required this.value,
    required this.label,
    required this.icon,
  });

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$value', style: textTheme.titleLarge),
                const SizedBox(width: 6),
                Icon(icon, size: 16, color: colors.primary),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DisplaySettingsCard extends StatelessWidget {
  const _DisplaySettingsCard({
    required this.colors,
    required this.isDark,
    required this.textSize,
    required this.onThemeChanged,
    required this.onTextSizeChanged,
  });

  final ColorScheme colors;
  final bool isDark;
  final int textSize;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<int> onTextSizeChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(
              children: [
                Icon(Icons.nightlight_outlined, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mode Gelap', style: textTheme.titleMedium),
                      Text(
                        'Nyaman dipakai saat memasak malam',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(value: isDark, onChanged: onThemeChanged),
              ],
            ),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.text_fields_rounded, color: colors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ukuran Teks Resep', style: textTheme.titleMedium),
                          Text(
                            'Berlaku untuk daftar bahan dan langkah',
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var index = 0; index < 3; index++) ...[
                      if (index > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _TextSizeOption(
                          label: ['Kecil', 'Sedang', 'Besar'][index],
                          selected: textSize == index,
                          onTap: () => onTextSizeChanged(index),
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
    );
  }
}

class _TextSizeOption extends StatelessWidget {
  const _TextSizeOption({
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
    return Material(
      color: selected ? colors.primary : colors.surfaceContainerLow,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? colors.primary : colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _DataAboutCard extends StatelessWidget {
  const _DataAboutCard({required this.onClearCache});

  final VoidCallback onClearCache;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: colors.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ListTile(
            onTap: onClearCache,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.cleaning_services_outlined, color: colors.primary),
            title: Text('Hapus Cache Lokal', style: textTheme.titleMedium),
            subtitle: Text(
              'Data akun dan resep di cloud tetap aman',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
          Divider(height: 1, color: colors.outlineVariant),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: Icon(Icons.info_outline_rounded, color: colors.primary),
            title: Text('Resep Nusantara', style: textTheme.titleMedium),
            subtitle: Text(
              'Sumber: ${ApiConfig.sourceName} · Komunitas',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            trailing: Text('v1.0.0', style: textTheme.labelSmall),
          ),
        ],
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: colors.errorContainer,
          foregroundColor: colors.error,
        ),
        icon: const Icon(Icons.logout_rounded),
        label: const Text('Keluar dari Akun'),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final String _email;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthProvider>();
    _name = TextEditingController(text: auth.profile?.nama ?? '');
    _phone = TextEditingController(text: auth.profile?.telepon ?? '');
    _email = auth.profile?.email ?? auth.user?.email ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final updated = await auth.updateProfile(
      nama: _name.text.trim(),
      telepon: _phone.text.trim(),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!updated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Profil belum dapat diperbarui.'),
        ),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final name = _name.text.trim();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _EditProfileHeader(colors: colors, titleStyle: textTheme.headlineMedium),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 28),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        child: Text(
                          _initials(name),
                          style: textTheme.headlineMedium?.copyWith(
                            color: colors.onPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Foto dan email akun tidak dapat diubah',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _EditFieldLabel('Nama Lengkap *'),
                          TextFormField(
                            controller: _name,
                            textCapitalization: TextCapitalization.words,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Nama wajib diisi.'
                                : null,
                            decoration: _profileInput(
                              colors,
                              hint: 'Nama lengkap',
                              icon: Icons.person_outline_rounded,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const _EditFieldLabel('Nomor Telepon'),
                          TextFormField(
                            controller: _phone,
                            keyboardType: TextInputType.phone,
                            decoration: _profileInput(
                              colors,
                              hint: '08xxxxxxxxxx',
                              icon: Icons.phone_outlined,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const _EditFieldLabel('Email (Tetap)'),
                          TextFormField(
                            initialValue: _email,
                            enabled: false,
                            decoration: _profileInput(
                              colors,
                              hint: 'Email akun',
                              icon: Icons.lock_outline_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _saving ? null : _saveProfile,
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
                  label: Text(_saving ? 'Menyimpan…' : 'Simpan Perubahan'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditProfileHeader extends StatelessWidget {
  const _EditProfileHeader({required this.colors, required this.titleStyle});

  final ColorScheme colors;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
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
              tooltip: 'Kembali',
              icon: const Icon(Icons.arrow_back_rounded, size: 19),
            ),
          ),
          const SizedBox(width: 12),
          Text('Ubah Profil', style: titleStyle),
        ],
      ),
    );
  }
}

class _EditFieldLabel extends StatelessWidget {
  const _EditFieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: Theme.of(context).textTheme.labelMedium),
  );
}

InputDecoration _profileInput(
  ColorScheme colors, {
  required String hint,
  required IconData icon,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(999),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, size: 18, color: colors.primary),
    filled: true,
    fillColor: colors.surfaceContainerLow,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: colors.primary, width: 1.4),
    ),
  );
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
  final letters = parts.take(2).map((part) => part[0].toUpperCase()).join();
  return letters.isEmpty ? 'RN' : letters;
}

String _formatMonth(DateTime date) {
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
  return months[date.month - 1];
}
