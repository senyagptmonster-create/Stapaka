/// Difficulty controls both the clock and how much a correct answer is worth.
enum Difficulty { easy, normal, hard }

extension DifficultyInfo on Difficulty {
  String get id => name;

  String get label => switch (this) {
    Difficulty.easy => 'Easy',
    Difficulty.normal => 'Normal',
    Difficulty.hard => 'Hard',
  };

  /// Time allowed per question in the modes that use a per-question clock.
  int get secondsPerQuestion => switch (this) {
    Difficulty.easy => 30,
    Difficulty.normal => 20,
    Difficulty.hard => 12,
  };

  /// Score multiplier applied to every correct answer.
  double get scoreMultiplier => switch (this) {
    Difficulty.easy => 1.0,
    Difficulty.normal => 1.5,
    Difficulty.hard => 2.0,
  };

  String get description => switch (this) {
    Difficulty.easy => '30 s per question, standard scoring',
    Difficulty.normal => '20 s per question, 1.5x scoring',
    Difficulty.hard => '12 s per question, double scoring',
  };
}

Difficulty difficultyFromId(String? id) {
  return Difficulty.values.firstWhere(
    (d) => d.id == id,
    orElse: () => Difficulty.normal,
  );
}
