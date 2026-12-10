import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../models/recipe_step.dart';

class CookingModeScreen extends StatefulWidget {
  const CookingModeScreen({required this.recipe, super.key});

  final Recipe recipe;

  @override
  State<CookingModeScreen> createState() => _CookingModeScreenState();
}

class _CookingModeScreenState extends State<CookingModeScreen> {
  late final List<RecipeStep> _steps;
  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    _steps = [...widget.recipe.steps]
      ..sort((a, b) => a.stepNumber.compareTo(b.stepNumber));
  }

  void _goToStep(int index) {
    if (index < 0 || index >= _steps.length) return;
    setState(() => _currentStep = index);
  }

  void _finishCooking() {
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Selamat menikmati masakanmu!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasSteps = _steps.isNotEmpty;
    final step = hasSteps ? _steps[_currentStep] : null;
    final progress = hasSteps ? (_currentStep + 1) / _steps.length : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mode Memasak'),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              backgroundColor: colors.surfaceContainerHighest,
            ),
            Expanded(
              child: hasSteps
                  ? _buildStepContent(
                      step!,
                      colors,
                      textTheme,
                    )
                  : _buildEmptyState(colors, textTheme),
            ),
            if (hasSteps)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _currentStep == 0
                              ? null
                              : () => _goToStep(_currentStep - 1),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Sebelumnya'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _currentStep == _steps.length - 1
                              ? _finishCooking
                              : () => _goToStep(_currentStep + 1),
                          icon: Icon(
                            _currentStep == _steps.length - 1
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(
                            _currentStep == _steps.length - 1
                                ? 'Selesai'
                                : 'Selanjutnya',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!hasSteps)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Kembali ke resep'),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(
    RecipeStep step,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final displayNumber = step.stepNumber > 0 ? step.stepNumber : _currentStep + 1;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.recipe.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Langkah ${_currentStep + 1} dari ${_steps.length}',
                  style: textTheme.labelLarge?.copyWith(color: colors.primary),
                ),
              ),
              Text(
                '${(100 * (_currentStep + 1) / _steps.length).round()}%',
                style: textTheme.labelLarge?.copyWith(color: colors.primary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Container(
              key: ValueKey(_currentStep),
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: colors.primary,
                        foregroundColor: colors.onPrimary,
                        child: Text(
                          '$displayNumber',
                          style: textTheme.titleMedium?.copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(
                            step.title.isEmpty
                                ? 'Langkah $displayNumber'
                                : step.title,
                            style: textTheme.titleLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    step.instruction,
                    style: textTheme.bodyLarge?.copyWith(height: 1.6),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.secondaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline_rounded, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Ikuti langkah ini sampai selesai, lalu lanjut ke langkah berikutnya.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colors, TextTheme textTheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.format_list_numbered_rounded,
              size: 52,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Langkah memasak belum tersedia',
              textAlign: TextAlign.center,
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Kembali ke detail resep untuk melihat informasi lainnya.',
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
