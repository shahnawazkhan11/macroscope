import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/text_styles.dart';
import '../../../core/services/hive_service.dart';
import '../providers/daily_progress_provider.dart';

/// Screen to create custom recipes or view/log existing ones
class CustomRecipeScreen extends ConsumerStatefulWidget {
  const CustomRecipeScreen({super.key});

  @override
  ConsumerState<CustomRecipeScreen> createState() => _CustomRecipeScreenState();
}

class _CustomRecipeScreenState extends ConsumerState<CustomRecipeScreen> {
  bool _isCreating = false;
  List<Map<String, dynamic>> _recipes = [];

  @override
  void initState() {
    super.initState();
    _loadRecipes();
  }

  void _loadRecipes() {
    final recipes = HiveService.getAllRecipes();
    setState(() {
      _recipes = recipes.map((r) => Map<String, dynamic>.from(r)).toList();
      // Sort by name
      _recipes.sort(
        (a, b) => (a['name'] as String).compareTo(b['name'] as String),
      );
    });
  }

  Future<void> _logRecipe(Map<String, dynamic> recipe) async {
    // Log the recipe as a food entry - use correct field names for FoodLogEntry
    await HiveService.addLog({
      'name': recipe['name'] ?? 'Unknown Recipe',
      'calories': (recipe['calories'] as num?)?.toInt() ?? 0,
      'protein': (recipe['protein'] as num?)?.toDouble() ?? 0.0,
      'carbs': (recipe['carbs'] as num?)?.toDouble() ?? 0.0,
      'fat': (recipe['fat'] as num?)?.toDouble() ?? 0.0,
      'quantity': 1,
      'unit': 'serving',
      'source': 'custom_recipe',
    });

    ref.read(dailyProgressProvider.notifier).refresh();

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${recipe['name']} logged!'),
          backgroundColor: AppColors.safe,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  Future<void> _editRecipe(Map<String, dynamic> recipe) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _EditRecipeDialog(recipe: recipe),
    );

    if (result != null) {
      await HiveService.saveRecipe(result);
      _loadRecipes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${result['name']}" updated!'),
            backgroundColor: AppColors.safe,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteRecipe(Map<String, dynamic> recipe) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Recipe?', style: AppTextStyles.h3),
        content: Text(
          'Are you sure you want to delete "${recipe['name']}"?',
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: AppTextStyles.labelMedium),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Delete',
              style: AppTextStyles.labelMedium.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await HiveService.deleteRecipe(recipe['id']);
      _loadRecipes();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isCreating ? 'Create Recipe' : 'Custom Recipes',
          style: AppTextStyles.h3,
        ),
        actions: [
          if (!_isCreating)
            IconButton(
              icon: const Icon(Icons.add, color: AppColors.primary),
              onPressed: () => setState(() => _isCreating = true),
            ),
        ],
      ),
      body: _isCreating
          ? _CreateRecipeForm(
              onCancel: () => setState(() => _isCreating = false),
              onSaved: () {
                setState(() => _isCreating = false);
                _loadRecipes();
              },
            )
          : _recipes.isEmpty
          ? _buildEmptyState()
          : _buildRecipesList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🍳', style: TextStyle(fontSize: 64))
              .animate()
              .fadeIn(duration: 400.ms)
              .scale(
                begin: const Offset(0.5, 0.5),
                end: const Offset(1, 1),
                duration: 400.ms,
              ),
          const SizedBox(height: 16),
          Text('No Custom Recipes Yet', style: AppTextStyles.h3),
          const SizedBox(height: 8),
          Text(
            'Create recipes for your unique meals\nlike "Rice Pizza" or "Protein Shake"',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => setState(() => _isCreating = true),
            icon: const Icon(Icons.add, size: 20),
            label: const Text('Create First Recipe'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.background,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipesList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _recipes.length,
      itemBuilder: (context, index) {
        final recipe = _recipes[index];
        return _RecipeCard(
              recipe: recipe,
              onTap: () => _logRecipe(recipe),
              onEdit: () => _editRecipe(recipe),
              onDelete: () => _deleteRecipe(recipe),
            )
            .animate(delay: (50 * index).ms)
            .fadeIn(duration: 300.ms)
            .slideX(begin: 0.1, end: 0);
      },
    );
  }
}

/// Recipe card widget
class _RecipeCard extends StatelessWidget {
  final Map<String, dynamic> recipe;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RecipeCard({
    required this.recipe,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final source = recipe['source'] as String? ?? 'manual';
    final isScanned = source == 'scanned';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isScanned
                        ? AppColors.primary.withOpacity(0.15)
                        : AppColors.proteinRing.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isScanned ? Icons.qr_code_scanner : Icons.restaurant_menu,
                    color: isScanned
                        ? AppColors.primary
                        : AppColors.proteinRing,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),

                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        recipe['name'] ?? 'Unknown',
                        style: AppTextStyles.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _buildMacroChip(
                            '${recipe['calories']}',
                            'kcal',
                            AppColors.caloriesRing,
                          ),
                          const SizedBox(width: 8),
                          _buildMacroChip(
                            '${(recipe['protein'] as num).toInt()}g',
                            'P',
                            AppColors.proteinRing,
                          ),
                          const SizedBox(width: 8),
                          _buildMacroChip(
                            '${(recipe['carbs'] as num).toInt()}g',
                            'C',
                            AppColors.safe,
                          ),
                          const SizedBox(width: 8),
                          _buildMacroChip(
                            '${(recipe['fat'] as num).toInt()}g',
                            'F',
                            AppColors.warning,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Edit button
                IconButton(
                  icon: const Icon(
                    Icons.edit_outlined,
                    color: AppColors.textHint,
                    size: 20,
                  ),
                  onPressed: onEdit,
                  tooltip: 'Edit recipe',
                ),

                // Delete button
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.textHint,
                    size: 20,
                  ),
                  onPressed: onDelete,
                  tooltip: 'Delete recipe',
                ),

                // Log indicator
                const Icon(
                  Icons.add_circle,
                  color: AppColors.primary,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMacroChip(String value, String label, Color color) {
    return Text(
      '$value $label',
      style: AppTextStyles.caption.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

/// Create recipe form
class _CreateRecipeForm extends StatefulWidget {
  final VoidCallback onCancel;
  final VoidCallback onSaved;

  const _CreateRecipeForm({required this.onCancel, required this.onSaved});

  @override
  State<_CreateRecipeForm> createState() => _CreateRecipeFormState();
}

class _CreateRecipeFormState extends State<_CreateRecipeForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  Future<void> _saveRecipe() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      await HiveService.saveRecipe({
        'name': _nameController.text.trim(),
        'calories': int.parse(_caloriesController.text),
        'protein': double.parse(_proteinController.text),
        'carbs': double.parse(_carbsController.text),
        'fat': double.parse(_fatController.text),
        'source': 'manual',
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Recipe "${_nameController.text}" saved!'),
            backgroundColor: AppColors.safe,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
        widget.onSaved();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save recipe: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Name field
            _buildTextField(
              controller: _nameController,
              label: 'Recipe Name',
              hint: 'e.g., Rice Pizza, Protein Shake',
              icon: Icons.restaurant_menu,
              iconColor: AppColors.primary,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Please enter a name';
                if (HiveService.recipeExists(v.trim()))
                  return 'Recipe already exists';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Calories field
            _buildTextField(
              controller: _caloriesController,
              label: 'Calories',
              hint: 'e.g., 500',
              suffix: 'kcal',
              icon: Icons.local_fire_department,
              iconColor: AppColors.caloriesRing,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (v) {
                if (v == null || v.isEmpty) return 'Required';
                final val = int.tryParse(v);
                if (val == null || val < 0) return 'Invalid';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Macros row
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    controller: _proteinController,
                    label: 'Protein',
                    hint: '25',
                    suffix: 'g',
                    icon: Icons.fitness_center,
                    iconColor: AppColors.proteinRing,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Required';
                      if (double.tryParse(v) == null) return 'Invalid';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    controller: _carbsController,
                    label: 'Carbs',
                    hint: '50',
                    suffix: 'g',
                    icon: Icons.grain,
                    iconColor: AppColors.safe,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Required';
                      if (double.tryParse(v) == null) return 'Invalid';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    controller: _fatController,
                    label: 'Fat',
                    hint: '20',
                    suffix: 'g',
                    icon: Icons.water_drop,
                    iconColor: AppColors.warning,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                    ],
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Required';
                      if (double.tryParse(v) == null) return 'Invalid';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: widget.onCancel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: AppColors.glassBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Cancel', style: AppTextStyles.labelLarge),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveRecipe,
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
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.background,
                              ),
                            ),
                          )
                        : Text(
                            'Save Recipe',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: AppColors.background,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    String? suffix,
    required IconData icon,
    required Color iconColor,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: AppTextStyles.bodyLarge,
          validator: validator,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textHint,
            ),
            prefixIcon: Icon(icon, color: iconColor, size: 20),
            suffixText: suffix,
            suffixStyle: AppTextStyles.labelMedium.copyWith(
              color: AppColors.textSecondary,
            ),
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
              borderSide: BorderSide(color: AppColors.primary),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: AppColors.error),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}

/// Edit recipe dialog
class _EditRecipeDialog extends StatefulWidget {
  final Map<String, dynamic> recipe;

  const _EditRecipeDialog({required this.recipe});

  @override
  State<_EditRecipeDialog> createState() => _EditRecipeDialogState();
}

class _EditRecipeDialogState extends State<_EditRecipeDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _caloriesController;
  late TextEditingController _proteinController;
  late TextEditingController _carbsController;
  late TextEditingController _fatController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.recipe['name'] ?? '');
    _caloriesController = TextEditingController(
      text: '${widget.recipe['calories'] ?? 0}',
    );
    _proteinController = TextEditingController(
      text: '${(widget.recipe['protein'] as num?)?.toStringAsFixed(1) ?? '0'}',
    );
    _carbsController = TextEditingController(
      text: '${(widget.recipe['carbs'] as num?)?.toStringAsFixed(1) ?? '0'}',
    );
    _fatController = TextEditingController(
      text: '${(widget.recipe['fat'] as num?)?.toStringAsFixed(1) ?? '0'}',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final updatedRecipe = {
      'id': widget.recipe['id'],
      'name': _nameController.text.trim(),
      'calories': int.parse(_caloriesController.text),
      'protein': double.parse(_proteinController.text),
      'carbs': double.parse(_carbsController.text),
      'fat': double.parse(_fatController.text),
      'source': widget.recipe['source'] ?? 'manual',
      'created_at': widget.recipe['created_at'],
    };

    Navigator.pop(context, updatedRecipe);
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
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Edit Recipe', style: AppTextStyles.h3),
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
                    const SizedBox(height: 20),

                    // Name field
                    _buildField(
                      controller: _nameController,
                      label: 'Recipe Name',
                      icon: Icons.restaurant_menu,
                      iconColor: AppColors.primary,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty)
                          return 'Please enter a name';
                        // Allow same name if it's the same recipe
                        final existingRecipe = HiveService.getRecipeByName(
                          v.trim(),
                        );
                        if (existingRecipe != null &&
                            existingRecipe['id'] != widget.recipe['id']) {
                          return 'Recipe already exists';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Calories
                    _buildField(
                      controller: _caloriesController,
                      label: 'Calories',
                      suffix: 'kcal',
                      icon: Icons.local_fire_department,
                      iconColor: AppColors.caloriesRing,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (int.tryParse(v) == null) return 'Invalid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Macros row
                    Row(
                      children: [
                        Expanded(
                          child: _buildField(
                            controller: _proteinController,
                            label: 'Protein',
                            suffix: 'g',
                            icon: Icons.fitness_center,
                            iconColor: AppColors.proteinRing,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[\d.]'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              if (double.tryParse(v) == null) return 'Invalid';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildField(
                            controller: _carbsController,
                            label: 'Carbs',
                            suffix: 'g',
                            icon: Icons.grain,
                            iconColor: AppColors.safe,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[\d.]'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              if (double.tryParse(v) == null) return 'Invalid';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildField(
                            controller: _fatController,
                            label: 'Fat',
                            suffix: 'g',
                            icon: Icons.water_drop,
                            iconColor: AppColors.warning,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[\d.]'),
                              ),
                            ],
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              if (double.tryParse(v) == null) return 'Invalid';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(
                                color: AppColors.glassBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: AppTextStyles.labelMedium,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _save,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.background,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Save Changes',
                              style: AppTextStyles.labelLarge.copyWith(
                                color: AppColors.background,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    String? suffix,
    required IconData icon,
    required Color iconColor,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          style: AppTextStyles.bodyMedium,
          validator: validator,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: iconColor, size: 18),
            suffixText: suffix,
            suffixStyle: AppTextStyles.caption,
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.glassBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.glassBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.primary),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppColors.error),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 10,
            ),
            isDense: true,
          ),
        ),
      ],
    );
  }
}
