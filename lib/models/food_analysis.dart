/// Food Analysis model for Gemini Vision Scanner results
class FoodAnalysis {
  final String productName;
  final int servingSizeG;
  final MacrosPerServing macrosPer100g;
  final IngredientsAnalysis ingredientsAnalysis;

  FoodAnalysis({
    required this.productName,
    required this.servingSizeG,
    required this.macrosPer100g,
    required this.ingredientsAnalysis,
  });

  factory FoodAnalysis.fromJson(Map<String, dynamic> json) {
    return FoodAnalysis(
      productName: json['product_name'] as String? ?? 'Unknown Product',
      servingSizeG: json['serving_size_g'] as int? ?? 100,
      macrosPer100g: MacrosPerServing.fromJson(
        json['macros_per_100g'] as Map<String, dynamic>? ?? {},
      ),
      ingredientsAnalysis: IngredientsAnalysis.fromJson(
        json['ingredients_analysis'] as Map<String, dynamic>? ?? {},
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'product_name': productName,
      'serving_size_g': servingSizeG,
      'macros_per_100g': macrosPer100g.toJson(),
      'ingredients_analysis': ingredientsAnalysis.toJson(),
    };
  }
}

/// Macros per 100g serving
class MacrosPerServing {
  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  MacrosPerServing({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory MacrosPerServing.fromJson(Map<String, dynamic> json) {
    return MacrosPerServing(
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      protein: (json['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (json['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (json['fat'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
    };
  }
}

/// Ingredients analysis from AI
class IngredientsAnalysis {
  final List<String> additivesFound;
  final bool isHalalCompliant;
  final bool bannedInEu;
  final bool bannedInUk;
  final bool bannedInUs;
  final String safetyWarning;

  IngredientsAnalysis({
    required this.additivesFound,
    required this.isHalalCompliant,
    required this.bannedInEu,
    required this.bannedInUk,
    required this.bannedInUs,
    required this.safetyWarning,
  });

  factory IngredientsAnalysis.fromJson(Map<String, dynamic> json) {
    return IngredientsAnalysis(
      additivesFound: (json['additives_found'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      isHalalCompliant: json['is_halal_compliant'] as bool? ?? true,
      bannedInEu: json['banned_in_eu'] as bool? ?? false,
      bannedInUk: json['banned_in_uk'] as bool? ?? false,
      bannedInUs: json['banned_in_us'] as bool? ?? false,
      safetyWarning: json['safety_warning'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'additives_found': additivesFound,
      'is_halal_compliant': isHalalCompliant,
      'banned_in_eu': bannedInEu,
      'banned_in_uk': bannedInUk,
      'banned_in_us': bannedInUs,
      'safety_warning': safetyWarning,
    };
  }

  /// Check if product has any safety concerns
  bool get hasConcerns =>
      !isHalalCompliant || bannedInEu || bannedInUk || bannedInUs;
}
