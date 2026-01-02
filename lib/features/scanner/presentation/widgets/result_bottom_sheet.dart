import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/services/hive_service.dart';

/// Bottom sheet displaying the AI analysis result
class ResultBottomSheet extends ConsumerStatefulWidget {
  final Map<String, dynamic> analysisResult;
  final File imageFile;
  final VoidCallback onSave;
  final VoidCallback onRetake;

  const ResultBottomSheet({
    super.key,
    required this.analysisResult,
    required this.imageFile,
    required this.onSave,
    required this.onRetake,
  });

  @override
  ConsumerState<ResultBottomSheet> createState() => _ResultBottomSheetState();
}

class _ResultBottomSheetState extends ConsumerState<ResultBottomSheet> {
  late TextEditingController _nameController;
  late TextEditingController _servingController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.analysisResult['product_name'] ?? 'Unknown Product',
    );
    _servingController = TextEditingController(
      text: (widget.analysisResult['serving_size_g'] ?? 100).toString(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _servingController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _macros {
    return widget.analysisResult['macros_per_100g'] ?? 
           widget.analysisResult['macros'] ?? 
           {'calories': 0, 'protein': 0, 'carbs': 0, 'fat': 0};
  }

  Map<String, dynamic> get _safety {
    return widget.analysisResult['ingredients_analysis'] ?? 
           widget.analysisResult['safety'] ?? 
           {};
  }

  bool get _isSafe {
    final safety = _safety;
    final isHalal = safety['is_halal_compliant'] ?? safety['halal'] ?? true;
    final bannedEU = safety['banned_in_eu'] ?? false;
    final bannedUK = safety['banned_in_uk'] ?? false;
    final bannedUS = safety['banned_in_us'] ?? false;
    
    // Check user settings
    final halalMode = HiveService.getSetting<bool>('halal_mode') ?? false;
    final region = HiveService.getSetting<String>('region') ?? 'USA';
    
    if (halalMode && !isHalal) return false;
    if (region == 'EU' && bannedEU) return false;
    if (region == 'UK' && bannedUK) return false;
    if (region == 'USA' && bannedUS) return false;
    
    return true;
  }

  String get _safetyWarning {
    return _safety['safety_warning'] ?? _safety['reason'] ?? '';
  }

  List<String> get _additives {
    final additives = _safety['additives_found'];
    if (additives is List) {
      return additives.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<void> _saveLog() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final servingSize = int.tryParse(_servingController.text) ?? 100;
      final multiplier = servingSize / 100.0;
      
      final productName = _nameController.text;
      final calories = ((_macros['calories'] ?? 0) * multiplier).round();
      final protein = ((_macros['protein'] ?? 0) * multiplier).toDouble();
      final carbs = ((_macros['carbs'] ?? 0) * multiplier).toDouble();
      final fat = ((_macros['fat'] ?? 0) * multiplier).toDouble();

      // Log the food entry
      await HiveService.addLog({
        'name': productName,
        'quantity': 1,
        'unit': 'serving',
        'serving_size_g': servingSize,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'is_safe': _isSafe,
        'additives': _additives,
        'safety_warning': _safetyWarning,
      });
      
      // Smart Caching: Silently save to custom recipes for future quick lookup
      // Only save if the recipe doesn't already exist
      if (!HiveService.recipeExists(productName)) {
        await HiveService.saveRecipe({
          'name': productName,
          'calories': calories,
          'protein': protein,
          'carbs': carbs,
          'fat': fat,
          'source': 'scanned', // Mark as auto-saved from scan
        });
      }

      widget.onSave();
    } catch (e) {
      debugPrint('Error saving log: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textHint,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Safety Banner
                  _buildSafetyBanner(),
                  const SizedBox(height: 20),

                  // Product Name (Editable)
                  Text('Product Name', style: AppTextStyles.labelMedium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    style: AppTextStyles.h4,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.cardBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Serving Size (Editable)
                  Text('Serving Size (g)', style: AppTextStyles.labelMedium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _servingController,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.bodyLarge,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppColors.cardBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      suffixText: 'g',
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Macros Grid
                  Text('Nutrition (per 100g)', style: AppTextStyles.labelMedium),
                  const SizedBox(height: 12),
                  _buildMacrosGrid(),
                  const SizedBox(height: 24),

                  // Additives List
                  if (_additives.isNotEmpty) ...[
                    Text('Additives Found', style: AppTextStyles.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _additives.map((additive) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            additive,
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.danger,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: widget.onRetake,
                          child: const Text('Retake'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _saveLog,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.background,
                                  ),
                                )
                              : const Text('Save & Log'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isSafe
            ? AppColors.safe.withValues(alpha: 0.2)
            : AppColors.danger.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _isSafe ? AppColors.safe : AppColors.danger,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            _isSafe ? Icons.check_circle : Icons.warning_rounded,
            color: _isSafe ? AppColors.safe : AppColors.danger,
            size: 32,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isSafe ? 'Safe to Consume' : 'Safety Warning',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: _isSafe ? AppColors.safe : AppColors.danger,
                  ),
                ),
                if (_safetyWarning.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    _safetyWarning,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: _isSafe ? AppColors.safe : AppColors.danger,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacrosGrid() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMacroItem(
            'Calories',
            '${_macros['calories'] ?? 0}',
            'kcal',
            AppColors.caloriesRing,
          ),
          _buildMacroDivider(),
          _buildMacroItem(
            'Protein',
            '${(_macros['protein'] ?? 0).toStringAsFixed(1)}',
            'g',
            AppColors.proteinRing,
          ),
          _buildMacroDivider(),
          _buildMacroItem(
            'Carbs',
            '${(_macros['carbs'] ?? 0).toStringAsFixed(1)}',
            'g',
            AppColors.primary,
          ),
          _buildMacroDivider(),
          _buildMacroItem(
            'Fat',
            '${(_macros['fat'] ?? 0).toStringAsFixed(1)}',
            'g',
            AppColors.waterRing,
          ),
        ],
      ),
    );
  }

  Widget _buildMacroItem(String label, String value, String unit, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTextStyles.numeric.copyWith(
            color: color,
            fontSize: 22,
          ),
        ),
        Text(
          unit,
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

  Widget _buildMacroDivider() {
    return Container(
      width: 1,
      height: 50,
      color: AppColors.glassBorder,
    );
  }
}
