import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/achievements.dart';
import '../models/progress.dart';
import '../models/round_summary.dart';
import 'import_outcome.dart';

/// Owns everything the player has earned. Backed by SharedPreferences only —
/// nothing leaves the device.
class ProgressRepository extends ChangeNotifier {
  static const String _key = 'progress_v1';

  ProgressState _state = ProgressState();
  bool _loaded = false;

  ProgressState get state => _state;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _state = ProgressState.fromJson(decoded);
        }
      }
    } catch (error) {
      debugPrint('Could not read saved progress, starting fresh: $error');
      _state = ProgressState();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    _state.updatedAt = DateTime.now();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, jsonEncode(_state.toJson()));
    } catch (error) {
      debugPrint('Could not save progress: $error');
    }
  }

  /// Folds a finished round into the stored progress and returns any
  /// achievements unlocked by it.
  Future<List<AchievementDef>> recordRound(RoundSummary round) async {
    if (round.total > 0) {
      _state.leaderboard.add(
        LeaderboardEntry(
          mode: round.mode,
          difficulty: round.difficulty,
          categoryLabel: round.categoryLabel,
          score: round.score,
          correct: round.correct,
          total: round.total,
          playedAt: DateTime.now(),
        ),
      );
      // Keep history bounded so storage cannot grow without limit.
      if (_state.leaderboard.length > 200) {
        _state.leaderboard.sort((a, b) => b.playedAt.compareTo(a.playedAt));
        _state.leaderboard.removeRange(200, _state.leaderboard.length);
      }
    }

    _state.totalAnswered += round.total;
    _state.totalCorrect += round.correct;
    _state.categoriesPlayed.addAll(round.categoryIds);

    for (final item in round.items) {
      if (item.correct) {
        _state.mistakes.remove(item.question.id);
      } else {
        _state.mistakes.add(item.question.id);
      }
    }

    _updateStreak();

    if (round.isDaily) {
      _state.dailyCompletedDays.add(dayKey(DateTime.now()));
    }

    final unlocked = newlyUnlocked(_state, round);
    final now = DateTime.now();
    for (final achievement in unlocked) {
      _state.achievements[achievement.id] = now;
    }

    await _persist();
    notifyListeners();
    return unlocked;
  }

  void _updateStreak() {
    final today = dayKey(DateTime.now());
    final last = _state.lastPlayedDay;

    if (last == today) return;

    final yesterday = dayKey(DateTime.now().subtract(const Duration(days: 1)));
    if (last == yesterday) {
      _state.currentStreak += 1;
    } else {
      _state.currentStreak = 1;
    }

    if (_state.currentStreak > _state.longestStreak) {
      _state.longestStreak = _state.currentStreak;
    }
    _state.lastPlayedDay = today;
  }

  bool isBookmarked(String questionId) =>
      _state.bookmarks.contains(questionId);

  Future<void> toggleBookmark(String questionId) async {
    if (!_state.bookmarks.remove(questionId)) {
      _state.bookmarks.add(questionId);
    }
    await _persist();
    notifyListeners();
  }

  Future<void> clearMistakes() async {
    _state.mistakes.clear();
    await _persist();
    notifyListeners();
  }

  Future<void> clearBookmarks() async {
    _state.bookmarks.clear();
    await _persist();
    notifyListeners();
  }

  bool get dailyDoneToday =>
      _state.dailyCompletedDays.contains(dayKey(DateTime.now()));

  String exportJson() =>
      const JsonEncoder.withIndent('  ').convert(_state.toJson());

  /// Merges an exported snapshot into the current progress.
  Future<ImportOutcome> importJson(String raw) async {
    if (raw.trim().isEmpty) {
      return const ImportOutcome.failure('Nothing to import — the text is empty.');
    }

    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return const ImportOutcome.failure('That is not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      return const ImportOutcome.failure(
        'This does not look like a progress export.',
      );
    }

    final ProgressState incoming;
    try {
      incoming = ProgressState.fromJson(decoded);
    } catch (_) {
      return const ImportOutcome.failure('The progress data could not be read.');
    }

    final before = _state.leaderboard.length;
    _state.mergeFrom(incoming);
    final added = _state.leaderboard.length - before;

    // A merge can satisfy count-based achievements.
    final unlocked = newlyUnlocked(_state, null);
    final now = DateTime.now();
    for (final achievement in unlocked) {
      _state.achievements[achievement.id] = now;
    }

    await _persist();
    notifyListeners();
    return ImportOutcome.success(
      'Merged $added new ${added == 1 ? 'result' : 'results'}, '
      '${_state.achievements.length} achievements held.',
    );
  }

  Future<void> resetAll() async {
    _state = ProgressState();
    await _persist();
    notifyListeners();
  }
}
