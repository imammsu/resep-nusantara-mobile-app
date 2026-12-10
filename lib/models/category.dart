import 'model_parsers.dart';

class Category {
  const Category({required this.name, required this.slug, this.recipeCount});

  final String name;
  final String slug;
  final int? recipeCount;

  factory Category.fromJson(Map<String, dynamic> json) =>
      Category.fromMap(json);

  factory Category.fromMap(Map<String, dynamic> map) {
    final count = mapOrEmpty(map['_count']);
    return Category(
      name: stringOrNull(map['name']) ?? '',
      slug: stringOrNull(map['slug']) ?? '',
      recipeCount: intOrNull(
        map['recipeCount'] ?? map['recipe_count'] ?? count['recipes'],
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'slug': slug,
      'recipeCount': recipeCount,
    };
  }

  Map<String, dynamic> toJson() => toMap();
}
