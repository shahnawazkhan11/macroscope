import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../models/harmful_ingredient.dart';

class IngredientResultScreen extends StatelessWidget {
  final IngredientScanResult result;
  final File imageFile;

  const IngredientResultScreen({
    super.key,
    required this.result,
    required this.imageFile,
  });

  Color _getRiskColor(RiskLevel level) {
    switch (level) {
      case RiskLevel.red:
        return AppColors.danger;
      case RiskLevel.orange:
        return Colors.orange;
      case RiskLevel.yellow:
        return Colors.yellow.shade700;
      case RiskLevel.green:
        return AppColors.safe;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            _buildHeader(context),
            
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Summary Card
                    _buildSummaryCard()
                        .animate()
                        .fadeIn(duration: 400.ms)
                        .slideY(begin: 0.2, end: 0),
                    const SizedBox(height: 24),
                    
                    // Results
                    if (result.isSafe)
                      _buildSafeResult()
                          .animate()
                          .fadeIn(delay: 200.ms, duration: 400.ms)
                          .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1))
                    else ...[
                      Text(
                        'Flagged Ingredients',
                        style: AppTextStyles.h4,
                      ),
                      const SizedBox(height: 16),
                      ...result.flaggedIngredients.asMap().entries.map(
                        (entry) => _buildIngredientCard(entry.value)
                            .animate()
                            .fadeIn(
                              delay: Duration(milliseconds: 200 + (entry.key * 100)),
                              duration: 400.ms,
                            )
                            .slideX(begin: 0.2, end: 0),
                      ),
                    ],
                    
                    const SizedBox(height: 24),
                    
                    // Disclaimer
                    _buildDisclaimer()
                        .animate()
                        .fadeIn(delay: 600.ms, duration: 400.ms),
                        
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.home, color: AppColors.background),
        label: Text(
          'Done',
          style: AppTextStyles.labelLarge.copyWith(color: AppColors.background),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.glassBorder),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 8),
          Text(
            'Safety Check Results',
            style: AppTextStyles.h4,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final bool hasIssues = !result.isSafe;
    final Color summaryColor = result.hasDangerousIngredients
        ? AppColors.danger
        : result.hasConcerningIngredients
            ? Colors.orange
            : AppColors.safe;
    
    final String summaryText = result.hasDangerousIngredients
        ? 'High Risk Detected!'
        : result.hasConcerningIngredients
            ? 'Some Concerns Found'
            : 'Looks Safe!';
    
    final IconData summaryIcon = result.hasDangerousIngredients
        ? Icons.warning_rounded
        : result.hasConcerningIngredients
            ? Icons.info_rounded
            : Icons.check_circle_rounded;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: summaryColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: summaryColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(
            summaryIcon,
            size: 64,
            color: summaryColor,
          ),
          const SizedBox(height: 12),
          Text(
            summaryText,
            style: AppTextStyles.h3.copyWith(color: summaryColor),
          ),
          const SizedBox(height: 8),
          if (hasIssues) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (result.redCount > 0) ...[
                  _buildCountBadge('🔴', result.redCount, AppColors.danger),
                  const SizedBox(width: 12),
                ],
                if (result.orangeCount > 0) ...[
                  _buildCountBadge('🟠', result.orangeCount, Colors.orange),
                  const SizedBox(width: 12),
                ],
                if (result.yellowCount > 0)
                  _buildCountBadge('🟡', result.yellowCount, Colors.yellow.shade700),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Text(
            hasIssues
                ? '${result.flaggedIngredients.length} ingredient(s) flagged'
                : 'No harmful ingredients detected',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountBadge(String emoji, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(
            '$count',
            style: AppTextStyles.labelLarge.copyWith(color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildSafeResult() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.safe.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.safe.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Text(
            '✅',
            style: TextStyle(fontSize: 48),
          ),
          const SizedBox(height: 16),
          Text(
            'No harmful ingredients found!',
            style: AppTextStyles.h4.copyWith(color: AppColors.safe),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'This product appears to be safe based on our database of known harmful additives.',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildIngredientCard(FlaggedIngredient flagged) {
    final ingredient = flagged.ingredient;
    final color = _getRiskColor(ingredient.riskLevel);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ingredient.id,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ingredient.displayName,
                  style: AppTextStyles.labelLarge,
                ),
              ),
              Text(
                ingredient.riskLevel.emoji,
                style: const TextStyle(fontSize: 24),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Risk Level Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              ingredient.riskLevel.displayName,
              style: AppTextStyles.caption.copyWith(color: color),
            ),
          ),
          const SizedBox(height: 12),
          
          // Health Concerns
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  size: 18,
                  color: color,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ingredient.healthConcerns,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Banned In
          if (ingredient.bannedIn.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.block_rounded,
                  size: 16,
                  color: AppColors.danger.withValues(alpha: 0.8),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: AppTextStyles.caption,
                      children: [
                        const TextSpan(
                          text: 'Banned/Restricted in: ',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        TextSpan(
                          text: ingredient.bannedIn.join(', '),
                          style: TextStyle(
                            color: AppColors.danger.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 20,
            color: AppColors.textHint,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This analysis is based on available data about food additives. Always consult with healthcare professionals for specific dietary concerns.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textHint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
