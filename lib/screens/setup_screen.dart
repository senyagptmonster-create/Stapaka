import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../logic/quiz_session.dart';
import '../models/difficulty.dart';
import '../models/quiz_mode.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key, this.initialCategoryId});

  /// Preselects a category when opened from the categories screen.
  final String? initialCategoryId;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  String? _categoryId; // null = every category
  QuizMode _mode = QuizMode.classic;
  Difficulty _difficulty = Difficulty.normal;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.initialCategoryId;
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final categories = scope.questions.categories;
    final pool = scope.questions.pool(
      categoryId: _categoryId,
      difficulty: _difficulty,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('New round')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  const SectionHeader('Category'),
                  _ChoiceWrap(
                    options: [
                      _Choice(label: 'All categories', selected: _categoryId == null,
                          onTap: () => setState(() => _categoryId = null)),
                      for (final category in categories)
                        _Choice(
                          label: category.name,
                          selected: _categoryId == category.id,
                          onTap: () =>
                              setState(() => _categoryId = category.id),
                        ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const SectionHeader('Mode'),
                  for (final mode in QuizMode.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _RadioCard(
                        title: mode.label,
                        subtitle: mode.description,
                        selected: _mode == mode,
                        onTap: () => setState(() => _mode = mode),
                      ),
                    ),
                  const SizedBox(height: 12),
                  const SectionHeader('Difficulty'),
                  for (final difficulty in Difficulty.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _RadioCard(
                        title: difficulty.label,
                        subtitle: difficulty.description,
                        selected: _difficulty == difficulty,
                        onTap: () => setState(() => _difficulty = difficulty),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    '${pool.length} question(s) in this pool.',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: FilledButton(
                onPressed: pool.isEmpty ? null : _start,
                child: Text('Start ${_mode.label}'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _start() {
    final scope = AppScope.of(context);
    final pool = scope.questions.pool(
      categoryId: _categoryId,
      difficulty: _difficulty,
    );
    if (pool.isEmpty) return;

    final label = _categoryId == null
        ? 'All categories'
        : (scope.questions.categoryById(_categoryId!)?.name ?? 'Category');

    final session = QuizSession(
      mode: _mode,
      difficulty: _difficulty,
      categoryLabel: label,
      categoryIds: pool.map((q) => q.categoryId).toSet(),
      pool: pool,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => QuizScreen(session: session)),
    );
  }
}

class _Choice {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
}

class _ChoiceWrap extends StatelessWidget {
  const _ChoiceWrap({required this.options});

  final List<_Choice> options;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          Material(
            color: option.selected
                ? AppColors.accent.withValues(alpha: 0.18)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              onTap: option.onTap,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: option.selected ? AppColors.accent : AppColors.line,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  option.label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: option.selected ? AppColors.accent : AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RadioCard extends StatelessWidget {
  const _RadioCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: selected ? AppColors.accent : AppColors.line,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? AppColors.accent : AppColors.inkSoft,
                size: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: AppColors.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
