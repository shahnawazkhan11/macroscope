import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/services/hive_service.dart';
import '../providers/daily_progress_provider.dart';

/// Dialog for editing daily goals (calories and protein targets)
class GoalsSettingsDialog extends ConsumerStatefulWidget {
  const GoalsSettingsDialog({super.key});

  @override
  ConsumerState<GoalsSettingsDialog> createState() => _GoalsSettingsDialogState();
}

class _GoalsSettingsDialogState extends ConsumerState<GoalsSettingsDialog> {
  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Load current values from Hive
    final settings = HiveService.getSettings();
    final currentCalories = settings['daily_calorie_goal'] as int? ?? 2000;
    final currentProtein = settings['daily_protein_goal'] as int? ?? 150;
    
    _caloriesController = TextEditingController(text: currentCalories.toString());
    _proteinController = TextEditingController(text: currentProtein.toString());
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    super.dispose();
  }

  Future<void> _saveGoals() async {
    final calories = int.tryParse(_caloriesController.text);
    final protein = int.tryParse(_proteinController.text);

    if (calories == null || calories < 500 || calories > 10000) {
      _showError('Please enter a valid calorie goal (500-10000)');
      return;
    }

    if (protein == null || protein < 10 || protein > 500) {
      _showError('Please enter a valid protein goal (10-500g)');
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Save to Hive
      await HiveService.updateSettings({
        'daily_calorie_goal': calories,
        'daily_protein_goal': protein,
      });

      // Refresh the daily progress provider
      ref.read(dailyProgressProvider.notifier).refresh();

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Goals updated successfully!'),
            backgroundColor: AppColors.safe,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      _showError('Failed to save goals');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textHint,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.flag_outlined,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text('Daily Goals', style: AppTextStyles.h3),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Set your personal daily targets',
            style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          
          // Calorie Goal Input
          _buildGoalInput(
            controller: _caloriesController,
            label: 'Daily Calorie Goal',
            hint: 'e.g., 2000',
            suffix: 'kcal',
            icon: Icons.local_fire_department_outlined,
            iconColor: AppColors.caloriesRing,
          ),
          const SizedBox(height: 16),
          
          // Protein Goal Input
          _buildGoalInput(
            controller: _proteinController,
            label: 'Daily Protein Goal',
            hint: 'e.g., 150',
            suffix: 'g',
            icon: Icons.fitness_center_outlined,
            iconColor: AppColors.proteinRing,
          ),
          const SizedBox(height: 24),
          
          // Save Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveGoals,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(AppColors.background),
                      ),
                    )
                  : Text(
                      'Save Goals',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.background,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildGoalInput({
    required TextEditingController controller,
    required String label,
    required String hint,
    required String suffix,
    required IconData icon,
    required Color iconColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: AppTextStyles.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textHint),
              prefixIcon: Icon(icon, color: iconColor),
              suffixText: suffix,
              suffixStyle: AppTextStyles.labelMedium.copyWith(color: AppColors.textSecondary),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }
}

/// Show the goals settings dialog
Future<bool?> showGoalsSettingsDialog(BuildContext context) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const GoalsSettingsDialog(),
  );
}
