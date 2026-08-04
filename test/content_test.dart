import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stapaka/models/question.dart';
import 'package:stapaka/models/quiz_category.dart';

/// Guards the bundled packs: every file must parse, ids must be unique and
/// every item must be answerable.
void main() {
  const packs = ['athletics', 'tennis', 'motorsport', 'cycling'];

  final categories = <QuizCategory>[];

  setUpAll(() {
    for (final pack in packs) {
      final file = File('assets/json/$pack.json');
      expect(file.existsSync(), isTrue, reason: '$pack.json is missing');
      final decoded = jsonDecode(file.readAsStringSync());
      expect(decoded, isA<Map<String, dynamic>>());
      final category = QuizCategory.tryParse(decoded as Map<String, dynamic>);
      expect(category, isNotNull, reason: '$pack.json did not parse');
      categories.add(category!);
    }
  });

  test('every pack loads with questions', () {
    expect(categories, hasLength(packs.length));
    for (final category in categories) {
      expect(category.questions, isNotEmpty);
      expect(category.name, isNotEmpty);
    }
  });

  test('no question is dropped by the parser', () {
    for (final pack in packs) {
      final decoded =
          jsonDecode(File('assets/json/$pack.json').readAsStringSync())
              as Map<String, dynamic>;
      final rawCount = (decoded['questions'] as List).length;
      final parsed = QuizCategory.tryParse(decoded)!.questions.length;
      expect(
        parsed,
        rawCount,
        reason: '$pack.json: $rawCount raw items but only $parsed parsed',
      );
    }
  });

  test('question ids are unique across every pack', () {
    final seen = <String>{};
    for (final category in categories) {
      for (final question in category.questions) {
        expect(seen.add(question.id), isTrue, reason: 'duplicate ${question.id}');
      }
    }
  });

  test('every question grades its own correct answer as correct', () {
    for (final category in categories) {
      for (final question in category.questions) {
        final Object answer = switch (question) {
          SingleChoiceQuestion q => q.answerIndex,
          MultiChoiceQuestion q => q.answerIndexes,
          OrderQuestion q => q.ordered,
          PairQuestion q => {for (final p in q.pairs) p.left: p.right},
        };
        expect(
          question.isCorrect(answer),
          isTrue,
          reason: '${question.id} does not accept its own answer',
        );
      }
    }
  });

  test('every question rejects an empty answer', () {
    for (final category in categories) {
      for (final question in category.questions) {
        expect(
          question.isCorrect(null),
          isFalse,
          reason: '${question.id} accepts a null answer',
        );
      }
    }
  });

  test('multi-choice questions have at least two correct options', () {
    final multi = categories
        .expand((c) => c.questions)
        .whereType<MultiChoiceQuestion>();
    expect(multi, isNotEmpty);
    for (final question in multi) {
      expect(question.answerIndexes.length, greaterThanOrEqualTo(2));
      expect(
        question.answerIndexes.length,
        lessThan(question.options.length),
        reason: '${question.id} marks every option correct',
      );
    }
  });

  test('every question type is represented', () {
    final types = categories
        .expand((c) => c.questions)
        .map((q) => q.type)
        .toSet();
    expect(types, containsAll(QuestionType.values));
  });

  test('explanations are present', () {
    for (final category in categories) {
      for (final question in category.questions) {
        expect(
          question.explanation,
          isNotEmpty,
          reason: '${question.id} has no explanation',
        );
      }
    }
  });

  test('there are enough questions for a marathon', () {
    final total = categories.fold<int>(0, (sum, c) => sum + c.questions.length);
    expect(total, greaterThanOrEqualTo(100));
  });
}
