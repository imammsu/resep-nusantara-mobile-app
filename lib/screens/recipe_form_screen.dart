import 'package:flutter/material.dart';

/// Form resep belum memiliki input data resep.
///
/// Jangan mengirim data dummy ke backend. Screen ini akan dihubungkan ke
/// RecipeProvider.addRecipe setelah field form tersedia.
class RecipeFormScreen extends StatelessWidget {
  const RecipeFormScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Resep')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Form resep belum dibuat.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }
}
