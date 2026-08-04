import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../logic/daily_challenge.dart';
import '../logic/quiz_session.dart';
import '../models/quiz_mode.dart';
import '../models/difficulty.dart';
import '../widgets/app_icon.dart';
import '../widgets/common.dart';
import 'categories_screen.dart';
import 'data_screen.dart';
import 'quiz_screen.dart';
import 'review_screen.dart';
import 'setup_screen.dart';
import 'stats_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final questions = scope.questions;
    final progress = scope.progress;

    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([questions, progress]),
          builder: (context, _) {
            if (!questions.hasQuestions) {
              return EmptyState(
                icon: Icons.inbox_outlined,
                title: 'No questions available',
                message:
                    questions.loadError ??
                    'The question packs could not be read. You can import a pack '
                        'to get started.',
                action: FilledButton(
                  onPressed: () => _open(context, const DataScreen()),
                  child: const Text('Open packs & data'),
                ),
              );
            }

            final state = progress.state;
            final dailyDone = progress.dailyDoneToday;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                const _Header(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: 'Best score',
                        value: '${state.bestScore}',
                        icon: Icons.emoji_events_outlined,
                        tint: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Day streak',
                        value: '${state.currentStreak}',
                        icon: Icons.local_fire_department_outlined,
                        tint: AppColors.negative,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Accuracy',
                        value: state.totalAnswered == 0
                            ? '—'
                            : '${(state.accuracy * 100).round()}%',
                        icon: Icons.track_changes_outlined,
                        tint: AppColors.positive,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const SectionHeader('Play'),
                ActionCard(
                  title: 'Start a round',
                  subtitle: 'Choose a category, mode and difficulty',
                  icon: Icons.play_arrow_rounded,
                  onTap: () => _open(context, const SetupScreen()),
                ),
                const SizedBox(height: 10),
                ActionCard(
                  title: 'Daily challenge',
                  subtitle: dailyDone
                      ? 'Completed today — play again any time'
                      : '${DailyChallenge.questionCount} questions, same for the whole day',
                  icon: dailyDone
                      ? Icons.event_available_outlined
                      : Icons.today_outlined,
                  tint: dailyDone ? AppColors.positive : AppColors.accent,
                  onTap: () => _startDaily(context),
                  trailing: dailyDone
                      ? const Pill('Done', color: AppColors.positive)
                      : null,
                ),
                const SizedBox(height: 10),
                ActionCard(
                  title: 'Browse categories',
                  subtitle:
                      '${questions.categories.length} packs · '
                      '${questions.allQuestions.length} questions',
                  icon: Icons.grid_view_outlined,
                  tint: AppColors.positive,
                  onTap: () => _open(context, const CategoriesScreen()),
                ),
                const SizedBox(height: 24),
                const SectionHeader('Your progress'),
                ActionCard(
                  title: 'Review mistakes',
                  subtitle: state.mistakes.isEmpty
                      ? 'Nothing to review — well played'
                      : '${state.mistakes.length} question(s) to revisit',
                  icon: Icons.rule_outlined,
                  tint: AppColors.negative,
                  onTap: () => _open(
                    context,
                    const ReviewScreen(source: ReviewSource.mistakes),
                  ),
                ),
                const SizedBox(height: 10),
                ActionCard(
                  title: 'Bookmarks',
                  subtitle: state.bookmarks.isEmpty
                      ? 'Bookmark questions to find them here'
                      : '${state.bookmarks.length} saved question(s)',
                  icon: Icons.bookmark_border,
                  onTap: () => _open(
                    context,
                    const ReviewScreen(source: ReviewSource.bookmarks),
                  ),
                ),
                const SizedBox(height: 10),
                ActionCard(
                  title: 'Statistics',
                  subtitle: 'Leaderboard, streaks and achievements',
                  icon: Icons.insights_outlined,
                  tint: AppColors.positive,
                  onTap: () => _open(context, const StatsScreen()),
                ),
                const SizedBox(height: 10),
                ActionCard(
                  title: 'Packs & data',
                  subtitle: 'Import or export question packs and progress',
                  icon: Icons.folder_open_outlined,
                  tint: AppColors.warning,
                  onTap: () => _open(context, const DataScreen()),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _startDaily(BuildContext context) {
    final scope = AppScope.of(context);
    final pool = scope.questions.allQuestions;
    final picked = DailyChallenge.pick(pool, DateTime.now());

    if (picked.isEmpty) return;

    final session = QuizSession(
      mode: QuizMode.classic,
      difficulty: Difficulty.normal,
      categoryLabel: 'Daily challenge',
      categoryIds: picked.map((q) => q.categoryId).toSet(),
      pool: picked,
      fixedQueue: picked,
      isDaily: true,
      seed: DailyChallenge.seedFor(DateTime.now()),
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuizScreen(session: session)),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AppIcon(size: 48, radius: 14),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Stapaka',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  color: AppColors.ink,
                ),
              ),
              Text(
                'Athletics, tennis, motorsport and cycling',
                style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
