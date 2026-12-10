import '../utils/wilayah_mapper.dart';
import 'model_parsers.dart';
import 'recipe.dart';

enum RecipeSourceFilter { all, community, api }

enum RecipeSpicinessFilter { notSpicy, medium, spicy }

extension RecipeSpicinessFilterCode on RecipeSpicinessFilter {
  String get code => name;

  static RecipeSpicinessFilter? fromCode(Object? value) {
    switch (value?.toString().toLowerCase()) {
      case 'notspicy':
      case 'not_spicy':
      case 'tidak_pedas':
        return RecipeSpicinessFilter.notSpicy;
      case 'medium':
      case 'sedang':
        return RecipeSpicinessFilter.medium;
      case 'spicy':
      case 'pedas':
        return RecipeSpicinessFilter.spicy;
      default:
        return null;
    }
  }
}

extension RecipeSourceFilterCode on RecipeSourceFilter {
  String get code => name;

  static RecipeSourceFilter fromCode(Object? value) {
    switch (value?.toString().toLowerCase()) {
      case 'community':
      case 'user':
        return RecipeSourceFilter.community;
      case 'api':
      case 'nusantara':
        return RecipeSourceFilter.api;
      default:
        return RecipeSourceFilter.all;
    }
  }
}

class RecipeFilter {
  const RecipeFilter({
    this.query = '',
    this.categorySlug,
    this.wilayah,
    this.cuisine,
    this.difficulty,
    this.spiciness,
    this.spicinessLevel,
    this.sourceFilter = RecipeSourceFilter.all,
  });

  final String query;
  final String? categorySlug;
  final String? wilayah;
  final String? cuisine;
  final RecipeDifficulty? difficulty;
  final RecipeSpicinessFilter? spiciness;

  /// Kept for backwards-compatible serialized filters that use an exact level.
  final int? spicinessLevel;
  final RecipeSourceFilter sourceFilter;

  bool get isEmpty =>
      query.trim().isEmpty &&
      categorySlug == null &&
      wilayah == null &&
      cuisine == null &&
      difficulty == null &&
      spiciness == null &&
      spicinessLevel == null &&
      sourceFilter == RecipeSourceFilter.all;

  int get activeCount {
    var count = 0;
    if (query.trim().isNotEmpty) count++;
    if (categorySlug != null) count++;
    if (wilayah != null) count++;
    if (cuisine != null) count++;
    if (difficulty != null) count++;
    if (spiciness != null || spicinessLevel != null) count++;
    if (sourceFilter != RecipeSourceFilter.all) count++;
    return count;
  }

  bool matches(Recipe recipe) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isNotEmpty) {
      final searchable = <String>[
        recipe.name,
        recipe.description ?? '',
        recipe.origin ?? '',
        recipe.categoryName ?? '',
        recipe.cuisineName ?? '',
        recipe.ownerName ?? '',
      ].join(' ').toLowerCase();
      if (!searchable.contains(normalizedQuery)) return false;
    }

    if (categorySlug != null &&
        recipe.categorySlug?.toLowerCase() != categorySlug!.toLowerCase()) {
      return false;
    }
    if (wilayah != null && wilayahOf(recipe.origin) != wilayah) return false;
    if (cuisine != null &&
        recipe.cuisineName?.toLowerCase() != cuisine!.toLowerCase()) {
      return false;
    }
    if (difficulty != null && recipe.difficulty != difficulty) return false;
    if (spiciness != null) {
      final level = recipe.spicinessLevel ?? 0;
      switch (spiciness!) {
        case RecipeSpicinessFilter.notSpicy:
          if (level != 0) return false;
        case RecipeSpicinessFilter.medium:
          if (level < 1 || level > 2) return false;
        case RecipeSpicinessFilter.spicy:
          if (level < 3) return false;
      }
    } else if (spicinessLevel != null &&
        recipe.spicinessLevel != spicinessLevel) {
      return false;
    }
    if (sourceFilter == RecipeSourceFilter.api &&
        recipe.source != RecipeSource.api) {
      return false;
    }
    if (sourceFilter == RecipeSourceFilter.community &&
        recipe.source != RecipeSource.user) {
      return false;
    }
    return true;
  }

  factory RecipeFilter.fromJson(Map<String, dynamic> json) =>
      RecipeFilter.fromMap(json);

  factory RecipeFilter.fromMap(Map<String, dynamic> map) {
    return RecipeFilter(
      query: map['query']?.toString() ?? '',
      categorySlug: stringOrNull(map['categorySlug'] ?? map['category_slug']),
      wilayah: stringOrNull(map['wilayah']),
      cuisine: stringOrNull(map['cuisine']),
      difficulty: RecipeDifficultyCode.fromCode(map['difficulty']),
      spiciness: RecipeSpicinessFilterCode.fromCode(
        map['spiciness'] ?? map['spiciness_filter'],
      ),
      spicinessLevel: intOrNull(map['spicinessLevel']),
      sourceFilter: RecipeSourceFilterCode.fromCode(map['sourceFilter']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'query': query,
      'categorySlug': categorySlug,
      'wilayah': wilayah,
      'cuisine': cuisine,
      'difficulty': difficulty?.name,
      'spiciness': spiciness?.code,
      'spicinessLevel': spicinessLevel,
      'sourceFilter': sourceFilter.name,
    };
  }

  Map<String, dynamic> toJson() => toMap();

  RecipeFilter copyWith({
    String? query,
    String? categorySlug,
    String? wilayah,
    String? cuisine,
    RecipeDifficulty? difficulty,
    RecipeSpicinessFilter? spiciness,
    int? spicinessLevel,
    RecipeSourceFilter? sourceFilter,
    bool clearCategorySlug = false,
    bool clearWilayah = false,
    bool clearCuisine = false,
    bool clearDifficulty = false,
    bool clearSpiciness = false,
    bool clearSpicinessLevel = false,
  }) {
    return RecipeFilter(
      query: query ?? this.query,
      categorySlug: clearCategorySlug
          ? null
          : categorySlug ?? this.categorySlug,
      wilayah: clearWilayah ? null : wilayah ?? this.wilayah,
      cuisine: clearCuisine ? null : cuisine ?? this.cuisine,
      difficulty: clearDifficulty ? null : difficulty ?? this.difficulty,
      spiciness: clearSpiciness ? null : spiciness ?? this.spiciness,
      spicinessLevel: clearSpicinessLevel
          ? null
          : spicinessLevel ?? this.spicinessLevel,
      sourceFilter: sourceFilter ?? this.sourceFilter,
    );
  }
}
