import 'dart:io';
import 'dart:convert';

import 'package:google_generative_ai/google_generative_ai.dart';

import '../constants/api_keys.dart';

/// Gemini AI Service for food analysis and NLP logging
class GeminiService {
  GeminiService._();

  static GenerativeModel? _model;

  /// Initialize the Gemini model
  static void init() {
    _model = GenerativeModel(
      model: ApiKeys.geminiModel,
      apiKey: ApiKeys.geminiApiKey,
    );
  }

  /// Get the model instance
  static GenerativeModel get model {
    if (_model == null) {
      init();
    }
    return _model!;
  }

  // ==================== Vision Scanner ====================

  /// System instruction for food label analysis
  static const String _visionSystemInstruction = '''
You are an expert food chemist and nutritionist. Analyze the image provided (Nutrition Facts + Ingredients). Return a JSON object ONLY (no markdown).

JSON Structure:
{
  "product_name": "String",
  "serving_size_g": "Integer (approximate if missing)",
  "macros_per_100g": { "calories": Int, "protein": Double, "carbs": Double, "fat": Double },
  "ingredients_analysis": {
      "additives_found": ["E-number or Name"],
      "is_halal_compliant": Boolean,
      "banned_in_eu": Boolean,
      "banned_in_uk": Boolean,
      "banned_in_us": Boolean,
      "safety_warning": "String (explain why it's unsafe or banned, max 15 words)"
  }
}

Rules:
- If an ingredient is ambiguous (like 'Gelatin'), assume it is NON-HALAL unless specified 'Plant-based' or 'Beef'.
- Flag 'Red 40', 'Potassium Bromate', and 'Titanium Dioxide' as banned in EU.
- Return ONLY valid JSON, no markdown formatting, no explanation text.
''';

  /// Analyze a food label image
  /// Returns a Map containing the analysis results
  static Future<Map<String, dynamic>?> analyzeFoodLabel(File imageFile) async {
    try {
      final imageBytes = await imageFile.readAsBytes();
      
      final content = [
        Content.multi([
          TextPart(_visionSystemInstruction),
          DataPart('image/jpeg', imageBytes),
        ]),
      ];

      final response = await model.generateContent(content);
      final text = response.text;
      
      if (text == null || text.isEmpty) {
        return null;
      }

      // Clean the response (remove markdown code blocks if present)
      String cleanedText = text.trim();
      if (cleanedText.startsWith('```json')) {
        cleanedText = cleanedText.substring(7);
      } else if (cleanedText.startsWith('```')) {
        cleanedText = cleanedText.substring(3);
      }
      if (cleanedText.endsWith('```')) {
        cleanedText = cleanedText.substring(0, cleanedText.length - 3);
      }
      cleanedText = cleanedText.trim();

      // Parse JSON
      final result = jsonDecode(cleanedText) as Map<String, dynamic>;
      return result;
    } catch (e) {
      print('Error analyzing food label: $e');
      return null;
    }
  }

  // ==================== NLP Logger ====================

  /// System instruction for natural language food logging
  static const String _nlpSystemInstruction = '''
Extract food entities from the text. Return a JSON list ONLY (no markdown).

JSON Structure:
[
  { "item": "egg", "quantity": 1, "estimated_unit": "whole", "standard_macros": { "cals": 70, "prot": 6, "carbs": 0.5, "fat": 5 } }
]

CRITICAL RULES (MUST FOLLOW):
1. "standard_macros" contains values PER SERVING or PER UNIT, NOT multiplied by quantity
2. NEVER return protein > 50g per serving (impossible for any food)
3. NEVER return calories > 900 per serving
4. For "100g chicken breast": quantity=1, unit="100g", macros={cals:165, prot:31, carbs:0, fat:3.6}
5. For "4 eggs": quantity=4, unit="whole", macros={cals:70, prot:6, carbs:0.5, fat:5} (per egg, NOT multiplied)

Reference values (per 100g or per unit):
- Chicken breast (100g): 165 cal, 31g protein, 0g carbs, 3.6g fat
- Egg (1 whole): 70 cal, 6g protein, 0.5g carbs, 5g fat
- Rice cooked (100g): 130 cal, 2.7g protein, 28g carbs, 0.3g fat
- Beef (100g): 250 cal, 26g protein, 0g carbs, 15g fat

Return ONLY valid JSON array, no markdown.
''';

  /// Parse natural language food input
  /// Returns a List of food items with their estimated macros
  static Future<List<Map<String, dynamic>>?> parseNaturalLanguage(String input) async {
    try {
      final content = [
        Content.text('$_nlpSystemInstruction\n\nUser input: "$input"'),
      ];

      final response = await model.generateContent(content);
      final text = response.text;
      
      if (text == null || text.isEmpty) {
        return null;
      }

      // Clean the response
      String cleanedText = text.trim();
      if (cleanedText.startsWith('```json')) {
        cleanedText = cleanedText.substring(7);
      } else if (cleanedText.startsWith('```')) {
        cleanedText = cleanedText.substring(3);
      }
      if (cleanedText.endsWith('```')) {
        cleanedText = cleanedText.substring(0, cleanedText.length - 3);
      }
      cleanedText = cleanedText.trim();

      // Parse JSON
      final result = jsonDecode(cleanedText) as List;
      return result.map((e) => e as Map<String, dynamic>).toList();
    } catch (e) {
      print('Error parsing natural language: $e');
      return null;
    }
  }
}
