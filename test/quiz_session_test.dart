import 'package:flutter_test/flutter_test.dart';
import 'package:stapaka/logic/quiz_session.dart';
import 'package:stapaka/models/difficulty.dart';
import 'package:stapaka/models/question.dart';
import 'package:stapaka/models/quiz_mode.dart';

SingleChoiceQuestion _question(String id, {int answer = 0}) {
  return SingleChoiceQuestion(
    id: id,
    categoryId: 'test',
    difficulty: Difficulty.normal,
    prompt: 'Prompt $id',
    explanation: 'Because.',
    options: const ['A', 'B', 'C'],
    answerIndex: answer,
  );
}

QuizSession _session(
  QuizMode mode, {
  List<Question>? pool,
  List<Question>? fixedQueue,
}) {
  final questions =
      pool ?? List.generate(20, (i) => _question('q$i'));
  return QuizSession(
    mode: mode,
    difficulty: Difficulty.normal,
    categoryLabel: 'Test',
    categoryIds: const {'test'},
    pool: questions,
    fixedQueue: fixedQueue,
    seed: 7,
  );
}

void main() {
  test('classic runs for exactly the mode question count', () {
    final session = _session(QuizMode.classic);
    addTearDown(session.dispose);

    expect(session.totalQuestions, QuizMode.classic.questionCount);

    var guard = 0;
    while (!session.isFinished && guard++ < 100) {
      session.setDraft(0);
      session.submit();
      session.next();
    }

    expect(session.isFinished, isTrue);
    expect(session.answeredCount, QuizMode.classic.questionCount);
  });

  test('a fixed queue overrides the mode length', () {
    final queue = List.generate(4, (i) => _question('fixed$i'));
    final session = _session(QuizMode.classic, pool: queue, fixedQueue: queue);
    addTearDown(session.dispose);

    expect(session.totalQuestions, 4);
  });

  test('correct answers score and build a streak, wrong ones reset it', () {
    final session = _session(QuizMode.classic);
    addTearDown(session.dispose);

    session.setDraft(0);
    session.submit();
    expect(session.lastCorrect, isTrue);
    expect(session.streak, 1);
    expect(session.score, greaterThan(0));

    final scoreAfterFirst = session.score;
    session.next();
    session.setDraft(2);
    session.submit();
    expect(session.lastCorrect, isFalse);
    expect(session.streak, 0);
    expect(session.score, scoreAfterFirst, reason: 'a miss must not score');
  });

  test('survival ends once the lives are gone', () async {
    final session = _session(QuizMode.survival);
    addTearDown(session.dispose);

    expect(session.lives, QuizMode.survival.lives);

    for (var i = 0; i < 3; i++) {
      session.setDraft(2); // always wrong
      session.submit();
      if (!session.isFinished) session.next();
    }

    expect(session.lives, 0);
    // The session finishes on a short delay so the player sees the answer.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(session.isFinished, isTrue);
  });

  test('submit is blocked until the draft is complete', () {
    final multi = MultiChoiceQuestion(
      id: 'm1',
      categoryId: 'test',
      difficulty: Difficulty.normal,
      prompt: 'Pick two',
      explanation: 'Because.',
      options: const ['A', 'B', 'C'],
      answerIndexes: const {0, 1},
    );
    final session = _session(
      QuizMode.classic,
      pool: [multi],
      fixedQueue: [multi],
    );
    addTearDown(session.dispose);

    expect(session.canSubmit, isFalse);
    session.toggleMultiChoice(0);
    expect(session.canSubmit, isTrue);
    session.toggleMultiChoice(1);
    session.submit();
    expect(session.lastCorrect, isTrue);
  });

  test('pair answers only allow one use of each right-hand item', () {
    final pair = PairQuestion(
      id: 'p1',
      categoryId: 'test',
      difficulty: Difficulty.normal,
      prompt: 'Match',
      explanation: 'Because.',
      pairs: const [QuestionPair('L1', 'R1'), QuestionPair('L2', 'R2')],
    );
    final session = _session(
      QuizMode.classic,
      pool: [pair],
      fixedQueue: [pair],
    );
    addTearDown(session.dispose);

    session.linkPair('L1', 'R1');
    session.linkPair('L2', 'R1'); // steals R1 from L1
    final draft = session.draft as Map<String, String>;
    expect(draft.containsKey('L1'), isFalse);
    expect(draft['L2'], 'R1');
    expect(session.canSubmit, isFalse);
  });

  test('order answers grade on sequence, not membership', () {
    final order = OrderQuestion(
      id: 'o1',
      categoryId: 'test',
      difficulty: Difficulty.normal,
      prompt: 'Order',
      explanation: 'Because.',
      ordered: const ['first', 'second', 'third'],
    );

    expect(order.isCorrect(['first', 'second', 'third']), isTrue);
    expect(order.isCorrect(['second', 'first', 'third']), isFalse);
    expect(order.isCorrect(['first', 'second']), isFalse);
  });

  test('pausing stops the session from finishing on its own', () {
    final session = _session(QuizMode.blitz);
    addTearDown(session.dispose);

    session.pause();
    expect(session.isPaused, isTrue);
    session.resume();
    expect(session.isPaused, isFalse);
  });

  test('an empty pool finishes immediately instead of crashing', () {
    final session = _session(QuizMode.classic, pool: const []);
    addTearDown(session.dispose);

    expect(session.isFinished, isTrue);
    expect(session.current, isNull);
    expect(session.buildSummary().total, 0);
  });
}
