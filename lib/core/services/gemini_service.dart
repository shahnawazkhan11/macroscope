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
  { "item": "egg", "quantity": 4, "estimated_unit": "whole", "standard_macros": { "cals": 70, "prot": 6, "carbs": 0.5, "fat": 5 } },
  { "item": "bread", "quantity": 1, "estimated_unit": "slice", "standard_macros": { "cals": 80, "prot": 3, "carbs": 15, "fat": 1 } }
]

Rules:
- Use standard nutritional values per unit
- Estimate reasonable portions if not specified
- Return ONLY valid JSON array, no markdown formatting, no explanation text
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
