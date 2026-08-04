import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../models/quiz_category.dart';
import '../widgets/common.dart';
import 'setup_screen.dart';

/// Browsable overview of everything the player can be asked about.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: scope.questions,
          builder: (context, _) {
            final categories = scope.questions.categories;

            if (categories.isEmpty) {
              return const EmptyState(
                icon: Icons.inbox_outlined,
                title: 'No categories',
                message: 'Import a question pack to get started.',
              );
            }

            final total = scope.questions.allQuestions.length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: 'Packs',
                        value: '${categories.length}',
                        icon: Icons.folder_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Questions',
                        value: '$total',
                        icon: Icons.help_outline,
                        tint: AppColors.positive,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Formats',
                        value: '${QuestionType.values.length}',
                        icon: Icons.dashboard_customize_outlined,
                        tint: AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader('Browse'),
                for (final category in categories)
                  _CategoryCard(
                    category: category,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            SetupScreen(initialCategoryId: category.id),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});

  final QuizCategory category;
  final VoidCallback onTap;

  int _countOf(Difficulty difficulty) =>
      category.questions.where((q) => q.difficulty == difficulty).length;

  @override
  Widget build(BuildContext context) {
    final easy = _countOf(Difficulty.easy);
    final normal = _countOf(Difficulty.normal);
    final hard = _countOf(Difficulty.hard);
    final total = category.questions.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (category.isCustom)
                      const Pill('Imported', color: AppColors.positive),
                    const SizedBox(width: 8),
                    Text(
                      '$total',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
                if (category.tagline.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    category.tagline,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _DifficultyBar(easy: easy, normal: normal, hard: hard),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Pill('Easy $easy', color: AppColors.positive),
                    Pill('Normal $normal', color: AppColors.accent),
                    Pill('Hard $hard', color: AppColors.negative),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DifficultyBar extends StatelessWidget {
  const _DifficultyBar({
    required this.easy,
    required this.normal,
    required this.hard,
  });

  final int easy;
  final int normal;
  final int hard;

  @override
  Widget build(BuildContext context) {
    final total = easy + normal + hard;
    if (total == 0) return const SizedBox.shrink();

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            if (easy > 0)
              Expanded(flex: easy, child: const ColoredBox(color: AppColors.positive)),
            if (normal > 0)
              Expanded(flex: normal, child: const ColoredBox(color: AppColors.accent)),
            if (hard > 0)
              Expanded(flex: hard, child: const ColoredBox(color: AppColors.negative)),
          ],
        ),
      ),
    );
  }
}
