class PortionGuide {
  const PortionGuide({
    required this.id,
    required this.title,
    required this.mealType,
    required this.description,
    required this.vegetables,
    required this.protein,
    required this.carbohydrates,
    required this.referenceKcal,
    required this.vegetablesGrams,
    required this.proteinGrams,
    required this.carbohydratesGrams,
    required this.imageUrl,
    this.personalizedPortions,
  });

  factory PortionGuide.fromJson(Map<String, dynamic> json) {
    int readInt(String key) => (json[key] as num?)?.toInt() ?? 0;

    final personalized = json['personalized_portions'];
    return PortionGuide(
      id: readInt('id'),
      title: json['title'] as String? ?? '',
      mealType: json['meal_type'] as String? ?? '',
      description: json['description'] as String? ?? '',
      vegetables: json['vegetables'] as String? ?? '',
      protein: json['protein'] as String? ?? '',
      carbohydrates: json['carbohydrates'] as String? ?? '',
      referenceKcal: readInt('reference_kcal'),
      vegetablesGrams: readInt('vegetables_grams'),
      proteinGrams: readInt('protein_grams'),
      carbohydratesGrams: readInt('carbohydrates_grams'),
      imageUrl: json['image_url'] as String? ?? '',
      personalizedPortions: personalized is Map<String, dynamic>
          ? personalized.map(
              (key, value) => MapEntry(
                key,
                value is num ? value.toInt() : int.tryParse('$value') ?? 0,
              ),
            )
          : null,
    );
  }

  final int id;
  final String title;
  final String mealType;
  final String description;
  final String vegetables;
  final String protein;
  final String carbohydrates;
  final int referenceKcal;
  final int vegetablesGrams;
  final int proteinGrams;
  final int carbohydratesGrams;
  final String imageUrl;
  final Map<String, int>? personalizedPortions;
}

class PortionGuideResponse {
  const PortionGuideResponse({
    required this.guides,
    required this.nutritionNeeds,
    required this.mealTargets,
  });

  factory PortionGuideResponse.fromJson(Map<String, dynamic> json) {
    final rawGuides = json['guides'] as List<dynamic>? ?? const [];
    final rawNeeds =
        json['nutrition_needs'] as Map<String, dynamic>? ?? const {};
    final rawTargets =
        json['meal_targets'] as Map<String, dynamic>? ?? const {};

    return PortionGuideResponse(
      guides: rawGuides
          .whereType<Map<String, dynamic>>()
          .map(PortionGuide.fromJson)
          .toList(growable: false),
      nutritionNeeds: rawNeeds,
      mealTargets: rawTargets.map(
        (key, value) => MapEntry(
          key,
          value is num ? value.toInt() : int.tryParse('$value') ?? 0,
        ),
      ),
    );
  }

  final List<PortionGuide> guides;
  final Map<String, dynamic> nutritionNeeds;
  final Map<String, int> mealTargets;

  bool get hasCompleteProfile => nutritionNeeds['complete'] == true;
  int? get dailyCalorieGoal => (nutritionNeeds['goal_kcal'] as num?)?.toInt();
}
