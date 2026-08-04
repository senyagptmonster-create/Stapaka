import 'package:flutter_test/flutter_test.dart';
import 'package:stapaka/logic/daily_challenge.dart';
import 'package:stapaka/models/difficulty.dart';
import 'package:stapaka/models/progress.dart';
import 'package:stapaka/models/question.dart';
import 'package:stapaka/models/quiz_mode.dart';

List<Question> _pool(int count) => List.generate(
  count,
  (i) => SingleChoiceQuestion(
    id: 'q${i.toString().padLeft(3, '0')}',
    categoryId: 'test',
    difficulty: Difficulty.normal,
    prompt: 'Prompt $i',
    explanation: 'Because.',
    options: const ['A', 'B'],
    answerIndex: 0,
  ),
);

LeaderboardEntry _entry(int score, DateTime at) => LeaderboardEntry(
  mode: QuizMode.classic,
  difficulty: Difficulty.normal,
  categoryLabel: 'Test',
  score: score,
  correct: 5,
  total: 10,
  playedAt: at,
);

void main() {
  group('daily challenge', () {
    test('is stable for the same local day', () {
      final pool = _pool(60);
      final date = DateTime(2026, 8, 4);
      final first = DailyChallenge.pick(pool, date).map((q) => q.id).toList();
      final second = DailyChallenge.pick(pool, date).map((q) => q.id).toList();
      expect(first, second);
      expect(first, hasLength(DailyChallenge.questionCount));
    });

    test('changes from one day to the next', () {
      final pool = _pool(60);
      final a = DailyChallenge.pick(pool, DateTime(2026, 8, 4))
          .map((q) => q.id)
          .toList();
      final b = DailyChallenge.pick(pool, DateTime(2026, 8, 5))
          .map((q) => q.id)
          .toList();
      expect(a, isNot(b));
    });

    test('does not repeat a question within one day', () {
      final picked = DailyChallenge.pick(_pool(60), DateTime(2026, 8, 4));
      expect(picked.map((q) => q.id).toSet(), hasLength(picked.length));
    });

    test('copes with a pool smaller than the daily size', () {
      final picked = DailyChallenge.pick(_pool(3), DateTime(2026, 8, 4));
      expect(picked, hasLength(3));
    });

    test('an empty pool yields nothing rather than throwing', () {
      expect(DailyChallenge.pick(const [], DateTime(2026, 8, 4)), isEmpty);
    });
  });

  group('progress', () {
    test('survives a round trip through JSON', () {
      final state = ProgressState(
        achievements: {'first_round': DateTime(2026, 8, 1)},
        leaderboard: [_entry(500, DateTime(2026, 8, 2))],
        bookmarks: {'q001'},
        mistakes: {'q002'},
        categoriesPlayed: {'rules'},
        dailyCompletedDays: {'2026-08-02'},
        currentStreak: 3,
        longestStreak: 5,
        lastPlayedDay: '2026-08-02',
        totalAnswered: 40,
        totalCorrect: 30,
        updatedAt: DateTime(2026, 8, 2, 12),
      );

      final restored = ProgressState.fromJson(state.toJson());

      expect(restored.bestScore, 500);
      expect(restored.bookmarks, {'q001'});
      expect(restored.mistakes, {'q002'});
      expect(restored.currentStreak, 3);
      expect(restored.longestStreak, 5);
      expect(restored.totalCorrect, 30);
      expect(restored.achievements.keys, contains('first_round'));
    });

    test('merge unions collections and keeps the longest streak', () {
      final local = ProgressState(
        leaderboard: [_entry(300, DateTime(2026, 8, 1))],
        bookmarks: {'a'},
        longestStreak: 4,
        currentStreak: 2,
        updatedAt: DateTime(2026, 8, 1),
      );
      final incoming = ProgressState(
        leaderboard: [_entry(700, DateTime(2026, 8, 3))],
        bookmarks: {'b'},
        longestStreak: 9,
        currentStreak: 6,
        updatedAt: DateTime(2026, 8, 3),
      );

      local.mergeFrom(incoming);

      expect(local.leaderboard, hasLength(2));
      expect(local.bestScore, 700);
      expect(local.bookmarks, {'a', 'b'});
      expect(local.longestStreak, 9);
      expect(local.currentStreak, 6, reason: 'newer snapshot wins scalars');
    });

    test('merging the same export twice adds nothing the second time', () {
      final local = ProgressState(
        leaderboard: [_entry(300, DateTime(2026, 8, 1))],
      );
      final incoming = ProgressState(
        leaderboard: [_entry(700, DateTime(2026, 8, 3))],
      );

      local.mergeFrom(incoming);
      local.mergeFrom(incoming);

      expect(local.leaderboard, hasLength(2));
    });

    test('an older snapshot does not roll back the current streak', () {
      final local = ProgressState(
        currentStreak: 6,
        updatedAt: DateTime(2026, 8, 5),
      );
      final incoming = ProgressState(
        currentStreak: 1,
        updatedAt: DateTime(2026, 8, 1),
      );

      local.mergeFrom(incoming);

      expect(local.currentStreak, 6);
    });

    test('dayKey uses the local calendar date', () {
      expect(dayKey(DateTime(2026, 8, 4, 23, 59)), '2026-08-04');
      expect(dayKey(DateTime(2026, 12, 1)), '2026-12-01');
    });
  });
}
