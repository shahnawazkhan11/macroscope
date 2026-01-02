import 'package:flutter_dotenv/flutter_dotenv.dart';

/// API Keys and configuration constants
/// 
/// Keys are loaded from .env file for security.
/// Create a .env file in the project root with:
/// GEMINI_API_KEY=your_actual_key_here
class ApiKeys {
  ApiKeys._();

  // Gemini API Key - loaded from .env
  static String get geminiApiKey => dotenv.env['GEMINI_API_KEY'] ?? '';
  
  // OpenFoodFacts API (No key required, but good to have base URL)
  static const String openFoodFactsBaseUrl = 'https://world.openfoodfacts.org/api/v2';
  
  // Gemini Model Configuration
  static const String geminiModel = 'gemini-2.5-flash';
}