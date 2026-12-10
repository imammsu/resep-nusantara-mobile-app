import 'model_parsers.dart';

class RecipeStep {
  const RecipeStep({
    required this.stepNumber,
    required this.title,
    required this.instruction,
  });

  final int stepNumber;
  final String title;
  final String instruction;

  factory RecipeStep.fromJson(Map<String, dynamic> json) =>
      RecipeStep.fromMap(json);

  factory RecipeStep.fromMap(Map<String, dynamic> map) {
    return RecipeStep(
      stepNumber: intOrNull(map['stepNumber'] ?? map['step_number']) ?? 0,
      title: stringOrNull(map['title']) ?? '',
      instruction:
          stringOrNull(
            map['instruction'] ?? map['description'] ?? map['rawText'],
          ) ??
          '',
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'stepNumber': stepNumber,
      'title': title,
      'instruction': instruction,
    };
  }

  Map<String, dynamic> toJson() => toMap();
}
