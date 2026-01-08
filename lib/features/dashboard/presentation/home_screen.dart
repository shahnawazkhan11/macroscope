import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/services/hive_service.dart';
import '../../../models/food_log_entry.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../scanner/presentation/camera_screen.dart';
import '../../scanner/presentation/ingredient_scanner_screen.dart';
import '../providers/daily_progress_provider.dart';
import '../widgets/progress_rings.dart';
import '../widgets/nlp_input_widget.dart';
import '../widgets/food_log_card.dart';
import '../widgets/goals_settings_dialog.dart';
import '../widgets/edit_food_log_dialog.dart';
import '../widgets/streak_calendar_dialog.dart';
import 'custom_recipe_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late ConfettiController _confettiController;
  bool _hasPlayedConfettiToday = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );

    // Check if confetti already played today
    final lastConfetti = HiveService.getSetting<String>('last_confetti_date');
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _hasPlayedConfettiToday = lastConfetti == today;
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _checkConfetti(DailyProgress progress) {
    if (!_hasPlayedConfettiToday && progress.proteinGoalReached) {
      _confettiController.play();
      _hasPlayedConfettiToday = true;

      // Save that we played confetti today
      final today = DateTime.now().toIso8601String().substring(0, 10);
      HiveService.setSetting('last_confetti_date', today);

      // Show celebration dialog
      _showCelebrationDialog();
    }
  }

  void _showCelebrationDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 64)).animate().scale(
              begin: const Offset(0, 0),
              end: const Offset(1, 1),
              duration: 500.ms,
              curve: Curves.elasticOut,
            ),
            const SizedBox(height: 16),
            Text(
              'Protein Goal Reached!',
              style: AppTextStyles.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Amazing work! You\'ve hit your daily protein goal. Keep crushing it! 💪',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Thanks!',
              style: AppTextStyles.labelLarge.copyWith(
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final progress = ref.watch(dailyProgressProvider);
    final userName =
        user?.displayName ??
        HiveService.getSetting<String>('user_name') ??
        'Friend';

    // Check for confetti trigger
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkConfetti(progress);
    });

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar
                  _buildTopBar(userName),
                  const SizedBox(height: 24),

                  // Progress Rings
                  Center(
                        child: ProgressRings(
                          caloriesProgress: progress.caloriesProgress,
                          proteinProgress: progress.proteinProgress,
                          caloriesRemaining: progress.caloriesRemaining,
                          proteinRemaining: progress.proteinRemaining,
                        ),
                      )
                      .animate()
                      .fadeIn(duration: 600.ms)
                      .scale(
                        begin: const Offset(0.8, 0.8),
                        end: const Offset(1, 1),
                        duration: 600.ms,
                        curve: Curves.easeOut,
                      ),
                  const SizedBox(height: 24),

                  // Quick Stats
                  QuickStatsRow(
                    proteinCurrent: progress.proteinConsumed,
                    proteinGoal: progress.proteinGoal,
                    carbsCurrent: progress.carbsConsumed,
                    waterCurrent: progress.waterConsumed,
                    waterGoal: progress.waterGoal,
                  ),
                  const SizedBox(height: 32),

                  // NLP Input
                  NlpInputWidget(
                    onLogAdded: () {
                      // Refresh happens automatically via provider
                    },
                  ),
                  const SizedBox(height: 32),

                  // Recent Logs
                  RecentLogsList(
                    logs: progress.todayLogs,
                    onDeleteLog: (id) async {
                      await HiveService.deleteLog(id);
                      ref.read(dailyProgressProvider.notifier).refresh();
                    },
                    onEditLog: (entry) =>
                        _showEditFoodLogDialog(context, entry),
                  ),
                  const SizedBox(height: 80), // Space for FAB
                ],
              ),
            ),
          ),

          // Confetti overlay
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.primary,
                AppColors.proteinRing,
                AppColors.caloriesRing,
                AppColors.safe,
                Colors.yellow,
                Colors.purple,
              ],
              numberOfParticles: 50,
              gravity: 0.3,
            ),
          ),
        ],
      ),

      // Floating Action Button
      floatingActionButton:
          FloatingActionButton(
                onPressed: () => _showAddOptions(context),
                backgroundColor: AppColors.primary,
                child: const Icon(
                  Icons.add,
                  size: 28,
                  color: AppColors.background,
                ),
              )
              .animate()
              .fadeIn(delay: 400.ms, duration: 300.ms)
              .scale(
                begin: const Offset(0, 0),
                end: const Offset(1, 1),
                delay: 400.ms,
                duration: 300.ms,
                curve: Curves.elasticOut,
              ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildTopBar(String userName) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${DateFormatters.getGreeting()},',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(userName, style: AppTextStyles.h2),
              ],
            )
            .animate()
            .fadeIn(duration: 400.ms)
            .slideX(begin: -0.2, end: 0, duration: 400.ms),

        Row(
          children: [
            // Settings button
            GestureDetector(
                  onTap: () => _showGoalsSettings(context),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: const Icon(
                      Icons.settings_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
                .animate()
                .fadeIn(delay: 150.ms, duration: 400.ms)
                .slideX(begin: 0.2, end: 0, delay: 150.ms, duration: 400.ms),
            const SizedBox(width: 8),
            // Streak indicator - uses reactive provider
            Consumer(
              builder: (context, ref, child) {
                final streakData = ref.watch(streakProvider);
                return GestureDetector(
                  onTap: () => showStreakCalendarDialog(context),
                  child:
                      Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.glassBorder),
                            ),
                            child: Row(
                              children: [
                                const Text(
                                  '🔥',
                                  style: TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '${streakData.currentStreak} Days',
                                  style: AppTextStyles.labelMedium,
                                ),
                              ],
                            ),
                          )
                          .animate()
                          .fadeIn(delay: 200.ms, duration: 400.ms)
                          .slideX(
                            begin: 0.2,
                            end: 0,
                            delay: 200.ms,
                            duration: 400.ms,
                          ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  void _showGoalsSettings(BuildContext context) async {
    final result = await showGoalsSettingsDialog(context);
    if (result == true) {
      // Settings were saved, provider already refreshed
    }
  }

  void _showEditFoodLogDialog(BuildContext context, FoodLogEntry entry) {
    showEditFoodLogDialog(
      context,
      entry: entry,
      onSave: (updatedEntry) async {
        // Update the log entry without affecting the original recipe
        await HiveService.updateLog(updatedEntry.id, {
          'name': updatedEntry.name,
          'quantity': updatedEntry.quantity,
          'unit': updatedEntry.unit,
          'calories': updatedEntry.calories,
          'protein': updatedEntry.protein,
          'carbs': updatedEntry.carbs,
          'fat': updatedEntry.fat,
        });
        ref.read(dailyProgressProvider.notifier).refresh();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${updatedEntry.name} updated'),
              backgroundColor: AppColors.safe,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      onDelete: () async {
        await HiveService.deleteLog(entry.id);
        ref.read(dailyProgressProvider.notifier).refresh();
      },
    );
  }

  void _showAddOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        decoration: const BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textHint,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),
            Text('Add Food', style: AppTextStyles.h3),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildOptionCard(
                    context,
                    icon: Icons.camera_alt_outlined,
                    label: 'Scan',
                    subtitle: 'Photo of label',
                    color: AppColors.primary,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CameraScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildOptionCard(
                    context,
                    icon: Icons.edit_outlined,
                    label: 'Type',
                    subtitle: 'AI-powered',
                    color: AppColors.proteinRing,
                    onTap: () {
                      Navigator.pop(context);
                      _showNlpInput(context);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildOptionCard(
                    context,
                    icon: Icons.restaurant_menu_outlined,
                    label: 'Custom',
                    subtitle: 'My recipes',
                    color: AppColors.safe,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const CustomRecipeScreen(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildOptionCard(
                    context,
                    icon: Icons.shield_outlined,
                    label: 'Safety',
                    subtitle: 'Check harmful',
                    color: AppColors.danger,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const IngredientScannerScreen(),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showNlpInput(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FloatingNlpInput(
        onClose: () => Navigator.pop(context),
        onLogAdded: () {
          Navigator.pop(context);
        },
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.3)),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 24, color: color),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: AppTextStyles.labelMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.caption.copyWith(fontSize: 10),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 300.ms)
        .scale(
          begin: const Offset(0.9, 0.9),
          end: const Offset(1, 1),
          duration: 300.ms,
        );
  }
}
