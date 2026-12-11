import 'model_parsers.dart';

class Note {
  const Note({
    required this.key,
    required this.text,
    this.title,
    this.kind,
    this.recipeKey,
    this.recipeName,
    this.labels = const <String>[],
    this.updatedAt,
  });

  final String key;
  final String text;
  final String? title;
  final String? kind;
  final String? recipeKey;
  final String? recipeName;
  final List<String> labels;
  final DateTime? updatedAt;

  factory Note.fromJson(Map<String, dynamic> json) => Note.fromMap(json);

  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      key: stringOrNull(map['key']) ?? '',
      text: map['text']?.toString() ?? '',
      title: stringOrNull(map['title']),
      kind: stringOrNull(map['kind']),
      recipeKey: stringOrNull(map['recipeKey'] ?? map['recipe_key']),
      recipeName: stringOrNull(map['recipeName'] ?? map['recipe_name']),
      labels: listOrEmpty(map['labels'])
          .map((value) => value.toString())
          .toList(growable: false),
      updatedAt: dateTimeOrNull(map['updatedAt'] ?? map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'key': key,
      'text': text,
      'title': title,
      'kind': kind,
      'recipeKey': recipeKey,
      'recipeName': recipeName,
      'labels': labels,
      'updatedAt': updatedAt,
    };
  }

  Map<String, dynamic> toJson() {
    final map = toMap();
    map['updatedAt'] = updatedAt?.toIso8601String();
    return map;
  }
}
