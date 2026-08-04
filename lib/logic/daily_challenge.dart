import 'dart:math';

import '../models/progress.dart';
import '../models/question.dart';

/// Picks the same set of questions for everyone on a given local calendar day,
/// without any server involvement: the date itself is the seed.
class DailyChallenge {
  const DailyChallenge._();

  static const int questionCount = 10;

  static int seedFor(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  static String labelFor(DateTime date) => dayKey(date);

  static List<Question> pick(List<Question> pool, DateTime date) {
    if (pool.isEmpty) return const [];

    // Sort by id first so the selection does not depend on load order.
    final ordered = [...pool]..sort((a, b) => a.id.compareTo(b.id));
    final random = Random(seedFor(date));
    final take = questionCount < ordered.length ? questionCount : ordered.length;

    final picked = <Question>[];
    final used = <int>{};
    while (picked.length < take) {
      final index = random.nextInt(ordered.length);
      if (used.add(index)) picked.add(ordered[index]);
    }
    return picked;
  }
}
