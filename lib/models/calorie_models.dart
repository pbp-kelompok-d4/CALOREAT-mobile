double? _numberOrNull(dynamic value) {
  if (value is num) return value.toDouble();
  if (value == null || value == '') return null;
  return double.tryParse(value.toString());
}

String _stringOrEmpty(dynamic value) => value?.toString() ?? '';

class CalorieProfile {
  const CalorieProfile({
    this.sex = '',
    this.birthDate = '',
    this.heightCm,
    this.weightKg,
    this.activityLevel = '',
    this.goal = '',
    this.complete = false,
    this.age,
    this.bmr,
    this.maintenance,
    this.goalKcal,
  });

  final String sex;
  final String birthDate;
  final double? heightCm;
  final double? weightKg;
  final String activityLevel;
  final String goal;
  final bool complete;
  final int? age;
  final int? bmr;
  final int? maintenance;
  final int? goalKcal;

  factory CalorieProfile.fromJson(Map<String, dynamic> json) => CalorieProfile(
    sex: _stringOrEmpty(json['sex']),
    birthDate: _stringOrEmpty(json['birth_date']),
    heightCm: _numberOrNull(json['height_cm']),
    weightKg: _numberOrNull(json['weight_kg']),
    activityLevel: _stringOrEmpty(json['activity_level']),
    goal: _stringOrEmpty(json['goal']),
    complete: json['complete'] == true,
    age: _numberOrNull(json['age'])?.round(),
    bmr: _numberOrNull(json['bmr'])?.round(),
    maintenance: _numberOrNull(json['maintenance'])?.round(),
    goalKcal: _numberOrNull(json['goal_kcal'])?.round(),
  );
}

class CalorieFood {
  const CalorieFood({
    required this.name,
    this.code = '',
    this.brand = '',
    this.image = '',
    this.kcal100g,
    this.protein100g,
    this.carbs100g,
    this.fat100g,
    this.servingG,
    this.nutriscore = '',
  });

  final String name;
  final String code;
  final String brand;
  final String image;
  final double? kcal100g;
  final double? protein100g;
  final double? carbs100g;
  final double? fat100g;
  final double? servingG;
  final String nutriscore;

  factory CalorieFood.fromJson(Map<String, dynamic> json) => CalorieFood(
    name: _stringOrEmpty(json['name']),
    code: _stringOrEmpty(json['code']),
    brand: _stringOrEmpty(json['brand']),
    image: _stringOrEmpty(json['image']),
    kcal100g: _numberOrNull(json['kcal_100g']),
    protein100g: _numberOrNull(json['protein_100g']),
    carbs100g: _numberOrNull(json['carbs_100g']),
    fat100g: _numberOrNull(json['fat_100g']),
    servingG: _numberOrNull(json['serving_g']),
    nutriscore: _stringOrEmpty(json['nutriscore']),
  );
}

class CalorieEntry {
  const CalorieEntry({
    required this.id,
    required this.date,
    required this.meal,
    required this.name,
    required this.grams,
    required this.kcal100g,
    required this.kcal,
    this.brand = '',
    this.offCode = '',
    this.protein100g,
    this.carbs100g,
    this.fat100g,
    this.nutriscore = '',
  });

  final int id;
  final String date;
  final String meal;
  final String name;
  final String brand;
  final String offCode;
  final double grams;
  final double kcal100g;
  final double kcal;
  final double? protein100g;
  final double? carbs100g;
  final double? fat100g;
  final String nutriscore;

  factory CalorieEntry.fromJson(Map<String, dynamic> json) => CalorieEntry(
    id: _numberOrNull(json['id'])?.round() ?? 0,
    date: _stringOrEmpty(json['date']),
    meal: _stringOrEmpty(json['meal']),
    name: _stringOrEmpty(json['name']),
    brand: _stringOrEmpty(json['brand']),
    offCode: _stringOrEmpty(json['off_code']),
    grams: _numberOrNull(json['grams']) ?? 0,
    kcal100g: _numberOrNull(json['kcal_100g']) ?? 0,
    kcal: _numberOrNull(json['kcal']) ?? 0,
    protein100g: _numberOrNull(json['protein_100g']),
    carbs100g: _numberOrNull(json['carbs_100g']),
    fat100g: _numberOrNull(json['fat_100g']),
    nutriscore: _stringOrEmpty(json['nutriscore']),
  );
}

class CalorieSummary {
  const CalorieSummary({
    required this.date,
    required this.consumedKcal,
    this.goalKcal,
    this.remainingKcal,
    this.overGoal = false,
    this.proteinGrams = 0,
    this.carbsGrams = 0,
    this.fatGrams = 0,
    this.proteinTargetGrams,
    this.carbsTargetGrams,
    this.fatTargetGrams,
  });

  final String date;
  final double consumedKcal;
  final double? goalKcal;
  final double? remainingKcal;
  final bool overGoal;
  final double proteinGrams;
  final double carbsGrams;
  final double fatGrams;
  final double? proteinTargetGrams;
  final double? carbsTargetGrams;
  final double? fatTargetGrams;

  factory CalorieSummary.fromJson(Map<String, dynamic> json) {
    final macros = json['macros'] as Map<String, dynamic>? ?? const {};
    double consumed(String key) {
      final item = macros[key] as Map<String, dynamic>? ?? const {};
      return _numberOrNull(item['consumed_g']) ?? 0;
    }

    double? target(String key) {
      final item = macros[key] as Map<String, dynamic>? ?? const {};
      return _numberOrNull(item['target_g']);
    }

    return CalorieSummary(
      date: _stringOrEmpty(json['date']),
      consumedKcal: _numberOrNull(json['consumed_kcal']) ?? 0,
      goalKcal: _numberOrNull(json['goal_kcal']),
      remainingKcal: _numberOrNull(json['remaining_kcal']),
      overGoal: json['over_goal'] == true,
      proteinGrams: consumed('protein'),
      carbsGrams: consumed('carbs'),
      fatGrams: consumed('fat'),
      proteinTargetGrams: target('protein'),
      carbsTargetGrams: target('carbs'),
      fatTargetGrams: target('fat'),
    );
  }
}

class CalorieDayTotal {
  const CalorieDayTotal({
    required this.date,
    required this.kcal,
    this.goalKcal,
  });

  final String date;
  final double kcal;
  final double? goalKcal;

  factory CalorieDayTotal.fromJson(Map<String, dynamic> json) =>
      CalorieDayTotal(
        date: _stringOrEmpty(json['date']),
        kcal: _numberOrNull(json['kcal']) ?? 0,
        goalKcal: _numberOrNull(json['goal_kcal']),
      );
}
