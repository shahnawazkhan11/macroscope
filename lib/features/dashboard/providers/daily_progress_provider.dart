import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../../core/services/hive_service.dart';
import '../../../models/food_log_entry.dart';

/// Daily progress state
class DailyProgress {
  final int caloriesConsumed;
  final int caloriesGoal;
  final double proteinConsumed;
  final int proteinGoal;
  final double carbsConsumed;
  final double fatConsumed;
  final int waterConsumed;
  final int waterGoal;
  final List<FoodLogEntry> todayLogs;
  final bool proteinGoalReached;
  final bool caloriesGoalReached;

  DailyProgress({
    required this.caloriesConsumed,
    required this.caloriesGoal,
    required this.proteinConsumed,
    required this.proteinGoal,
    required this.carbsConsumed,
    required this.fatConsumed,
    required this.waterConsumed,
    required this.waterGoal,
    required this.todayLogs,
    required this.proteinGoalReached,
    required this.caloriesGoalReached,
  });

  /// Calories remaining
  int get caloriesRemaining =>
      (caloriesGoal - caloriesConsumed).clamp(0, caloriesGoal);

  /// Protein remaining
  double get proteinRemaining =>
      (proteinGoal - proteinConsumed).clamp(0.0, proteinGoal.toDouble());

  /// Progress percentages (0.0 to 1.0)
  double get caloriesProgress =>
      (caloriesConsumed / caloriesGoal).clamp(0.0, 1.0);
  double get proteinProgress => (proteinConsumed / proteinGoal).clamp(0.0, 1.0);
  double get waterProgress => (waterConsumed / waterGoal).clamp(0.0, 1.0);

  /// Check if user exceeded calorie goal
  bool get isOverCalorieGoal => caloriesConsumed > caloriesGoal;

  factory DailyProgress.empty() {
    return DailyProgress(
      caloriesConsumed: 0,
      caloriesGoal: 2000,
      proteinConsumed: 0,
      proteinGoal: 150,
      carbsConsumed: 0,
      fatConsumed: 0,
      waterConsumed: 0,
      waterGoal: 8,
      todayLogs: [],
      proteinGoalReached: false,
      caloriesGoalReached: false,
    );
  }
}

/// Daily progress notifier - reactive to Hive changes
class DailyProgressNotifier extends StateNotifier<DailyProgress> {
  DailyProgressNotifier() : super(DailyProgress.empty()) {
    _init();
  }

  /// Listen to Hive box changes
  void _init() {
    _calculateProgress();

    // Listen for changes in daily logs
    try {
      final box = Hive.box<Map>(HiveService.dailyLogsBox);
      box.listenable().addListener(_calculateProgress);
    } catch (e) {
      print('Error listening to Hive: $e');
    }
  }

  /// Recalculate progress from today's logs
  void _calculateProgress() {
    try {
      final settings = HiveService.getSettings();
      final todayLogsRaw = HiveService.getLogsForDate(DateTime.now());

      // Convert to FoodLogEntry objects
      final todayLogs = todayLogsRaw.map((log) {
        return FoodLogEntry.fromJson(Map<String, dynamic>.from(log));
      }).toList();

      // Calculate totals
      int totalCalories = 0;
      double totalProtein = 0;
      double totalCarbs = 0;
      double totalFat = 0;

      for (final log in todayLogs) {
        totalCalories += log.totalCalories;
        totalProtein += log.totalProtein;
        totalCarbs += log.totalCarbs;
        totalFat += log.totalFat;
      }

      final caloriesGoal = settings['daily_calorie_goal'] as int? ?? 2000;
      final proteinGoal = settings['daily_protein_goal'] as int? ?? 150;
      final waterGoal = settings['daily_water_goal'] as int? ?? 8;

      // Check if goals are reached (for confetti trigger)
      final previousProteinReached = state.proteinGoalReached;
      final proteinGoalReached = totalProtein >= proteinGoal;

      state = DailyProgress(
        caloriesConsumed: totalCalories,
        caloriesGoal: caloriesGoal,
        proteinConsumed: totalProtein,
        proteinGoal: proteinGoal,
        carbsConsumed: totalCarbs,
        fatConsumed: totalFat,
        waterConsumed: 0, // TODO: Add water tracking
        waterGoal: waterGoal,
        todayLogs: todayLogs,
        proteinGoalReached: proteinGoalReached && !previousProteinReached,
        caloriesGoalReached: totalCalories >= caloriesGoal,
      );
    } catch (e) {
      print('Error calculating progress: $e');
    }
  }

  /// Force refresh
  void refresh() {
    _calculateProgress();
  }

  /// Add a food log and refresh
  Future<void> addFoodLog(Map<String, dynamic> logData) async {
    await HiveService.addLog(logData);
    _calculateProgress();
  }
}

/// Provider for daily progress
final dailyProgressProvider =
    StateNotifierProvider<DailyProgressNotifier, DailyProgress>((ref) {
      return DailyProgressNotifier();
    });

/// Provider for confetti trigger
final confettiTriggerProvider = Provider<bool>((ref) {
  final progress = ref.watch(dailyProgressProvider);
  return progress.proteinGoalReached;
});

/// Streak data class
class StreakData {
  final int currentStreak;
  final Set<String> streakDays;

  StreakData({required this.currentStreak, required this.streakDays});

  factory StreakData.empty() => StreakData(currentStreak: 0, streakDays: {});
}

/// Streak notifier - reactive to Hive changes
class StreakNotifier extends StateNotifier<StreakData> {
  StreakNotifier() : super(StreakData.empty()) {
    _init();
  }

  void _init() {
    _calculateStreak();

    // Listen for changes in daily logs
    try {
      final box = Hive.box<Map>(HiveService.dailyLogsBox);
      box.listenable().addListener(_calculateStreak);
    } catch (e) {
      print('Error listening to Hive for streak: $e');
    }
  }

  void _calculateStreak() {
    final allLogs = HiveService.getAllLogs();
    final streakDays = <String>{};

    for (final log in allLogs) {
      final dateKey = log['date_key'] as String?;
      if (dateKey != null) {
        streakDays.add(dateKey);
      }
    }

    int streak = 0;
    DateTime checkDate = DateTime.now();

    String dateToKey(DateTime date) {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }

    while (true) {
      final dateKey = dateToKey(checkDate);
      if (streakDays.contains(dateKey)) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else {
        // If it's today and no logs yet, check from yesterday
        if (streak == 0 &&
            checkDate.year == DateTime.now().year &&
            checkDate.month == DateTime.now().month &&
            checkDate.day == DateTime.now().day) {
          checkDate = checkDate.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
    }

    state = StreakData(currentStreak: streak, streakDays: streakDays);
  }

  void refresh() {
    _calculateStreak();
  }
}

/// Provider for streak data
final streakProvider = StateNotifierProvider<StreakNotifier, StreakData>((ref) {
  return StreakNotifier();
});
