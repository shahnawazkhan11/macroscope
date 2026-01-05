import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../models/food_log_entry.dart';
import 'progress_rings.dart';

/// Food Log Item Card
class FoodLogCard extends StatelessWidget {
  final FoodLogEntry entry;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const FoodLogCard({
    super.key,
    required this.entry,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(entry.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.danger.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.delete_outline,
          color: AppColors.danger,
        ),
      ),
      onDismissed: (_) => onDelete?.call(),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Row(
            children: [
              // Compact progress rings
              CompactProgressRings(
                caloriesProgress: entry.totalCalories / 500, // Relative to ~meal size
                proteinProgress: entry.totalProtein / 30,
                size: 48,
              ),
              const SizedBox(width: 16),
              
              // Food info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      style: AppTextStyles.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${entry.quantity} ${entry.unit}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              
              // Macros summary
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${entry.totalCalories} kcal',
                    style: AppTextStyles.numericSmall.copyWith(
                      color: AppColors.caloriesRing,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${entry.totalProtein.toStringAsFixed(0)}g protein',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.proteinRing,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    )
    .animate()
    .fadeIn(duration: 300.ms)
    .slideX(begin: 0.1, end: 0, duration: 300.ms, curve: Curves.easeOut);
  }
}

/// Recent Logs List Widget
class RecentLogsList extends StatelessWidget {
  final List<FoodLogEntry> logs;
  final VoidCallback? onAddPressed;
  final Function(String)? onDeleteLog;
  final Function(FoodLogEntry)? onEditLog;

  const RecentLogsList({
    super.key,
    required this.logs,
    this.onAddPressed,
    this.onDeleteLog,
    this.onEditLog,
  });

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) {
      return _buildEmptyState();
    }

    // Sort by timestamp (newest first)
    final sortedLogs = List<FoodLogEntry>.from(logs)
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    // Show only recent 5
    final recentLogs = sortedLogs.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Today\'s Meals',
              style: AppTextStyles.h4,
            ),
            Text(
              '${logs.length} item${logs.length > 1 ? 's' : ''}',
              style: AppTextStyles.caption,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...recentLogs.map((log) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FoodLogCard(
            entry: log,
            onTap: () => onEditLog?.call(log),
            onDelete: () => onDeleteLog?.call(log.id),
          ),
        )),
        if (logs.length > 5)
          Center(
            child: TextButton(
              onPressed: () {
                // TODO: Navigate to full logs screen
              },
              child: Text(
                'View all ${logs.length} items',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.restaurant_menu_outlined,
            size: 48,
            color: AppColors.textHint,
          )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 1500.ms),
          const SizedBox(height: 16),
          Text(
            'No meals logged yet',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add your first meal',
            style: AppTextStyles.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    )
    .animate()
    .fadeIn(duration: 500.ms);
  }
}

/// Quick Stats Row
class QuickStatsRow extends StatelessWidget {
  final double proteinCurrent;
  final int proteinGoal;
  final double carbsCurrent;
  final int waterCurrent;
  final int waterGoal;

  const QuickStatsRow({
    super.key,
    required this.proteinCurrent,
    required this.proteinGoal,
    required this.carbsCurrent,
    required this.waterCurrent,
    required this.waterGoal,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildQuickStat(
          'Protein',
          '${proteinCurrent.toStringAsFixed(0)}g',
          '${proteinGoal}g',
          AppColors.proteinRing,
        ),
        _buildQuickStat(
          'Carbs',
          '${carbsCurrent.toStringAsFixed(0)}g',
          '—',
          AppColors.primary,
        ),
        _buildQuickStat(
          'Water',
          '$waterCurrent',
          '$waterGoal',
          AppColors.waterRing,
        ),
      ],
    )
    .animate()
    .fadeIn(delay: 200.ms, duration: 400.ms)
    .slideY(begin: 0.2, end: 0, delay: 200.ms, duration: 400.ms);
  }

  Widget _buildQuickStat(String label, String current, String goal, Color color) {
    return Column(
      children: [
        Text(
          current,
          style: AppTextStyles.numericSmall.copyWith(color: color),
        ),
        Text(
          '/ $goal',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: AppTextStyles.labelSmall,
        ),
      ],
    );
  }
}
