import 'package:hive_flutter/hive_flutter.dart';

/// Hive local storage service
/// 
/// Manages offline data persistence using Hive boxes:
/// - daily_logs: Food entries logged by the user
/// - user_settings: User preferences and configurations
/// - sync_queue: Items pending sync to Firebase
class HiveService {
  HiveService._();

  // Box names
  static const String dailyLogsBox = 'daily_logs';
  static const String userSettingsBox = 'user_settings';
  static const String syncQueueBox = 'sync_queue';
  static const String customRecipesBox = 'custom_recipes';

  // Box instances
  static late Box<Map> _dailyLogs;
  static late Box<Map> _userSettings;
  static late Box<Map> _syncQueue;
  static late Box<Map> _customRecipes;

  /// Initialize Hive and open all boxes
  static Future<void> init() async {
    // Open boxes
    _dailyLogs = await Hive.openBox<Map>(dailyLogsBox);
    _userSettings = await Hive.openBox<Map>(userSettingsBox);
    _syncQueue = await Hive.openBox<Map>(syncQueueBox);
    _customRecipes = await Hive.openBox<Map>(customRecipesBox);
  }

  // ==================== Daily Logs ====================

  /// Get all daily logs
  static List<Map> getAllLogs() {
    return _dailyLogs.values.toList();
  }

  /// Get logs for a specific date
  static List<Map> getLogsForDate(DateTime date) {
    final dateKey = _dateToKey(date);
    return _dailyLogs.values
        .where((log) => log['date_key'] == dateKey)
        .toList();
  }

  /// Add a food log entry
  static Future<String> addLog(Map<String, dynamic> logData) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final entry = {
      'id': id,
      'date_key': _dateToKey(DateTime.now()),
      'timestamp': DateTime.now().toIso8601String(),
      'synced': false,
      ...logData,
    };
    
    await _dailyLogs.put(id, entry);
    
    // Add to sync queue
    await addToSyncQueue(id, 'daily_logs', 'add', entry);
    
    return id;
  }

  /// Update a food log entry
  static Future<void> updateLog(String id, Map<String, dynamic> updates) async {
    final existing = _dailyLogs.get(id);
    if (existing != null) {
      final updated = Map<String, dynamic>.from({...existing, ...updates, 'synced': false});
      await _dailyLogs.put(id, updated);
      await addToSyncQueue(id, 'daily_logs', 'update', updated);
    }
  }

  /// Delete a food log entry
  static Future<void> deleteLog(String id) async {
    await _dailyLogs.delete(id);
    await addToSyncQueue(id, 'daily_logs', 'delete', {'id': id});
  }

  // ==================== User Settings ====================

  /// Get user settings
  static Map<String, dynamic> getSettings() {
    final settings = _userSettings.get('settings');
    return settings != null ? Map<String, dynamic>.from(settings) : _defaultSettings();
  }

  /// Update user settings
  static Future<void> updateSettings(Map<String, dynamic> settings) async {
    final current = getSettings();
    final updated = {...current, ...settings};
    await _userSettings.put('settings', updated);
  }

  /// Get a specific setting
  static T? getSetting<T>(String key) {
    final settings = getSettings();
    return settings[key] as T?;
  }

  /// Set a specific setting
  static Future<void> setSetting(String key, dynamic value) async {
    final settings = getSettings();
    settings[key] = value;
    await _userSettings.put('settings', settings);
  }

  /// Default settings
  static Map<String, dynamic> _defaultSettings() {
    return {
      'halal_mode': false,
      'vegan_mode': false,
      'region': 'USA',
      'daily_calorie_goal': 2000,
      'daily_protein_goal': 150,
      'daily_water_goal': 8,
      'user_name': '',
      'last_sync': null,
    };
  }

  // ==================== Sync Queue ====================

  /// Add item to sync queue
  static Future<void> addToSyncQueue(
    String id,
    String collection,
    String operation,
    Map<String, dynamic> data,
  ) async {
    final queueId = '${collection}_${id}_${DateTime.now().millisecondsSinceEpoch}';
    await _syncQueue.put(queueId, {
      'queue_id': queueId,
      'id': id,
      'collection': collection,
      'operation': operation,
      'data': data,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Get all items in sync queue
  static List<Map> getSyncQueue() {
    return _syncQueue.values.toList();
  }

  /// Remove item from sync queue
  static Future<void> removeFromSyncQueue(String queueId) async {
    await _syncQueue.delete(queueId);
  }

  /// Clear sync queue
  static Future<void> clearSyncQueue() async {
    await _syncQueue.clear();
  }

  /// Mark log as synced
  static Future<void> markAsSynced(String id) async {
    final existing = _dailyLogs.get(id);
    if (existing != null) {
      await _dailyLogs.put(id, {...existing, 'synced': true});
    }
  }

  // ==================== Custom Recipes ====================

  /// Get all custom recipes
  static List<Map> getAllRecipes() {
    return _customRecipes.values.toList();
  }

  /// Get a recipe by name (case-insensitive)
  static Map<String, dynamic>? getRecipeByName(String name) {
    final lowerName = name.toLowerCase().trim();
    for (final recipe in _customRecipes.values) {
      final recipeName = (recipe['name'] as String?)?.toLowerCase().trim() ?? '';
      if (recipeName == lowerName) {
        return Map<String, dynamic>.from(recipe);
      }
    }
    return null;
  }

  /// Search recipes by partial name match (case-insensitive, fuzzy)
  static List<Map<String, dynamic>> searchRecipes(String query) {
    if (query.isEmpty) return [];
    
    final lowerQuery = query.toLowerCase().trim();
    final results = <Map<String, dynamic>>[];
    
    for (final recipe in _customRecipes.values) {
      final recipeName = (recipe['name'] as String?)?.toLowerCase().trim() ?? '';
      // Check if recipe name contains query or query contains recipe name
      if (recipeName.contains(lowerQuery) || lowerQuery.contains(recipeName)) {
        results.add(Map<String, dynamic>.from(recipe));
      }
    }
    
    return results;
  }

  /// Add or update a custom recipe
  static Future<void> saveRecipe(Map<String, dynamic> recipeData) async {
    final name = recipeData['name'] as String? ?? '';
    final id = name.toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9]'), '_');
    
    final recipe = {
      'id': id,
      'name': name,
      'calories': recipeData['calories'] ?? 0,
      'protein': recipeData['protein'] ?? 0.0,
      'carbs': recipeData['carbs'] ?? 0.0,
      'fat': recipeData['fat'] ?? 0.0,
      'created_at': recipeData['created_at'] ?? DateTime.now().toIso8601String(),
      'source': recipeData['source'] ?? 'manual', // 'manual' or 'scanned'
    };
    
    await _customRecipes.put(id, recipe);
  }

  /// Delete a custom recipe
  static Future<void> deleteRecipe(String id) async {
    await _customRecipes.delete(id);
  }

  /// Check if a recipe exists by name
  static bool recipeExists(String name) {
    return getRecipeByName(name) != null;
  }

  // ==================== Helpers ====================

  /// Convert date to key format (YYYY-MM-DD)
  static String _dateToKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Get today's date key
  static String get todayKey => _dateToKey(DateTime.now());

  /// Clear all data (for logout)
  static Future<void> clearAll() async {
    await _dailyLogs.clear();
    await _userSettings.clear();
    await _syncQueue.clear();
    await _customRecipes.clear();
  }
}
