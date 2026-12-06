import 'package:flutter/material.dart';

/// Placeholder form. TODO (B): form lengkap (Job 7) untuk tambah dan ubah.
/// Menunjukkan pola pengembalian data: Navigator.pop(context, hasil).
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
            FilledButton(
              onPressed: () => Navigator.pop(context, 'resep-dummy'),
              child: const Text('Simulasikan simpan'),
            ),
          ],
        ),
      ),
    );
  }
}
