import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/services/gemini_service.dart';
import '../../../core/services/hive_service.dart';
import '../providers/daily_progress_provider.dart';

/// NLP Input Widget for natural language food logging
class NlpInputWidget extends ConsumerStatefulWidget {
  final VoidCallback? onLogAdded;

  const NlpInputWidget({
    super.key,
    this.onLogAdded,
  });

  @override
  ConsumerState<NlpInputWidget> createState() => _NlpInputWidgetState();
}

class _NlpInputWidgetState extends ConsumerState<NlpInputWidget> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isProcessing = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _processInput() async {
    final input = _controller.text.trim();
    if (input.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      // SMART CACHING: First check local custom recipes for a match
      final localMatches = HiveService.searchRecipes(input);
      
      if (localMatches.isNotEmpty) {
        // Found local match - use it instantly without API call! ⚡
        final match = localMatches.first;
        
        final logData = {
          'name': match['name'] as String? ?? 'Unknown',
          'quantity': 1,
          'unit': 'serving',
          'calories': (match['calories'] as num?)?.toInt() ?? 0,
          'protein': (match['protein'] as num?)?.toDouble() ?? 0.0,
          'carbs': (match['carbs'] as num?)?.toDouble() ?? 0.0,
          'fat': (match['fat'] as num?)?.toDouble() ?? 0.0,
          'source': 'cached_recipe',
        };

        await HiveService.addLog(logData);
        
        // Refresh progress
        ref.read(dailyProgressProvider.notifier).refresh();

        // Clear input
        _controller.clear();
        _focusNode.unfocus();

        // Show success feedback with cache indicator
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.bolt, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    '${match['name']} logged instantly!',
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
              backgroundColor: AppColors.safe,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
        }

        widget.onLogAdded?.call();
        return; // Exit early - no API call needed
      }
      
      // No local match found - use Gemini API
      final result = await GeminiService.parseNaturalLanguage(input);

      if (result == null || result.isEmpty) {
        setState(() {
          _errorMessage = 'Could not identify any food items. Try again.';
          _isProcessing = false;
        });
        return;
      }

      // Add each food item to logs
      for (final item in result) {
        final macros = item['standard_macros'] as Map<String, dynamic>?;
        final quantity = (item['quantity'] as num?)?.toInt() ?? 1;

        // Get raw values
        var calories = (macros?['cals'] as num?)?.toInt() ?? 0;
        var protein = (macros?['prot'] as num?)?.toDouble() ?? 0.0;
        var carbs = (macros?['carbs'] as num?)?.toDouble() ?? 0.0;
        var fat = (macros?['fat'] as num?)?.toDouble() ?? 0.0;
        
        // AGGRESSIVE SANITY CHECKS: Fix AI hallucinations like 3100g protein
        // Step 1: Fix values > 1000 (clearly wrong by factor of 100x)
        if (protein > 1000) protein = protein / 100;
        if (carbs > 1000) carbs = carbs / 100;
        if (fat > 1000) fat = fat / 100;
        if (calories > 10000) calories = (calories / 10).toInt();
        
        // Step 2: Fix values > 100 (still wrong - no food has 100g protein per serving)
        if (protein > 100) protein = protein / 10;
        if (carbs > 200) carbs = carbs / 10;
        if (fat > 100) fat = fat / 10;
        if (calories > 2000) calories = (calories / 10).toInt();
        
        // Step 3: Final cap - protein can't exceed 50g per serving realistically
        if (protein > 50) protein = 31.0; // Default to chicken breast value
        if (calories > 1000) calories = 200; // Default reasonable value

        final logData = {
          'name': item['item'] as String? ?? 'Unknown',
          'quantity': quantity,
          'unit': item['estimated_unit'] as String? ?? 'serving',
          'calories': calories,
          'protein': protein,
          'carbs': carbs,
          'fat': fat,
          'source': 'nlp',
        };

        await HiveService.addLog(logData);
      }

      // Refresh progress
      ref.read(dailyProgressProvider.notifier).refresh();

      // Clear input
      _controller.clear();
      _focusNode.unfocus();

      // Show success feedback
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result.length} item${result.length > 1 ? 's' : ''} logged!',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: AppColors.safe,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      widget.onLogAdded?.call();
    } catch (e) {
      setState(() {
        _errorMessage = 'Error processing input. Please try again.';
      });
      print('NLP Error: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Error message
        if (_errorMessage != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: AppColors.danger.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              _errorMessage!,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.danger,
              ),
            ),
          ),
        
        // Input field
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focusNode.hasFocus 
                  ? AppColors.primary 
                  : AppColors.glassBorder,
              width: _focusNode.hasFocus ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Text input
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  enabled: !_isProcessing,
                  style: AppTextStyles.bodyMedium,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Describe your meal...',
                    hintStyle: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textHint,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.only(left: 16, right: 8),
                      child: Icon(
                        Icons.restaurant_menu_outlined,
                        color: AppColors.textHint,
                        size: 22,
                      ),
                    ),
                    prefixIconConstraints: const BoxConstraints(
                      minWidth: 48,
                    ),
                  ),
                  onSubmitted: (_) => _processInput(),
                ),
              ),
              
              // Send button
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _isProcessing
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        ),
                      )
                    : IconButton(
                        onPressed: _processInput,
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.arrow_upward_rounded,
                            color: AppColors.background,
                            size: 20,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
        
        // Example hints
        if (!_focusNode.hasFocus && _controller.text.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              children: [
                _buildHintChip('I had 2 eggs and toast'),
                _buildHintChip('Chicken salad for lunch'),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildHintChip(String text) {
    return InkWell(
      onTap: () {
        _controller.text = text;
        _focusNode.requestFocus();
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lightbulb_outline,
              size: 14,
              color: AppColors.textHint,
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating NLP Input - for use above keyboard
class FloatingNlpInput extends StatelessWidget {
  final VoidCallback? onClose;
  final VoidCallback? onLogAdded;

  const FloatingNlpInput({
    super.key,
    this.onClose,
    this.onLogAdded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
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
          const SizedBox(height: 16),
          
          // Title row
          Row(
            children: [
              Text(
                'Log with AI',
                style: AppTextStyles.h4,
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'BETA',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontSize: 10,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close),
                iconSize: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Input widget
          NlpInputWidget(onLogAdded: onLogAdded),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
