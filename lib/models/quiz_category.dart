import 'package:flutter/foundation.dart';

import 'question.dart';

class QuizCategory {
  const QuizCategory({
    required this.id,
    required this.name,
    required this.tagline,
    required this.questions,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String tagline;
  final List<Question> questions;

  /// True for packs the player imported themselves.
  final bool isCustom;

  bool get isEmpty => questions.isEmpty;

  /// Returns `null` when the payload is not a usable pack, so a bad import
  /// surfaces as a message instead of an exception.
  static QuizCategory? tryParse(Map<String, dynamic> json, {bool isCustom = false}) {
    try {
      final id = json['id'] as String?;
      final name = json['name'] as String?;
      if (id == null || id.isEmpty || name == null || name.isEmpty) return null;

      final rawQuestions = json['questions'];
      if (rawQuestions is! List) return null;

      final questions = <Question>[];
      for (final raw in rawQuestions) {
        if (raw is Map<String, dynamic>) {
          final question = Question.tryParse(raw, id);
          if (question != null) questions.add(question);
        }
      }
      if (questions.isEmpty) return null;

      return QuizCategory(
        id: id,
        name: name,
        tagline: (json['tagline'] as String?) ?? '',
        questions: questions,
        isCustom: isCustom,
      );
    } catch (error) {
      debugPrint('Skipped malformed pack: $error');
      return null;
    }
  }
}
