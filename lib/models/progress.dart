import 'difficulty.dart';
import 'quiz_mode.dart';

/// Local-date key, e.g. `2026-08-04`. Streaks and the daily challenge are
/// keyed on the device's own calendar day, never on UTC.
String dayKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? _parseDate(Object? raw) {
  if (raw is String) return DateTime.tryParse(raw);
  return null;
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.mode,
    required this.difficulty,
    required this.categoryLabel,
    required this.score,
    required this.correct,
    required this.total,
    required this.playedAt,
  });

  final QuizMode mode;
  final Difficulty difficulty;
  final String categoryLabel;
  final int score;
  final int correct;
  final int total;
  final DateTime playedAt;

  double get accuracy => total == 0 ? 0 : correct / total;

  /// Identity used when merging two devices' histories.
  String get fingerprint =>
      '${mode.id}|${difficulty.id}|$categoryLabel|$score|$correct|$total|'
      '${playedAt.toIso8601String()}';

  Map<String, dynamic> toJson() => {
    'mode': mode.id,
    'difficulty': difficulty.id,
    'category': categoryLabel,
    'score': score,
    'correct': correct,
    'total': total,
    'playedAt': playedAt.toIso8601String(),
  };

  static LeaderboardEntry? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final playedAt = _parseDate(raw['playedAt']);
    final score = raw['score'];
    if (playedAt == null || score is! int) return null;
    return LeaderboardEntry(
      mode: quizModeFromId(raw['mode'] as String?),
      difficulty: difficultyFromId(raw['difficulty'] as String?),
      categoryLabel: (raw['category'] as String?) ?? 'All categories',
      score: score,
      correct: (raw['correct'] as int?) ?? 0,
      total: (raw['total'] as int?) ?? 0,
      playedAt: playedAt,
    );
  }
}

class ProgressState {
  ProgressState({
    Map<String, DateTime>? achievements,
    List<LeaderboardEntry>? leaderboard,
    Set<String>? bookmarks,
    Set<String>? mistakes,
    Set<String>? categoriesPlayed,
    Set<String>? dailyCompletedDays,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastPlayedDay,
    this.totalAnswered = 0,
    this.totalCorrect = 0,
    DateTime? updatedAt,
  }) : achievements = achievements ?? {},
       leaderboard = leaderboard ?? [],
       bookmarks = bookmarks ?? {},
       mistakes = mistakes ?? {},
       categoriesPlayed = categoriesPlayed ?? {},
       dailyCompletedDays = dailyCompletedDays ?? {},
       updatedAt = updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);

  final Map<String, DateTime> achievements;
  final List<LeaderboardEntry> leaderboard;
  final Set<String> bookmarks;
  final Set<String> mistakes;
  final Set<String> categoriesPlayed;
  final Set<String> dailyCompletedDays;

  int currentStreak;
  int longestStreak;
  String? lastPlayedDay;
  int totalAnswered;
  int totalCorrect;
  DateTime updatedAt;

  double get accuracy => totalAnswered == 0 ? 0 : totalCorrect / totalAnswered;

  int get bestScore => leaderboard.isEmpty
      ? 0
      : leaderboard.map((e) => e.score).reduce((a, b) => a > b ? a : b);

  List<LeaderboardEntry> get topEntries {
    final sorted = [...leaderboard]..sort((a, b) => b.score.compareTo(a.score));
    return sorted.take(20).toList();
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'achievements': achievements.map((k, v) => MapEntry(k, v.toIso8601String())),
    'leaderboard': leaderboard.map((e) => e.toJson()).toList(),
    'bookmarks': bookmarks.toList(),
    'mistakes': mistakes.toList(),
    'categoriesPlayed': categoriesPlayed.toList(),
    'dailyCompletedDays': dailyCompletedDays.toList(),
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lastPlayedDay': lastPlayedDay,
    'totalAnswered': totalAnswered,
    'totalCorrect': totalCorrect,
    'updatedAt': updatedAt.toIso8601String(),
  };

  static ProgressState fromJson(Map<String, dynamic> json) {
    final achievements = <String, DateTime>{};
    final rawAchievements = json['achievements'];
    if (rawAchievements is Map) {
      rawAchievements.forEach((key, value) {
        final date = _parseDate(value);
        if (key is String && date != null) achievements[key] = date;
      });
    }

    final leaderboard = <LeaderboardEntry>[];
    final rawLeaderboard = json['leaderboard'];
    if (rawLeaderboard is List) {
      for (final raw in rawLeaderboard) {
        final entry = LeaderboardEntry.tryParse(raw);
        if (entry != null) leaderboard.add(entry);
      }
    }

    Set<String> stringSet(Object? raw) {
      if (raw is! List) return <String>{};
      return raw.whereType<String>().toSet();
    }

    return ProgressState(
      achievements: achievements,
      leaderboard: leaderboard,
      bookmarks: stringSet(json['bookmarks']),
      mistakes: stringSet(json['mistakes']),
      categoriesPlayed: stringSet(json['categoriesPlayed']),
      dailyCompletedDays: stringSet(json['dailyCompletedDays']),
      currentStreak: (json['currentStreak'] as int?) ?? 0,
      longestStreak: (json['longestStreak'] as int?) ?? 0,
      lastPlayedDay: json['lastPlayedDay'] as String?,
      totalAnswered: (json['totalAnswered'] as int?) ?? 0,
      totalCorrect: (json['totalCorrect'] as int?) ?? 0,
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  /// Merges another device's export into this one. Collections are unioned so
  /// nothing is lost; scalar counters follow whichever snapshot is newer.
  void mergeFrom(ProgressState other) {
    other.achievements.forEach((id, unlockedAt) {
      final existing = achievements[id];
      if (existing == null || unlockedAt.isBefore(existing)) {
        achievements[id] = unlockedAt;
      }
    });

    final seen = leaderboard.map((e) => e.fingerprint).toSet();
    for (final entry in other.leaderboard) {
      if (seen.add(entry.fingerprint)) leaderboard.add(entry);
    }

    bookmarks.addAll(other.bookmarks);
    mistakes.addAll(other.mistakes);
    categoriesPlayed.addAll(other.categoriesPlayed);
    dailyCompletedDays.addAll(other.dailyCompletedDays);

    longestStreak = longestStreak > other.longestStreak
        ? longestStreak
        : other.longestStreak;

    final incomingIsNewer = other.updatedAt.isAfter(updatedAt);
    if (incomingIsNewer) {
      currentStreak = other.currentStreak;
      lastPlayedDay = other.lastPlayedDay;
      updatedAt = other.updatedAt;
    }

    totalAnswered = totalAnswered > other.totalAnswered
        ? totalAnswered
        : other.totalAnswered;
    totalCorrect = totalCorrect > other.totalCorrect
        ? totalCorrect
        : other.totalCorrect;
  }
}
