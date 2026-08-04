import '../models/difficulty.dart';
import '../models/progress.dart';
import '../models/quiz_mode.dart';
import '../models/round_summary.dart';

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.test,
  });

  final String id;
  final String title;
  final String description;

  /// Evaluated after a round has been folded into [ProgressState]. The round
  /// is `null` when achievements are re-checked outside of play.
  final bool Function(ProgressState state, RoundSummary? round) test;
}

const List<AchievementDef> kAchievements = [
  AchievementDef(
    id: 'first_round',
    title: 'First Whistle',
    description: 'Finish your first round.',
    test: _firstRound,
  ),
  AchievementDef(
    id: 'perfect_classic',
    title: 'Clean Sheet',
    description: 'Finish a Classic round with every answer correct.',
    test: _perfectClassic,
  ),
  AchievementDef(
    id: 'blitz_15',
    title: 'Quick Thinker',
    description: 'Get 15 correct answers in a single Blitz round.',
    test: _blitzFifteen,
  ),
  AchievementDef(
    id: 'survivor_15',
    title: 'Last One Standing',
    description: 'Reach 15 correct answers in Survival.',
    test: _survivorFifteen,
  ),
  AchievementDef(
    id: 'marathon_done',
    title: 'Distance Runner',
    description: 'Complete a full Marathon round.',
    test: _marathonDone,
  ),
  AchievementDef(
    id: 'streak_7',
    title: 'Seven Days',
    description: 'Play on seven consecutive days.',
    test: _sevenDayStreak,
  ),
  AchievementDef(
    id: 'century',
    title: 'Century',
    description: 'Answer 100 questions correctly in total.',
    test: _century,
  ),
  AchievementDef(
    id: 'all_categories',
    title: 'Well Rounded',
    description: 'Play a round in every bundled category.',
    test: _allCategories,
  ),
  AchievementDef(
    id: 'hard_ninety',
    title: 'Hard Yards',
    description: 'Score 90% or better on Hard difficulty.',
    test: _hardNinety,
  ),
  AchievementDef(
    id: 'daily_five',
    title: 'Regular',
    description: 'Complete five daily challenges.',
    test: _dailyFive,
  ),
];

bool _firstRound(ProgressState state, RoundSummary? round) =>
    state.leaderboard.isNotEmpty;

bool _perfectClassic(ProgressState state, RoundSummary? round) =>
    round != null && round.mode == QuizMode.classic && round.isPerfect;

bool _blitzFifteen(ProgressState state, RoundSummary? round) =>
    round != null && round.mode == QuizMode.blitz && round.correct >= 15;

bool _survivorFifteen(ProgressState state, RoundSummary? round) =>
    round != null && round.mode == QuizMode.survival && round.correct >= 15;

bool _marathonDone(ProgressState state, RoundSummary? round) =>
    round != null && round.mode == QuizMode.marathon && round.total >= 100;

bool _sevenDayStreak(ProgressState state, RoundSummary? round) =>
    state.longestStreak >= 7;

bool _century(ProgressState state, RoundSummary? round) =>
    state.totalCorrect >= 100;

bool _allCategories(ProgressState state, RoundSummary? round) =>
    const {'athletics', 'tennis', 'motorsport', 'cycling'}
        .every(state.categoriesPlayed.contains);

bool _hardNinety(ProgressState state, RoundSummary? round) =>
    round != null &&
    round.difficulty == Difficulty.hard &&
    round.total >= 10 &&
    round.accuracy >= 0.9;

bool _dailyFive(ProgressState state, RoundSummary? round) =>
    state.dailyCompletedDays.length >= 5;

/// Returns the achievements that just became true and were not unlocked yet.
List<AchievementDef> newlyUnlocked(ProgressState state, RoundSummary? round) {
  return kAchievements
      .where((a) => !state.achievements.containsKey(a.id) && a.test(state, round))
      .toList(growable: false);
}

AchievementDef? achievementById(String id) {
  for (final achievement in kAchievements) {
    if (achievement.id == id) return achievement;
  }
  return null;
}
