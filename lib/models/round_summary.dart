import 'difficulty.dart';
import 'question.dart';
import 'quiz_mode.dart';

/// One graded question, kept so the result and review screens can explain
/// exactly what happened.
class AnsweredItem {
  const AnsweredItem({
    required this.question,
    required this.givenAnswer,
    required this.correct,
    required this.timedOut,
  });

  final Question question;
  final Object? givenAnswer;
  final bool correct;
  final bool timedOut;
}

/// Everything a finished round needs to report to storage.
class RoundSummary {
  const RoundSummary({
    required this.mode,
    required this.difficulty,
    required this.categoryLabel,
    required this.categoryIds,
    required this.score,
    required this.items,
    required this.isDaily,
    required this.bestStreak,
  });

  final QuizMode mode;
  final Difficulty difficulty;
  final String categoryLabel;
  final Set<String> categoryIds;
  final int score;
  final List<AnsweredItem> items;
  final bool isDaily;
  final int bestStreak;

  int get total => items.length;
  int get correct => items.where((i) => i.correct).length;
  double get accuracy => total == 0 ? 0 : correct / total;
  bool get isPerfect => total > 0 && correct == total;

  List<AnsweredItem> get mistakes =>
      items.where((i) => !i.correct).toList(growable: false);
}
