import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

class MyRecipesScreen extends StatelessWidget {
  const MyRecipesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resepku')),
      body: const PlaceholderView(
        icon: Icons.menu_book_outlined,
        title: 'Resepku',
        note: 'TODO: daftar resep milik sendiri dengan menu Ubah dan Hapus.',
      ),
    );
  }
}
