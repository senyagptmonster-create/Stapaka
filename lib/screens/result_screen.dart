import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../logic/achievements.dart';
import '../logic/quiz_session.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../models/quiz_mode.dart';
import '../models/round_summary.dart';
import '../widgets/answer_review_card.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.summary,
    required this.unlocked,
  });

  final RoundSummary summary;
  final List<AchievementDef> unlocked;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final mistakes = summary.mistakes;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome(context);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Round complete'),
          actions: [
            IconButton(
              onPressed: () => _goHome(context),
              icon: const Icon(Icons.home_outlined),
              tooltip: 'Home',
            ),
          ],
        ),
        body: SafeArea(
          child: AnimatedBuilder(
            animation: scope.progress,
            builder: (context, _) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _ScoreCard(summary: summary),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'Correct',
                          value: '${summary.correct}/${summary.total}',
                          icon: Icons.check_circle_outline,
                          tint: AppColors.positive,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          label: 'Accuracy',
                          value: '${(summary.accuracy * 100).round()}%',
                          icon: Icons.track_changes_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: StatTile(
                          label: 'Best streak',
                          value: '${summary.bestStreak}',
                          icon: Icons.local_fire_department_outlined,
                          tint: AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                  if (unlocked.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionHeader('New achievements'),
                    for (final achievement in unlocked)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ActionCard(
                          title: achievement.title,
                          subtitle: achievement.description,
                          icon: Icons.military_tech_outlined,
                          tint: AppColors.warning,
                          trailing: const SizedBox.shrink(),
                          onTap: () {},
                        ),
                      ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => _rematch(context),
                    child: const Text('Play again'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => _goHome(context),
                    child: const Text('Back to home'),
                  ),
                  const SizedBox(height: 24),
                  if (mistakes.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.positive.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppColors.positive.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.verified_outlined,
                              color: AppColors.positive),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'No mistakes in this round. Nothing to review.',
                              style: TextStyle(
                                fontSize: 14.5,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    SectionHeader('Review (${mistakes.length})'),
                    for (final item in mistakes)
                      AnswerReviewCard(
                        question: item.question,
                        givenAnswer: item.givenAnswer,
                        correct: item.correct,
                        timedOut: item.timedOut,
                        bookmarked: scope.progress.isBookmarked(
                          item.question.id,
                        ),
                        onToggleBookmark: () => scope.progress.toggleBookmark(
                          item.question.id,
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _rematch(BuildContext context) {
    final scope = AppScope.of(context);

    final pool = <Question>[];
    for (final id in summary.categoryIds) {
      final category = scope.questions.categoryById(id);
      if (category != null) pool.addAll(category.questions);
    }

    final filtered = pool
        .where((q) => q.difficulty == summary.difficulty)
        .toList();
    final finalPool = filtered.length >= 5 ? filtered : pool;

    if (finalPool.isEmpty) {
      _goHome(context);
      return;
    }

    final session = QuizSession(
      mode: summary.mode,
      difficulty: summary.difficulty,
      categoryLabel: summary.categoryLabel,
      categoryIds: summary.categoryIds,
      pool: finalPool,
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => QuizScreen(session: session)),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  const _ScoreCard({required this.summary});

  final RoundSummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: [
          Text(
            summary.categoryLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${summary.score}',
              style: const TextStyle(
                fontSize: 56,
                height: 1,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'POINTS',
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              fontWeight: FontWeight.w700,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill(summary.mode.label, color: AppColors.accent),
              Pill(summary.difficulty.label),
              if (summary.isDaily)
                const Pill('Daily', color: AppColors.warning),
              if (summary.isPerfect)
                const Pill('Perfect', color: AppColors.positive),
            ],
          ),
        ],
      ),
    );
  }
}
