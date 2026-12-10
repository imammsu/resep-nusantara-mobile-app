import 'ingredient.dart';
import 'model_parsers.dart';

class IngredientGroup {
  const IngredientGroup({
    required this.name,
    required this.orderIndex,
    required this.ingredients,
  });

  final String name;
  final int orderIndex;
  final List<Ingredient> ingredients;

  factory IngredientGroup.fromJson(Map<String, dynamic> json) =>
      IngredientGroup.fromMap(json);

  factory IngredientGroup.fromMap(Map<String, dynamic> map) {
    return IngredientGroup(
      name: stringOrNull(map['name']) ?? 'Bahan',
      orderIndex: intOrNull(map['orderIndex'] ?? map['order_index']) ?? 0,
      ingredients: listOrEmpty(map['ingredients'])
          .map((item) => Ingredient.fromMap(mapOrEmpty(item)))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'orderIndex': orderIndex,
      'ingredients': ingredients.map((item) => item.toMap()).toList(),
    };
  }

  Map<String, dynamic> toJson() => toMap();
}
