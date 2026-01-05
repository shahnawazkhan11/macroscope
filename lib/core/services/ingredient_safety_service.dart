import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../models/harmful_ingredient.dart';

/// Service for ingredient safety analysis
class IngredientSafetyService {
  static List<HarmfulIngredient>? _ingredients;
  static final TextRecognizer _textRecognizer = TextRecognizer();

  /// Load harmful ingredients from JSON asset
  static Future<void> loadIngredients() async {
    if (_ingredients != null) return;

    try {
      final String jsonString =
          await rootBundle.loadString('assets/harmful_ingredients.json');
      final List<dynamic> jsonList = json.decode(jsonString);
      _ingredients = jsonList
          .map((json) => HarmfulIngredient.fromJson(json as Map<String, dynamic>))
          .toList();
      debugPrint('Loaded ${_ingredients!.length} harmful ingredients');
    } catch (e) {
      debugPrint('Error loading harmful ingredients: $e');
      _ingredients = [];
    }
  }

  /// Get all loaded ingredients
  static List<HarmfulIngredient> get ingredients => _ingredients ?? [];

  /// Extract text from an image using ML Kit OCR
  static Future<String> extractTextFromImage(File imageFile) async {
    try {
      final inputImage = InputImage.fromFile(imageFile);
      final RecognizedText recognizedText =
          await _textRecognizer.processImage(inputImage);
      
      // Combine all text blocks
      final StringBuffer fullText = StringBuffer();
      for (TextBlock block in recognizedText.blocks) {
        for (TextLine line in block.lines) {
          fullText.writeln(line.text);
        }
      }
      
      return fullText.toString();
    } catch (e) {
      debugPrint('Error extracting text from image: $e');
      return '';
    }
  }

  /// Analyze text for harmful ingredients
  static Future<IngredientScanResult> analyzeText(String text) async {
    await loadIngredients();

    final List<FlaggedIngredient> flagged = [];
    final Set<String> foundIds = {}; // Prevent duplicates

    // Normalize text for better matching
    final normalizedText = text
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[^\w\s\-(),]'), '');

    // Check each ingredient
    for (final ingredient in _ingredients ?? []) {
      if (!foundIds.contains(ingredient.id) && ingredient.matchesText(normalizedText)) {
        foundIds.add(ingredient.id);
        
        // Find the matched text snippet
        String matchedText = ingredient.displayName;
        final idMatch = RegExp(ingredient.id, caseSensitive: false).firstMatch(text);
        if (idMatch != null) {
          matchedText = idMatch.group(0) ?? ingredient.displayName;
        }
        
        flagged.add(FlaggedIngredient(
          ingredient: ingredient,
          matchedText: matchedText,
        ));
      }
    }

    // Sort by risk level (red first, then orange, then yellow)
    flagged.sort((a, b) {
      final aOrder = _riskOrder(a.ingredient.riskLevel);
      final bOrder = _riskOrder(b.ingredient.riskLevel);
      return aOrder.compareTo(bOrder);
    });

    // Estimate total ingredients (count commas + 1 as rough estimate)
    final totalEstimate = text.split(RegExp(r'[,;]')).length;

    return IngredientScanResult(
      flaggedIngredients: flagged,
      rawText: text,
      scannedAt: DateTime.now(),
      totalIngredientsFound: totalEstimate,
    );
  }

  /// Analyze image for harmful ingredients (OCR + analysis)
  static Future<IngredientScanResult> analyzeImage(File imageFile) async {
    final text = await extractTextFromImage(imageFile);
    return analyzeText(text);
  }

  static int _riskOrder(RiskLevel level) {
    switch (level) {
      case RiskLevel.red:
        return 0;
      case RiskLevel.orange:
        return 1;
      case RiskLevel.yellow:
        return 2;
      case RiskLevel.green:
        return 3;
    }
  }

  /// Clean up resources
  static void dispose() {
    _textRecognizer.close();
  }
}
