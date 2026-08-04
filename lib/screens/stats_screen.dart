import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../logic/achievements.dart';
import '../models/difficulty.dart';
import '../models/progress.dart';
import '../models/quiz_mode.dart';
import '../widgets/common.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Statistics')),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: scope.progress,
          builder: (context, _) {
            final state = scope.progress.state;
            final top = state.topEntries;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: 'Rounds played',
                        value: '${state.leaderboard.length}',
                        icon: Icons.sports_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Answered',
                        value: '${state.totalAnswered}',
                        icon: Icons.quiz_outlined,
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
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: 'Current streak',
                        value: '${state.currentStreak} day(s)',
                        icon: Icons.local_fire_department_outlined,
                        tint: AppColors.negative,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Longest streak',
                        value: '${state.longestStreak} day(s)',
                        icon: Icons.timeline_outlined,
                        tint: AppColors.warning,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        label: 'Dailies done',
                        value: '${state.dailyCompletedDays.length}',
                        icon: Icons.event_available_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                const SectionHeader('Leaderboard'),
                if (top.isEmpty)
                  const _Placeholder(
                    text: 'Play a round to put your first score on the board.',
                  )
                else
                  for (var i = 0; i < top.length; i++)
                    _LeaderboardRow(rank: i + 1, entry: top[i]),
                const SizedBox(height: 26),
                SectionHeader(
                  'Achievements (${state.achievements.length}/${kAchievements.length})',
                ),
                for (final achievement in kAchievements)
                  _AchievementRow(
                    achievement: achievement,
                    unlockedAt: state.achievements[achievement.id],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, color: AppColors.inkSoft),
      ),
    );
  }
}

class _LeaderboardRow extends StatelessWidget {
  const _LeaderboardRow({required this.rank, required this.entry});

  final int rank;
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: rank <= 3 ? AppColors.warning : AppColors.inkSoft,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  entry.categoryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${entry.mode.label} · ${entry.difficulty.label} · '
                  '${entry.correct}/${entry.total} · ${dayKey(entry.playedAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${entry.score}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.positive,
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow({required this.achievement, required this.unlockedAt});

  final AchievementDef achievement;
  final DateTime? unlockedAt;

  @override
  Widget build(BuildContext context) {
    final unlocked = unlockedAt != null;
    final tint = unlocked ? AppColors.warning : AppColors.inkSoft;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked ? tint.withValues(alpha: 0.45) : AppColors.line,
        ),
      ),
      child: Row(
        children: [
          Icon(
            unlocked ? Icons.military_tech : Icons.lock_outline,
            color: tint,
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  achievement.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: unlocked ? AppColors.ink : AppColors.inkSoft,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  unlocked
                      ? 'Unlocked ${dayKey(unlockedAt!)}'
                      : achievement.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    color: AppColors.inkSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
