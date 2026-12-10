import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/recipe_filter.dart';
import '../providers/recipe_provider.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<RecipeProvider>().initializeExplore();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() {
    return context.read<RecipeProvider>().initializeExplore(refresh: true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RecipeProvider>();
    final recipes = provider.filteredRecipes;
    final hasNoData =
        recipes.isEmpty &&
        provider.apiRecipes.isEmpty &&
        provider.communityRecipes.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Jelajah'),
        actions: [
          IconButton(
            onPressed: provider.isLoading ? null : _refresh,
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: hasNoData && provider.isInitializing
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSearch(context, provider),
                  const SizedBox(height: 12),
                  _buildSourceFilters(context, provider),
                  const SizedBox(height: 16),
                  _buildCategoryFilters(context, provider),
                  if (provider.isLoading) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                  ],
                  if (provider.apiErrorMessage != null) ...[
                    const SizedBox(height: 12),
                    _WarningBanner(
                      message:
                          'Sumber Nusantara: '
                          '${provider.apiErrorMessage}',
                    ),
                  ],
                  if (provider.communityErrorMessage != null) ...[
                    const SizedBox(height: 8),
                    _WarningBanner(
                      message:
                          'Sumber Komunitas: '
                          '${provider.communityErrorMessage}',
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    '${recipes.length} resep ditemukan',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (recipes.isEmpty)
                    _buildEmptyState(context, provider)
                  else
                    ...recipes.map(
                      (recipe) => Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            child: Icon(
                              recipe.source.name == 'user'
                                  ? Icons.people_outline
                                  : Icons.restaurant_menu,
                            ),
                          ),
                          title: Text(recipe.name),
                          subtitle: Text(
                            [
                              if (recipe.origin != null) recipe.origin!,
                              if (recipe.ownerName != null)
                                'oleh ${recipe.ownerName}',
                            ].join(' · '),
                          ),
                          trailing: recipe.source.name == 'user'
                              ? const Chip(label: Text('Komunitas'))
                              : const Chip(label: Text('Nusantara')),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildSearch(BuildContext context, RecipeProvider provider) {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        labelText: 'Cari resep',
        hintText: 'Contoh: soto atau rendang',
        prefixIcon: const Icon(Icons.search),
        suffixIcon: provider.filter.query.isEmpty
            ? null
            : IconButton(
                onPressed: () {
                  _searchController.clear();
                  provider.applyFilter(provider.filter.copyWith(query: ''));
                },
                icon: const Icon(Icons.clear),
              ),
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) {
        provider.applyFilter(provider.filter.copyWith(query: value));
      },
    );
  }

  Widget _buildSourceFilters(BuildContext context, RecipeProvider provider) {
    return Wrap(
      spacing: 8,
      children: [
        _sourceChip(context, provider, 'Semua', RecipeSourceFilter.all),
        _sourceChip(
          context,
          provider,
          'Komunitas',
          RecipeSourceFilter.community,
        ),
        _sourceChip(context, provider, 'Nusantara', RecipeSourceFilter.api),
      ],
    );
  }

  Widget _sourceChip(
    BuildContext context,
    RecipeProvider provider,
    String label,
    RecipeSourceFilter source,
  ) {
    return ChoiceChip(
      label: Text(label),
      selected: provider.filter.sourceFilter == source,
      onSelected: (_) {
        provider.applyFilter(provider.filter.copyWith(sourceFilter: source));
      },
    );
  }

  Widget _buildCategoryFilters(BuildContext context, RecipeProvider provider) {
    if (provider.categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: provider.categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = provider.categories[index];
          final selected = provider.filter.categorySlug == category.slug;
          return FilterChip(
            label: Text(category.name),
            selected: selected,
            onSelected: (_) {
              provider.applyFilter(
                selected
                    ? provider.filter.copyWith(clearCategorySlug: true)
                    : provider.filter.copyWith(categorySlug: category.slug),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, RecipeProvider provider) {
    final hasFilter = provider.hasActiveFilter;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          const Icon(Icons.search_off, size: 48),
          const SizedBox(height: 12),
          Text(
            hasFilter
                ? 'Tidak ada resep yang cocok.'
                : provider.errorMessage ?? 'Resep belum tersedia.',
            textAlign: TextAlign.center,
          ),
          if (hasFilter) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: provider.resetFilter,
              child: const Text('Reset filter'),
            ),
          ],
        ],
      ),
    );
  }
}

class _WarningBanner extends StatelessWidget {
  const _WarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message),
    );
  }
}
