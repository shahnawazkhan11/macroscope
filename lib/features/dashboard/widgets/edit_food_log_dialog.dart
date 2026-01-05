import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../models/food_log_entry.dart';

/// Dialog to edit a food log entry (without affecting original recipe)
class EditFoodLogDialog extends StatefulWidget {
  final FoodLogEntry entry;
  final Function(FoodLogEntry) onSave;
  final VoidCallback? onDelete;

  const EditFoodLogDialog({
    super.key,
    required this.entry,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<EditFoodLogDialog> createState() => _EditFoodLogDialogState();
}

class _EditFoodLogDialogState extends State<EditFoodLogDialog> {
  late TextEditingController _nameController;
  late TextEditingController _quantityController;
  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;
  late String _selectedUnit;

  final List<String> _units = [
    'serving',
    'g',
    'ml',
    'oz',
    'cup',
    'tbsp',
    'tsp',
    'piece',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.entry.name);
    _quantityController = TextEditingController(
      text: widget.entry.quantity.toString(),
    );
    _caloriesController = TextEditingController(
      text: widget.entry.calories.toString(),
    );
    _proteinController = TextEditingController(
      text: widget.entry.protein.toStringAsFixed(1),
    );
    _carbsController = TextEditingController(
      text: widget.entry.carbs.toStringAsFixed(1),
    );
    _fatController = TextEditingController(
      text: widget.entry.fat.toStringAsFixed(1),
    );
    _selectedUnit = widget.entry.unit;

    // Ensure selected unit is in the list
    if (!_units.contains(_selectedUnit)) {
      _units.insert(0, _selectedUnit);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _quantityController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a name')));
      return;
    }

    final quantity = int.tryParse(_quantityController.text) ?? 1;
    final calories = int.tryParse(_caloriesController.text) ?? 0;
    final protein = double.tryParse(_proteinController.text) ?? 0.0;
    final carbs = double.tryParse(_carbsController.text) ?? 0.0;
    final fat = double.tryParse(_fatController.text) ?? 0.0;

    final updatedEntry = widget.entry.copyWith(
      name: name,
      quantity: quantity,
      unit: _selectedUnit,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
    );

    widget.onSave(updatedEntry);
    Navigator.pop(context);
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Entry', style: AppTextStyles.h4),
        content: Text(
          'Are you sure you want to delete "${widget.entry.name}"?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: AppTextStyles.labelMedium),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close confirm dialog
              Navigator.pop(context); // Close edit dialog
              widget.onDelete?.call();
            },
            child: Text(
              'Delete',
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
          backgroundColor: AppColors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Edit Entry', style: AppTextStyles.h3),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textSecondary,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Changes apply only to this log entry',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textHint,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Name field
                  _buildTextField(
                    controller: _nameController,
                    label: 'Name',
                    icon: Icons.restaurant_outlined,
                  ),
                  const SizedBox(height: 16),

                  // Quantity and Unit row
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _buildTextField(
                          controller: _quantityController,
                          label: 'Quantity',
                          icon: Icons.numbers,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: _buildUnitDropdown()),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Nutrition section header
                  Row(
                    children: [
                      Icon(
                        Icons.pie_chart_outline,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Nutrition per ${_selectedUnit}',
                        style: AppTextStyles.labelLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Macros grid
                  Row(
                    children: [
                      Expanded(
                        child: _buildMacroField(
                          controller: _caloriesController,
                          label: 'Calories',
                          color: AppColors.caloriesRing,
                          suffix: 'kcal',
                          isInteger: true,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMacroField(
                          controller: _proteinController,
                          label: 'Protein',
                          color: AppColors.proteinRing,
                          suffix: 'g',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildMacroField(
                          controller: _carbsController,
                          label: 'Carbs',
                          color: AppColors.primary,
                          suffix: 'g',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildMacroField(
                          controller: _fatController,
                          label: 'Fat',
                          color: AppColors.warning,
                          suffix: 'g',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Action buttons
                  Row(
                    children: [
                      // Delete button
                      if (widget.onDelete != null)
                        TextButton.icon(
                          onPressed: _confirmDelete,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Delete'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                          ),
                        ),
                      const Spacer(),
                      // Save button
                      ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.background,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Save Changes'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        )
        .animate()
        .fadeIn(duration: 200.ms)
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: 200.ms,
          curve: Curves.easeOut,
        );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: AppTextStyles.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: AppTextStyles.caption,
        prefixIcon: Icon(icon, size: 20, color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildUnitDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedUnit,
          isExpanded: true,
          dropdownColor: AppColors.cardBackground,
          style: AppTextStyles.bodyMedium,
          icon: const Icon(
            Icons.arrow_drop_down,
            color: AppColors.textSecondary,
          ),
          items: _units.map((unit) {
            return DropdownMenuItem(value: unit, child: Text(unit));
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedUnit = value);
            }
          },
        ),
      ),
    );
  }

  Widget _buildMacroField({
    required TextEditingController controller,
    required String label,
    required Color color,
    required String suffix,
    bool isInteger = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.caption.copyWith(color: color)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: isInteger
              ? [FilteringTextInputFormatter.digitsOnly]
              : [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
          style: AppTextStyles.numericSmall.copyWith(color: color),
          decoration: InputDecoration(
            suffixText: suffix,
            suffixStyle: AppTextStyles.caption,
            filled: true,
            fillColor: color.withOpacity(0.1),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
          ),
        ),
      ],
    );
  }
}

/// Show the edit food log dialog
Future<void> showEditFoodLogDialog(
  BuildContext context, {
  required FoodLogEntry entry,
  required Function(FoodLogEntry) onSave,
  VoidCallback? onDelete,
}) {
  return showDialog(
    context: context,
    builder: (context) =>
        EditFoodLogDialog(entry: entry, onSave: onSave, onDelete: onDelete),
  );
}
