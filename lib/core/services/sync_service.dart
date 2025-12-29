import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import 'hive_service.dart';

/// Service for syncing local Hive data with Firebase Firestore
/// 
/// Sync Strategy:
/// 1. On app start, check connectivity
/// 2. If online, push sync_queue items to Firestore
/// 3. Pull latest data from Firestore where timestamp > last_local_sync
/// 4. Conflict Resolution: "Cloud Wins" - server data overwrites local
class SyncService {
  SyncService._();

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Check if device is online
  static Future<bool> isOnline() async {
    final result = await Connectivity().checkConnectivity();
    return !result.contains(ConnectivityResult.none);
  }

  /// Get current user ID
  static String? get _userId => _auth.currentUser?.uid;

  /// Perform full sync operation
  static Future<SyncResult> performSync() async {
    if (_userId == null) {
      return SyncResult(
        success: false,
        message: 'User not logged in',
      );
    }

    if (!await isOnline()) {
      return SyncResult(
        success: false,
        message: 'No internet connection',
      );
    }

    try {
      // Push local changes to cloud
      final pushResult = await _pushToCloud();
      
      // Pull cloud changes to local
      final pullResult = await _pullFromCloud();
      
      // Update last sync timestamp
      await HiveService.setSetting('last_sync', DateTime.now().toIso8601String());

      return SyncResult(
        success: true,
        message: 'Sync completed',
        itemsPushed: pushResult,
        itemsPulled: pullResult,
      );
    } catch (e) {
      return SyncResult(
        success: false,
        message: 'Sync failed: $e',
      );
    }
  }

  /// Push local changes to Firestore
  static Future<int> _pushToCloud() async {
    final syncQueue = HiveService.getSyncQueue();
    int pushed = 0;

    for (final item in syncQueue) {
      try {
        final collection = item['collection'] as String;
        final operation = item['operation'] as String;
        final id = item['id'] as String;
        final data = Map<String, dynamic>.from(item['data'] as Map);
        
        final docRef = _firestore
            .collection('users')
            .doc(_userId)
            .collection(collection)
            .doc(id);

        switch (operation) {
          case 'add':
          case 'update':
            await docRef.set({
              ...data,
              'updated_at': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
            await HiveService.markAsSynced(id);
            break;
          case 'delete':
            await docRef.delete();
            break;
        }

        // Remove from sync queue after successful push
        await HiveService.removeFromSyncQueue(item['queue_id'] as String);
        pushed++;
      } catch (e) {
        print('Error pushing item to cloud: $e');
      }
    }

    return pushed;
  }

  /// Pull cloud changes to local storage
  static Future<int> _pullFromCloud() async {
    int pulled = 0;
    
    try {
      // Get last sync timestamp
      final lastSyncStr = HiveService.getSetting<String>('last_sync');
      final lastSync = lastSyncStr != null 
          ? DateTime.parse(lastSyncStr)
          : DateTime.fromMillisecondsSinceEpoch(0);

      // Query Firestore for items updated after last sync
      final snapshot = await _firestore
          .collection('users')
          .doc(_userId)
          .collection('daily_logs')
          .where('updated_at', isGreaterThan: Timestamp.fromDate(lastSync))
          .get();

      for (final doc in snapshot.docs) {
        final data = doc.data();
        // Cloud wins - overwrite local data
        await HiveService.updateLog(doc.id, {
          ...data,
          'synced': true,
        });
        pulled++;
      }
    } catch (e) {
      print('Error pulling from cloud: $e');
    }

    return pulled;
  }

  /// Listen for connectivity changes and auto-sync
  static void startAutoSync() {
    Connectivity().onConnectivityChanged.listen((result) async {
      if (!result.contains(ConnectivityResult.none)) {
        // Device came online, attempt sync
        await performSync();
      }
    });
  }

  /// Sync user settings to cloud
  static Future<void> syncSettings() async {
    if (_userId == null || !await isOnline()) return;

    try {
      final settings = HiveService.getSettings();
      await _firestore
          .collection('users')
          .doc(_userId)
          .set({
            'settings': settings,
            'updated_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e) {
      print('Error syncing settings: $e');
    }
  }

  /// Pull user settings from cloud
  static Future<void> pullSettings() async {
    if (_userId == null || !await isOnline()) return;

    try {
      final doc = await _firestore
          .collection('users')
          .doc(_userId)
          .get();
      
      if (doc.exists && doc.data()?['settings'] != null) {
        final cloudSettings = Map<String, dynamic>.from(doc.data()!['settings']);
        await HiveService.updateSettings(cloudSettings);
      }
    } catch (e) {
      print('Error pulling settings: $e');
    }
  }
}

/// Result of a sync operation
class SyncResult {
  final bool success;
  final String message;
  final int itemsPushed;
  final int itemsPulled;

  SyncResult({
    required this.success,
    required this.message,
    this.itemsPushed = 0,
    this.itemsPulled = 0,
  });

  @override
  String toString() {
    return 'SyncResult(success: $success, message: $message, pushed: $itemsPushed, pulled: $itemsPulled)';
  }
}
