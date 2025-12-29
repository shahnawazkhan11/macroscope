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

  // Box instances
  static late Box<Map> _dailyLogs;
  static late Box<Map> _userSettings;
  static late Box<Map> _syncQueue;

  /// Initialize Hive and open all boxes
  static Future<void> init() async {
    // Open boxes
    _dailyLogs = await Hive.openBox<Map>(dailyLogsBox);
    _userSettings = await Hive.openBox<Map>(userSettingsBox);
    _syncQueue = await Hive.openBox<Map>(syncQueueBox);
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
  }
}
