import 'package:flutter/material.dart';

import '../config/routes.dart';
import 'explore_screen.dart';
import 'favorites_screen.dart';
import 'my_recipes_screen.dart';
import 'profile_screen.dart';

/// Kerangka navigasi: 4 tab + tombol aksi "+" di tengah (bukan tab).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0; // 0 Jelajah, 1 Favorit, 2 Resepku, 3 Profil

  static const List<Widget> _screens = [
    ExploreScreen(),
    FavoritesScreen(),
    MyRecipesScreen(),
    ProfileScreen(),
  ];

  Future<void> _addRecipe() async {
    final result = await Navigator.of(context).pushNamed(AppRoutes.recipeForm);
    if (!mounted || result == null) return;
    setState(() => _index = 2); // setelah tambah, pindah ke Resepku
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Resep berhasil ditambahkan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      floatingActionButton: FloatingActionButton(
        onPressed: _addRecipe,
        tooltip: 'Tambah resep',
        child: const Icon(Icons.add),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        height: 64,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            _NavItem(
              icon: Icons.explore_outlined,
              selectedIcon: Icons.explore,
              label: 'Jelajah',
              selected: _index == 0,
              onTap: () => setState(() => _index = 0),
            ),
            _NavItem(
              icon: Icons.favorite_border,
              selectedIcon: Icons.favorite,
              label: 'Favorit',
              selected: _index == 1,
              onTap: () => setState(() => _index = 1),
            ),
            const SizedBox(width: 72), // ruang untuk tombol tengah
            _NavItem(
              icon: Icons.menu_book_outlined,
              selectedIcon: Icons.menu_book,
              label: 'Resepku',
              selected: _index == 2,
              onTap: () => setState(() => _index = 2),
            ),
            _NavItem(
              icon: Icons.person_outline,
              selectedIcon: Icons.person,
              label: 'Profil',
              selected: _index == 3,
              onTap: () => setState(() => _index = 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? selectedIcon : icon, color: color),
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
