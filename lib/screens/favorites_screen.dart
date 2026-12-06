import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorit')),
      body: const PlaceholderView(
        icon: Icons.favorite_border,
        title: 'Favorit',
        note: 'TODO: daftar resep favorit (Firestore + cache lokal).',
      ),
    );
  }
}
