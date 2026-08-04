import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/difficulty.dart';
import '../models/question.dart';
import '../models/quiz_mode.dart';
import '../models/round_summary.dart';

enum SessionPhase { answering, revealed, finished }

/// Drives one round: question order, the clock, scoring and grading.
/// Owns no widgets, so it can be paused from anywhere in the tree.
class QuizSession extends ChangeNotifier {
  QuizSession({
    required this.mode,
    required this.difficulty,
    required this.categoryLabel,
    required this.categoryIds,
    required List<Question> pool,
    this.isDaily = false,
    int? seed,
    List<Question>? fixedQueue,
  }) : _random = Random(seed),
       _pool = List.of(pool) {
    if (fixedQueue != null && fixedQueue.isNotEmpty) {
      _queue = List.of(fixedQueue);
    } else {
      _queue = _buildQueue();
    }
    if (_queue.isEmpty) {
      _phase = SessionPhase.finished;
    } else {
      _startQuestion();
      _startClock();
    }
  }

  final QuizMode mode;
  final Difficulty difficulty;
  final String categoryLabel;
  final Set<String> categoryIds;
  final bool isDaily;

  final Random _random;
  final List<Question> _pool;
  final List<Question> _deck = [];
  late final List<Question> _queue;

  final List<AnsweredItem> _items = [];

  int _index = 0;
  int _score = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _lives = 0;
  SessionPhase _phase = SessionPhase.answering;
  Object? _draft;
  bool _lastCorrect = false;
  bool _lastTimedOut = false;
  bool _paused = false;
  bool _disposed = false;
  bool _outOfLives = false;

  Timer? _ticker;
  Timer? _autoAdvance;
  int _questionMillis = 0;
  int _remainingMillis = 0;

  /// Presentation order for the interactive question types, shuffled once per
  /// question so a rebuild never reshuffles under the player's finger.
  List<String> _orderChoices = const [];
  List<String> _pairLefts = const [];
  List<String> _pairRights = const [];

  List<AnsweredItem> get items => List.unmodifiable(_items);
  SessionPhase get phase => _phase;
  bool get isFinished => _phase == SessionPhase.finished;
  bool get isRevealed => _phase == SessionPhase.revealed;
  bool get isPaused => _paused;
  bool get outOfLives => _outOfLives;
  int get score => _score;
  int get streak => _streak;
  int get lives => _lives;
  int get answeredCount => _items.length;
  int get correctCount => _items.where((i) => i.correct).length;
  Object? get draft => _draft;
  bool get lastCorrect => _lastCorrect;
  bool get lastTimedOut => _lastTimedOut;
  List<String> get orderChoices => _orderChoices;
  List<String> get pairLefts => _pairLefts;
  List<String> get pairRights => _pairRights;

  /// `null` in the endless modes.
  int? get totalQuestions => mode.questionCount == null ? null : _queue.length;

  int get questionNumber => _index + 1;

  Question? get current {
    if (_phase == SessionPhase.finished) return null;
    if (_index < _queue.length) return _queue[_index];
    return null;
  }

  /// Remaining time as a 0..1 fraction, for the progress bar.
  double get timeFraction {
    if (_questionMillis <= 0) return 1;
    return (_remainingMillis / _questionMillis).clamp(0.0, 1.0);
  }

  int get secondsLeft => (_remainingMillis / 1000).ceil().clamp(0, 9999);

  bool get canSubmit {
    final question = current;
    if (question == null || _phase != SessionPhase.answering) return false;
    return switch (question) {
      SingleChoiceQuestion() => _draft is int,
      MultiChoiceQuestion() => _draft is Set<int> && (_draft as Set<int>).isNotEmpty,
      OrderQuestion(:final ordered) =>
        _draft is List<String> && (_draft as List<String>).length == ordered.length,
      PairQuestion(:final pairs) =>
        _draft is Map<String, String> &&
            (_draft as Map<String, String>).length == pairs.length,
    };
  }

  List<Question> _buildQueue() {
    if (_pool.isEmpty) return [];
    final count = mode.questionCount;
    if (count == null) {
      // Endless modes draw on demand; start with one question.
      return [_draw()];
    }
    final queue = <Question>[];
    while (queue.length < count) {
      queue.add(_draw());
    }
    return queue;
  }

  Question _draw() {
    if (_deck.isEmpty) {
      _deck.addAll(_pool);
      _deck.shuffle(_random);
    }
    return _deck.removeLast();
  }

  void _startQuestion() {
    _lives = mode.lives ?? 0;
    if (_items.isNotEmpty) {
      // lives are decremented as mistakes happen; recompute from history
      final wrong = _items.where((i) => !i.correct).length;
      final allowance = mode.lives;
      _lives = allowance == null ? 0 : (allowance - wrong).clamp(0, allowance);
    }

    _draft = null;
    _lastCorrect = false;
    _lastTimedOut = false;

    final question = current;
    if (question == null) return;

    switch (question) {
      case OrderQuestion(:final ordered):
        _orderChoices = List.of(ordered)..shuffle(Random(question.id.hashCode));
        _pairLefts = const [];
        _pairRights = const [];
      case PairQuestion(:final pairs):
        _pairLefts = pairs.map((p) => p.left).toList();
        _pairRights = pairs.map((p) => p.right).toList()
          ..shuffle(Random(question.id.hashCode));
        _orderChoices = const [];
      case SingleChoiceQuestion():
      case MultiChoiceQuestion():
        _orderChoices = const [];
        _pairLefts = const [];
        _pairRights = const [];
    }

    if (mode.usesPerQuestionTimer) {
      _questionMillis = difficulty.secondsPerQuestion * 1000;
      _remainingMillis = _questionMillis;
    }
  }

  void _startClock() {
    if (!mode.usesPerQuestionTimer) {
      _questionMillis = (mode.totalSeconds ?? 60) * 1000;
      _remainingMillis = _questionMillis;
    }
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 100), _tick);
  }

  void _tick(Timer timer) {
    if (_paused || _phase == SessionPhase.finished) return;

    // In per-question modes the clock stops while the answer is on screen.
    if (mode.usesPerQuestionTimer && _phase != SessionPhase.answering) return;

    _remainingMillis -= 100;
    if (_remainingMillis <= 0) {
      _remainingMillis = 0;
      if (mode.usesPerQuestionTimer) {
        _gradeTimeout();
      } else {
        finish();
        return;
      }
    }
    _safeNotify();
  }

  void setDraft(Object? value) {
    if (_phase != SessionPhase.answering) return;
    _draft = value;
    _safeNotify();
  }

  void toggleMultiChoice(int index) {
    if (_phase != SessionPhase.answering) return;
    final current = _draft is Set<int> ? Set<int>.of(_draft as Set<int>) : <int>{};
    if (!current.remove(index)) current.add(index);
    _draft = current;
    _safeNotify();
  }

  void toggleOrderChoice(String value) {
    if (_phase != SessionPhase.answering) return;
    final current = _draft is List<String>
        ? List<String>.of(_draft as List<String>)
        : <String>[];
    if (!current.remove(value)) current.add(value);
    _draft = current;
    _safeNotify();
  }

  void linkPair(String left, String right) {
    if (_phase != SessionPhase.answering) return;
    final current = _draft is Map<String, String>
        ? Map<String, String>.of(_draft as Map<String, String>)
        : <String, String>{};
    // A right-hand card can only serve one pair.
    current.removeWhere((key, value) => value == right);
    current[left] = right;
    _draft = current;
    _safeNotify();
  }

  void unlinkPair(String left) {
    if (_phase != SessionPhase.answering) return;
    if (_draft is! Map<String, String>) return;
    final current = Map<String, String>.of(_draft as Map<String, String>)
      ..remove(left);
    _draft = current;
    _safeNotify();
  }

  void submit() {
    if (!canSubmit) return;
    final question = current;
    if (question == null) return;
    _grade(question, _draft, timedOut: false);
  }

  void _gradeTimeout() {
    final question = current;
    if (question == null) return;
    _grade(question, _draft, timedOut: true);
  }

  void _grade(Question question, Object? answer, {required bool timedOut}) {
    final correct = !timedOut && question.isCorrect(answer);

    _items.add(
      AnsweredItem(
        question: question,
        givenAnswer: answer,
        correct: correct,
        timedOut: timedOut,
      ),
    );

    if (correct) {
      _streak += 1;
      if (_streak > _bestStreak) _bestStreak = _streak;
      _score += _pointsFor(question);
    } else {
      _streak = 0;
    }

    _lastCorrect = correct;
    _lastTimedOut = timedOut;
    _phase = SessionPhase.revealed;

    final allowance = mode.lives;
    if (allowance != null) {
      final wrong = _items.where((i) => !i.correct).length;
      _lives = (allowance - wrong).clamp(0, allowance);
      if (_lives <= 0) {
        // Latch it: tapping Next must not cancel the end of the round.
        _outOfLives = true;
        _safeNotify();
        _autoAdvance = Timer(const Duration(milliseconds: 900), finish);
        return;
      }
    }

    if (!mode.usesPerQuestionTimer) {
      // Blitz keeps moving so the 60 seconds are spent on questions.
      _autoAdvance = Timer(const Duration(milliseconds: 700), next);
    }

    _safeNotify();
  }

  int _pointsFor(Question question) {
    const base = 100;
    final timeBonus = mode.usesPerQuestionTimer ? (timeFraction * 50).round() : 20;
    final streakBonus = (_streak.clamp(0, 5)) * 10;
    final typeBonus = switch (question.type) {
      QuestionType.single => 0,
      QuestionType.multi => 20,
      QuestionType.order => 30,
      QuestionType.pair => 30,
    };
    return ((base + timeBonus + streakBonus + typeBonus) *
            difficulty.scoreMultiplier)
        .round();
  }

  void next() {
    _autoAdvance?.cancel();
    if (_phase == SessionPhase.finished) return;

    if (_outOfLives) {
      finish();
      return;
    }

    final total = mode.questionCount;
    if (total != null && _index + 1 >= _queue.length) {
      finish();
      return;
    }

    _index += 1;
    if (_index >= _queue.length) {
      // Endless mode: pull the next question as we go.
      _queue.add(_draw());
    }

    _phase = SessionPhase.answering;
    _startQuestion();
    _safeNotify();
  }

  void finish() {
    if (_phase == SessionPhase.finished) return;
    _phase = SessionPhase.finished;
    _ticker?.cancel();
    _autoAdvance?.cancel();
    _safeNotify();
  }

  void pause() {
    if (_paused || _phase == SessionPhase.finished) return;
    _paused = true;
    _safeNotify();
  }

  void resume() {
    if (!_paused || _phase == SessionPhase.finished) return;
    _paused = false;
    _safeNotify();
  }

  RoundSummary buildSummary() => RoundSummary(
    mode: mode,
    difficulty: difficulty,
    categoryLabel: categoryLabel,
    categoryIds: categoryIds,
    score: _score,
    items: List.of(_items),
    isDaily: isDaily,
    bestStreak: _bestStreak,
  );

  void _safeNotify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _autoAdvance?.cancel();
    super.dispose();
  }
}
