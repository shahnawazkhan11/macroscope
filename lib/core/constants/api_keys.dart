/// API Keys and configuration constants
/// 
/// IMPORTANT: In production, these should be stored securely
/// using environment variables or a secure vault service.
class ApiKeys {
  ApiKeys._();

  // Gemini API Key - Replace with your actual key
  // Get your key from: https://makersuite.google.com/app/apikey
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';
  
  // OpenFoodFacts API (No key required, but good to have base URL)
  static const String openFoodFactsBaseUrl = 'https://world.openfoodfacts.org/api/v2';
  
  // Gemini Model Configuration
  static const String geminiModel = 'gemini-1.5-flash';
}
