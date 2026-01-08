import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../providers/daily_progress_provider.dart';

/// Shows a calendar dialog displaying streak days
Future<void> showStreakCalendarDialog(BuildContext context) {
  return showDialog(
    context: context,
    builder: (context) => const StreakCalendarDialog(),
  );
}

class StreakCalendarDialog extends ConsumerStatefulWidget {
  const StreakCalendarDialog({super.key});

  @override
  ConsumerState<StreakCalendarDialog> createState() =>
      _StreakCalendarDialogState();
}

class _StreakCalendarDialogState extends ConsumerState<StreakCalendarDialog> {
  late DateTime _currentMonth;

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime.now();
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _dateToKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Watch the streak provider for reactive updates
    final streakData = ref.watch(streakProvider);
    final currentStreak = streakData.currentStreak;
    final streakDays = streakData.streakDays;

    return Dialog(
          backgroundColor: AppColors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header with streak count
                _buildHeader(currentStreak),
                const SizedBox(height: 20),

                // Month navigation
                _buildMonthNav(),
                const SizedBox(height: 16),

                // Weekday headers
                _buildWeekdayHeaders(),
                const SizedBox(height: 8),

                // Calendar grid
                _buildCalendarGrid(streakDays),
                const SizedBox(height: 20),

                // Legend
                _buildLegend(),
                const SizedBox(height: 16),

                // Close button
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Close',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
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
          curve: Curves.easeOut,
        );
  }

  Widget _buildHeader(int currentStreak) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 32)),
            const SizedBox(width: 8),
            Text(
              '$currentStreak',
              style: AppTextStyles.h1.copyWith(
                fontSize: 36,
                color: currentStreak > 0
                    ? AppColors.caloriesRing
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          currentStreak == 1 ? 'Day Streak' : 'Days Streak',
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (currentStreak > 0) ...[
          const SizedBox(height: 8),
          Text(
            'Keep it up! 💪',
            style: AppTextStyles.labelMedium.copyWith(color: AppColors.safe),
          ),
        ],
      ],
    );
  }

  Widget _buildMonthNav() {
    final monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          onPressed: _previousMonth,
          icon: const Icon(Icons.chevron_left, color: AppColors.textSecondary),
        ),
        Text(
          '${monthNames[_currentMonth.month - 1]} ${_currentMonth.year}',
          style: AppTextStyles.labelLarge,
        ),
        IconButton(
          onPressed: _nextMonth,
          icon: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildWeekdayHeaders() {
    const weekdays = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: weekdays
          .map(
            (day) => SizedBox(
              width: 36,
              child: Center(
                child: Text(
                  day,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildCalendarGrid(Set<String> streakDays) {
    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      0,
    );
    final daysInMonth = lastDayOfMonth.day;
    final startingWeekday = firstDayOfMonth.weekday % 7; // 0 = Sunday

    final today = DateTime.now();

    List<Widget> dayWidgets = [];

    // Empty cells before first day
    for (int i = 0; i < startingWeekday; i++) {
      dayWidgets.add(const SizedBox(width: 36, height: 36));
    }

    // Day cells
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(_currentMonth.year, _currentMonth.month, day);
      final dateKey = _dateToKey(date);
      final hasStreak = streakDays.contains(dateKey);
      final isToday = _isSameDay(date, today);
      final isFuture = date.isAfter(today);

      dayWidgets.add(_buildDayCell(day, hasStreak, isToday, isFuture));
    }

    // Build rows
    List<Widget> rows = [];
    for (int i = 0; i < dayWidgets.length; i += 7) {
      final end = (i + 7 < dayWidgets.length) ? i + 7 : dayWidgets.length;
      final rowChildren = dayWidgets.sublist(i, end);

      // Pad last row if needed
      while (rowChildren.length < 7) {
        rowChildren.add(const SizedBox(width: 36, height: 36));
      }

      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: rowChildren,
          ),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildDayCell(int day, bool hasStreak, bool isToday, bool isFuture) {
    Color bgColor;
    Color textColor;

    if (hasStreak) {
      bgColor = AppColors.safe;
      textColor = Colors.white;
    } else if (isToday) {
      bgColor = AppColors.primary.withOpacity(0.2);
      textColor = AppColors.primary;
    } else if (isFuture) {
      bgColor = Colors.transparent;
      textColor = AppColors.textHint.withOpacity(0.5);
    } else {
      bgColor = Colors.transparent;
      textColor = AppColors.textSecondary;
    }

    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: isToday && !hasStreak
            ? Border.all(color: AppColors.primary, width: 2)
            : null,
      ),
      child: Center(
        child: Text(
          '$day',
          style: AppTextStyles.labelSmall.copyWith(
            color: textColor,
            fontWeight: hasStreak || isToday
                ? FontWeight.bold
                : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildLegendItem(AppColors.safe, 'Logged'),
        const SizedBox(width: 20),
        _buildLegendItem(
          AppColors.primary.withOpacity(0.2),
          'Today',
          border: AppColors.primary,
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label, {Color? border}) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: border != null ? Border.all(color: border, width: 2) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
