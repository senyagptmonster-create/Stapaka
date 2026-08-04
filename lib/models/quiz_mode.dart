/// The four ways a round can be played.
enum QuizMode { classic, blitz, survival, marathon }

extension QuizModeInfo on QuizMode {
  String get id => name;

  String get label => switch (this) {
    QuizMode.classic => 'Classic',
    QuizMode.blitz => 'Blitz',
    QuizMode.survival => 'Survival',
    QuizMode.marathon => 'Marathon',
  };

  String get description => switch (this) {
    QuizMode.classic => '15 questions at your own pace',
    QuizMode.blitz => 'As many as you can in 60 seconds',
    QuizMode.survival => 'Three lives, no finish line',
    QuizMode.marathon => '100 questions, one long haul',
  };

  /// Fixed number of questions, or `null` when the round runs until the
  /// clock or the lives run out.
  int? get questionCount => switch (this) {
    QuizMode.classic => 15,
    QuizMode.marathon => 100,
    QuizMode.blitz => null,
    QuizMode.survival => null,
  };

  /// Total seconds for the whole round, or `null` when each question is timed
  /// separately.
  int? get totalSeconds => switch (this) {
    QuizMode.blitz => 60,
    _ => null,
  };

  /// How many wrong answers the player can afford.
  int? get lives => switch (this) {
    QuizMode.survival => 3,
    _ => null,
  };

  bool get usesPerQuestionTimer => totalSeconds == null;
}

QuizMode quizModeFromId(String? id) {
  return QuizMode.values.firstWhere(
    (m) => m.id == id,
    orElse: () => QuizMode.classic,
  );
}
