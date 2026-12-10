import 'ingredient.dart';
import 'ingredient_group.dart';
import 'model_parsers.dart';
import 'nutrition.dart';
import 'recipe_step.dart';

enum RecipeSource { api, user }

extension RecipeSourceCode on RecipeSource {
  String get code => name;

  static RecipeSource fromCode(Object? value) {
    return value.toString().toLowerCase() == 'user'
        ? RecipeSource.user
        : RecipeSource.api;
  }
}

enum RecipeDifficulty { easy, medium, hard }

extension RecipeDifficultyCode on RecipeDifficulty {
  String get code => name;

  static RecipeDifficulty? fromCode(Object? value) {
    switch (value?.toString().toLowerCase()) {
      case 'easy':
      case 'mudah':
        return RecipeDifficulty.easy;
      case 'medium':
      case 'sedang':
        return RecipeDifficulty.medium;
      case 'hard':
      case 'sulit':
        return RecipeDifficulty.hard;
      default:
        return null;
    }
  }
}

class Recipe {
  const Recipe({
    required this.source,
    required this.id,
    required this.name,
    this.description,
    this.categorySlug,
    this.categoryName,
    this.cuisineName,
    this.origin,
    this.difficulty,
    this.spicinessLevel,
    this.prepTimeMinutes,
    this.cookTimeMinutes,
    this.servings,
    this.imageUrl,
    this.ingredientGroups = const <IngredientGroup>[],
    this.steps = const <RecipeStep>[],
    this.nutrition,
    this.ownerId,
    this.ownerName,
    this.createdAt,
    this.updatedAt,
    this.sourceName,
    this.sourceUrl,
  });

  final RecipeSource source;
  final String id;
  final String name;
  final String? description;
  final String? categorySlug;
  final String? categoryName;
  final String? cuisineName;
  final String? origin;
  final RecipeDifficulty? difficulty;
  final int? spicinessLevel;
  final int? prepTimeMinutes;
  final int? cookTimeMinutes;
  final int? servings;
  final String? imageUrl;
  final List<IngredientGroup> ingredientGroups;
  final List<RecipeStep> steps;
  final Nutrition? nutrition;
  final String? ownerId;
  final String? ownerName;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? sourceName;
  final String? sourceUrl;

  String get favoriteKey => '${source.name}:$id';

  factory Recipe.fromJson(
    Map<String, dynamic> json, {
    RecipeSource defaultSource = RecipeSource.api,
  }) {
    return Recipe.fromMap(json, defaultSource: defaultSource);
  }

  factory Recipe.fromMap(
    Map<String, dynamic> map, {
    RecipeSource defaultSource = RecipeSource.api,
  }) {
    final category = mapOrEmpty(map['category']);
    final cuisine = mapOrEmpty(map['cuisineType'] ?? map['cuisine']);
    final nutritionMap = mapOrEmpty(map['nutrition']);
    final rawGroups = listOrEmpty(
      map['ingredientGroups'] ?? map['ingredient_groups'],
    );
    final rawIngredients = listOrEmpty(map['ingredients']);

    final groups = rawGroups.isNotEmpty
        ? rawGroups
              .map((item) => IngredientGroup.fromMap(mapOrEmpty(item)))
              .toList(growable: false)
        : rawIngredients.isNotEmpty
        ? <IngredientGroup>[
            IngredientGroup(
              name: 'Bahan',
              orderIndex: 0,
              ingredients: rawIngredients
                  .map((item) => Ingredient.fromMap(mapOrEmpty(item)))
                  .toList(growable: false),
            ),
          ]
        : const <IngredientGroup>[];

    final rawSteps = listOrEmpty(map['steps'] ?? map['recipeSteps']);
    final sourceValue = map['source'];
    final source = sourceValue == null
        ? defaultSource
        : RecipeSourceCode.fromCode(sourceValue);
    final id = source == RecipeSource.api
        ? stringOrNull(map['slug'] ?? map['id']) ?? ''
        : stringOrNull(map['id'] ?? map['documentId'] ?? map['slug']) ?? '';

    return Recipe(
      source: source,
      id: id,
      name:
          stringOrNull(map['name']) ??
          stringOrNull(map['title']) ??
          'Tanpa nama',
      description: stringOrNull(map['description']),
      categorySlug: stringOrNull(
        map['categorySlug'] ?? map['category_slug'] ?? category['slug'],
      ),
      categoryName: stringOrNull(
        map['categoryName'] ?? map['category_name'] ?? category['name'],
      ),
      cuisineName: stringOrNull(
        map['cuisineName'] ?? map['cuisine_name'] ?? cuisine['name'],
      ),
      origin: stringOrNull(map['origin']),
      difficulty: RecipeDifficultyCode.fromCode(map['difficulty']),
      spicinessLevel: intOrNull(
        map['spicinessLevel'] ?? map['spiciness_level'],
      ),
      prepTimeMinutes: intOrNull(
        map['prepTimeMinutes'] ?? map['prep_time_minutes'] ?? map['prepTime'],
      ),
      cookTimeMinutes: intOrNull(
        map['cookTimeMinutes'] ?? map['cook_time_minutes'] ?? map['cookTime'],
      ),
      servings: intOrNull(map['servings'] ?? map['portion']),
      imageUrl: stringOrNull(map['imageUrl'] ?? map['image_url']),
      ingredientGroups: groups,
      steps: rawSteps
          .map((item) => RecipeStep.fromMap(mapOrEmpty(item)))
          .toList(growable: false),
      nutrition: nutritionMap.isEmpty ? null : Nutrition.fromMap(nutritionMap),
      ownerId: stringOrNull(map['ownerId'] ?? map['owner_id']),
      ownerName: stringOrNull(map['ownerName'] ?? map['owner_name']),
      createdAt: dateTimeOrNull(map['createdAt'] ?? map['created_at']),
      updatedAt: dateTimeOrNull(map['updatedAt'] ?? map['updated_at']),
      sourceName: stringOrNull(map['sourceName'] ?? map['source_name']),
      sourceUrl: stringOrNull(map['sourceUrl'] ?? map['source_url']),
    );
  }

  factory Recipe.fromFirestoreMap(String documentId, Map<String, dynamic> map) {
    return Recipe.fromMap(<String, dynamic>{
      ...map,
      'id': documentId,
      'source': RecipeSource.user.name,
    }, defaultSource: RecipeSource.user);
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'source': source.name,
      'id': id,
      'name': name,
      'description': description,
      'categorySlug': categorySlug,
      'categoryName': categoryName,
      'cuisineName': cuisineName,
      'origin': origin,
      'difficulty': difficulty?.name,
      'spicinessLevel': spicinessLevel,
      'prepTimeMinutes': prepTimeMinutes,
      'cookTimeMinutes': cookTimeMinutes,
      'servings': servings,
      'imageUrl': imageUrl,
      'ingredientGroups': ingredientGroups
          .map((group) => group.toMap())
          .toList(),
      'steps': steps.map((step) => step.toMap()).toList(),
      'nutrition': nutrition?.toMap(),
      'ownerId': ownerId,
      'ownerName': ownerName,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'sourceName': sourceName,
      'sourceUrl': sourceUrl,
    };
  }

  /// Firestore uses a flat `ingredients` array for community recipes.
  /// The in-memory model still exposes one or more IngredientGroup objects.
  Map<String, dynamic> toFirestoreMap() {
    final ingredients = ingredientGroups
        .expand((group) => group.ingredients)
        .map((ingredient) => ingredient.toMap())
        .toList();

    return <String, dynamic>{
      'ownerId': ownerId,
      'ownerName': ownerName,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'name': name,
      'description': description,
      'categorySlug': categorySlug,
      'categoryName': categoryName,
      'cuisineName': cuisineName,
      'origin': origin,
      'difficulty': difficulty?.name,
      'spicinessLevel': spicinessLevel,
      'prepTimeMinutes': prepTimeMinutes,
      'cookTimeMinutes': cookTimeMinutes,
      'servings': servings,
      'imageUrl': imageUrl,
      'ingredients': ingredients,
      'steps': steps.map((step) => step.toMap()).toList(),
      'nutrition': nutrition?.toMap(),
    };
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['createdAt'] = createdAt?.toIso8601String();
    map['updatedAt'] = updatedAt?.toIso8601String();
    return map;
  }

  Recipe copyWith({
    RecipeSource? source,
    String? id,
    String? name,
    String? description,
    String? categorySlug,
    String? categoryName,
    String? cuisineName,
    String? origin,
    RecipeDifficulty? difficulty,
    int? spicinessLevel,
    int? prepTimeMinutes,
    int? cookTimeMinutes,
    int? servings,
    String? imageUrl,
    List<IngredientGroup>? ingredientGroups,
    List<RecipeStep>? steps,
    Nutrition? nutrition,
    String? ownerId,
    String? ownerName,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? sourceName,
    String? sourceUrl,
  }) {
    return Recipe(
      source: source ?? this.source,
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      categorySlug: categorySlug ?? this.categorySlug,
      categoryName: categoryName ?? this.categoryName,
      cuisineName: cuisineName ?? this.cuisineName,
      origin: origin ?? this.origin,
      difficulty: difficulty ?? this.difficulty,
      spicinessLevel: spicinessLevel ?? this.spicinessLevel,
      prepTimeMinutes: prepTimeMinutes ?? this.prepTimeMinutes,
      cookTimeMinutes: cookTimeMinutes ?? this.cookTimeMinutes,
      servings: servings ?? this.servings,
      imageUrl: imageUrl ?? this.imageUrl,
      ingredientGroups: ingredientGroups ?? this.ingredientGroups,
      steps: steps ?? this.steps,
      nutrition: nutrition ?? this.nutrition,
      ownerId: ownerId ?? this.ownerId,
      ownerName: ownerName ?? this.ownerName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sourceName: sourceName ?? this.sourceName,
      sourceUrl: sourceUrl ?? this.sourceUrl,
    );
  }
}
