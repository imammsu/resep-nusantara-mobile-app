import 'package:flutter/material.dart';

import '../services/recipe_api_service.dart';

/// Versi awal: hanya membuktikan koneksi REST API (kategori) lewat FutureBuilder.
/// TODO (B + C): pencarian, chip sumber, grid RecipeCard, filter.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  // Sementara memanggil service langsung untuk uji koneksi.
  // Nanti diganti: UI -> RecipeProvider -> RecipeRepository.
  final _api = RecipeApiService();
  late Future<List<String>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.fetchCategoryNames();
  }

  void _retry() => setState(() => _future = _api.fetchCategoryNames());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jelajah')),
      body: FutureBuilder<List<String>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      snapshot.error.toString().replaceFirst('Exception: ', ''),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _retry,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }
          final categories = snapshot.data ?? const <String>[];
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Koneksi API berhasil: ${categories.length} kategori',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [for (final c in categories) Chip(label: Text(c))],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
