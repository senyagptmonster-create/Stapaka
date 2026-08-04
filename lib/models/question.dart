import 'package:flutter/foundation.dart';

import 'difficulty.dart';

enum QuestionType { single, multi, order, pair }

extension QuestionTypeInfo on QuestionType {
  String get label => switch (this) {
    QuestionType.single => 'Single choice',
    QuestionType.multi => 'Multiple answers',
    QuestionType.order => 'Put in order',
    QuestionType.pair => 'Match the pairs',
  };

  String get hint => switch (this) {
    QuestionType.single => 'Pick one answer.',
    QuestionType.multi => 'Pick every answer that applies.',
    QuestionType.order => 'Tap the items in the right order.',
    QuestionType.pair => 'Assign the matching item to every row.',
  };
}

class QuestionPair {
  const QuestionPair(this.left, this.right);

  final String left;
  final String right;
}

/// A single quiz item. Every subtype knows how to grade its own answer so the
/// session logic never has to switch on the type.
sealed class Question {
  const Question({
    required this.id,
    required this.categoryId,
    required this.difficulty,
    required this.prompt,
    required this.explanation,
  });

  final String id;
  final String categoryId;
  final Difficulty difficulty;
  final String prompt;
  final String explanation;

  QuestionType get type;

  /// Grades [answer]. The accepted shape differs per subtype, and anything
  /// unexpected simply counts as wrong rather than throwing.
  bool isCorrect(Object? answer);

  /// Human-readable correct answer, used in the review screen.
  String get correctAnswerText;

  /// Formats what the player actually submitted, for the review screen.
  String describeAnswer(Object? answer);

  /// Returns `null` instead of throwing when a pack contains a malformed item,
  /// so one bad entry cannot take down the whole category.
  static Question? tryParse(Map<String, dynamic> json, String categoryId) {
    try {
      final id = json['id'] as String?;
      final prompt = json['prompt'] as String?;
      if (id == null || id.isEmpty || prompt == null || prompt.isEmpty) {
        return null;
      }
      final difficulty = difficultyFromId(json['difficulty'] as String?);
      final explanation = (json['explanation'] as String?) ?? '';
      final type = json['type'] as String?;

      switch (type) {
        case 'single':
          final options = _stringList(json['options']);
          final answer = json['answer'];
          if (options.length < 2 || answer is! int) return null;
          if (answer < 0 || answer >= options.length) return null;
          return SingleChoiceQuestion(
            id: id,
            categoryId: categoryId,
            difficulty: difficulty,
            prompt: prompt,
            explanation: explanation,
            options: options,
            answerIndex: answer,
          );

        case 'multi':
          final options = _stringList(json['options']);
          final raw = json['answer'];
          if (options.length < 2 || raw is! List) return null;
          final indexes = raw.whereType<int>().toSet();
          if (indexes.isEmpty) return null;
          if (indexes.any((i) => i < 0 || i >= options.length)) return null;
          return MultiChoiceQuestion(
            id: id,
            categoryId: categoryId,
            difficulty: difficulty,
            prompt: prompt,
            explanation: explanation,
            options: options,
            answerIndexes: indexes,
          );

        case 'order':
          final ordered = _stringList(json['ordered']);
          if (ordered.length < 3) return null;
          return OrderQuestion(
            id: id,
            categoryId: categoryId,
            difficulty: difficulty,
            prompt: prompt,
            explanation: explanation,
            ordered: ordered,
          );

        case 'pair':
          final raw = json['pairs'];
          if (raw is! List || raw.length < 2) return null;
          final pairs = <QuestionPair>[];
          for (final entry in raw) {
            if (entry is List && entry.length >= 2) {
              final left = entry[0];
              final right = entry[1];
              if (left is String && right is String) {
                pairs.add(QuestionPair(left, right));
              }
            }
          }
          if (pairs.length < 2) return null;
          return PairQuestion(
            id: id,
            categoryId: categoryId,
            difficulty: difficulty,
            prompt: prompt,
            explanation: explanation,
            pairs: pairs,
          );
      }
      return null;
    } catch (error) {
      debugPrint('Skipped malformed question in "$categoryId": $error');
      return null;
    }
  }

  static List<String> _stringList(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<String>().toList(growable: false);
  }
}

class SingleChoiceQuestion extends Question {
  const SingleChoiceQuestion({
    required super.id,
    required super.categoryId,
    required super.difficulty,
    required super.prompt,
    required super.explanation,
    required this.options,
    required this.answerIndex,
  });

  final List<String> options;
  final int answerIndex;

  @override
  QuestionType get type => QuestionType.single;

  @override
  bool isCorrect(Object? answer) => answer is int && answer == answerIndex;

  @override
  String get correctAnswerText => options[answerIndex];

  @override
  String describeAnswer(Object? answer) {
    if (answer is int && answer >= 0 && answer < options.length) {
      return options[answer];
    }
    return 'No answer';
  }
}

class MultiChoiceQuestion extends Question {
  const MultiChoiceQuestion({
    required super.id,
    required super.categoryId,
    required super.difficulty,
    required super.prompt,
    required super.explanation,
    required this.options,
    required this.answerIndexes,
  });

  final List<String> options;
  final Set<int> answerIndexes;

  @override
  QuestionType get type => QuestionType.multi;

  @override
  bool isCorrect(Object? answer) =>
      answer is Set<int> && setEquals(answer, answerIndexes);

  @override
  String get correctAnswerText {
    final sorted = answerIndexes.toList()..sort();
    return sorted.map((i) => options[i]).join(', ');
  }

  @override
  String describeAnswer(Object? answer) {
    if (answer is Set<int> && answer.isNotEmpty) {
      final sorted = answer.where((i) => i >= 0 && i < options.length).toList()
        ..sort();
      if (sorted.isEmpty) return 'No answer';
      return sorted.map((i) => options[i]).join(', ');
    }
    return 'No answer';
  }
}

class OrderQuestion extends Question {
  const OrderQuestion({
    required super.id,
    required super.categoryId,
    required super.difficulty,
    required super.prompt,
    required super.explanation,
    required this.ordered,
  });

  /// Items in their correct sequence; the UI shuffles them for display.
  final List<String> ordered;

  @override
  QuestionType get type => QuestionType.order;

  @override
  bool isCorrect(Object? answer) =>
      answer is List<String> && listEquals(answer, ordered);

  @override
  String get correctAnswerText => ordered.join('  →  ');

  @override
  String describeAnswer(Object? answer) {
    if (answer is List<String> && answer.isNotEmpty) {
      return answer.join('  →  ');
    }
    return 'No answer';
  }
}

class PairQuestion extends Question {
  const PairQuestion({
    required super.id,
    required super.categoryId,
    required super.difficulty,
    required super.prompt,
    required super.explanation,
    required this.pairs,
  });

  final List<QuestionPair> pairs;

  @override
  QuestionType get type => QuestionType.pair;

  @override
  bool isCorrect(Object? answer) {
    if (answer is! Map<String, String>) return false;
    if (answer.length != pairs.length) return false;
    for (final pair in pairs) {
      if (answer[pair.left] != pair.right) return false;
    }
    return true;
  }

  @override
  String get correctAnswerText =>
      pairs.map((p) => '${p.left} — ${p.right}').join('\n');

  @override
  String describeAnswer(Object? answer) {
    if (answer is Map<String, String> && answer.isNotEmpty) {
      return answer.entries.map((e) => '${e.key} — ${e.value}').join('\n');
    }
    return 'No answer';
  }
}
