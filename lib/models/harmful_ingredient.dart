/// Risk level for harmful ingredients
enum RiskLevel {
  red,    // Banned/Known carcinogen
  orange, // Health concerns/Restricted
  yellow, // Controversial/Limited studies
  green;  // Safe
  
  static RiskLevel fromString(String value) {
    switch (value.toUpperCase()) {
      case 'RED':
        return RiskLevel.red;
      case 'ORANGE':
        return RiskLevel.orange;
      case 'YELLOW':
        return RiskLevel.yellow;
      case 'GREEN':
        return RiskLevel.green;
      default:
        return RiskLevel.yellow;
    }
  }
  
  String get displayName {
    switch (this) {
      case RiskLevel.red:
        return 'High Risk';
      case RiskLevel.orange:
        return 'Medium Risk';
      case RiskLevel.yellow:
        return 'Low Risk';
      case RiskLevel.green:
        return 'Safe';
    }
  }
  
  String get emoji {
    switch (this) {
      case RiskLevel.red:
        return '🔴';
      case RiskLevel.orange:
        return '🟠';
      case RiskLevel.yellow:
        return '🟡';
      case RiskLevel.green:
        return '🟢';
    }
  }
}

/// Model for a harmful/questionable ingredient
class HarmfulIngredient {
  final String id;
  final String displayName;
  final List<String> aliases;
  final RiskLevel riskLevel;
  final List<String> bannedIn;
  final String healthConcerns;

  const HarmfulIngredient({
    required this.id,
    required this.displayName,
    required this.aliases,
    required this.riskLevel,
    required this.bannedIn,
    required this.healthConcerns,
  });

  factory HarmfulIngredient.fromJson(Map<String, dynamic> json) {
    return HarmfulIngredient(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      aliases: List<String>.from(json['aliases'] ?? []),
      riskLevel: RiskLevel.fromString(json['risk_level'] as String),
      bannedIn: List<String>.from(json['banned_in'] ?? []),
      healthConcerns: json['health_concerns'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'aliases': aliases,
    'risk_level': riskLevel.name.toUpperCase(),
    'banned_in': bannedIn,
    'health_concerns': healthConcerns,
  };

  /// Check if a given text matches this ingredient
  bool matchesText(String text) {
    final lowerText = text.toLowerCase();
    
    // Check ID (e.g., E102)
    if (lowerText.contains(id.toLowerCase())) {
      return true;
    }
    
    // Check display name
    if (lowerText.contains(displayName.toLowerCase())) {
      return true;
    }
    
    // Check aliases
    for (final alias in aliases) {
      if (lowerText.contains(alias.toLowerCase())) {
        return true;
      }
      // Also check if the alias E-number appears
      // e.g., "E102" from "E102 - Tartrazine"
      final eNumberMatch = RegExp(r'E\d+[a-zA-Z]?', caseSensitive: false).firstMatch(alias);
      if (eNumberMatch != null && lowerText.contains(eNumberMatch.group(0)!.toLowerCase())) {
        return true;
      }
    }
    
    return false;
  }
}

/// Result of an ingredient safety scan
class IngredientScanResult {
  final List<FlaggedIngredient> flaggedIngredients;
  final String rawText;
  final DateTime scannedAt;
  final int totalIngredientsFound;

  const IngredientScanResult({
    required this.flaggedIngredients,
    required this.rawText,
    required this.scannedAt,
    required this.totalIngredientsFound,
  });

  bool get hasDangerousIngredients =>
      flaggedIngredients.any((f) => f.ingredient.riskLevel == RiskLevel.red);
  
  bool get hasConcerningIngredients =>
      flaggedIngredients.any((f) => f.ingredient.riskLevel == RiskLevel.orange);
  
  bool get isSafe => flaggedIngredients.isEmpty;

  int get redCount => flaggedIngredients
      .where((f) => f.ingredient.riskLevel == RiskLevel.red)
      .length;
  
  int get orangeCount => flaggedIngredients
      .where((f) => f.ingredient.riskLevel == RiskLevel.orange)
      .length;
  
  int get yellowCount => flaggedIngredients
      .where((f) => f.ingredient.riskLevel == RiskLevel.yellow)
      .length;
}

/// A flagged ingredient found in the scan
class FlaggedIngredient {
  final HarmfulIngredient ingredient;
  final String matchedText;

  const FlaggedIngredient({
    required this.ingredient,
    required this.matchedText,
  });
}
