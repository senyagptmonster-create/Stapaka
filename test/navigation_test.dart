import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stapaka/app/quiz_app.dart';
import 'package:stapaka/main.dart';

/// The repositories live in an InheritedWidget. If that widget sits below the
/// Navigator, every pushed route fails to find it and renders an error screen,
/// so these tests walk the real navigation paths.
///
/// `pumpAndSettle` is deliberately avoided: the loading spinner and the quiz
/// timer are endless animations, so settling never completes.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // rootBundle caches asset futures created in the previous test's
    // fake-async zone; awaiting them in a new zone never resumes.
    rootBundle.clear();
  });

  /// Pumps until [finder] matches, letting real asset and preferences I/O run
  /// between frames.
  Future<void> pumpUntil(
    WidgetTester tester,
    Finder finder, {
    int maxSteps = 60,
  }) async {
    for (var step = 0; step < maxSteps; step++) {
      if (finder.evaluate().isNotEmpty) return;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    final error = tester.takeException();
    fail(
      'Timed out waiting for $finder'
      '${error == null ? '' : '\nThe screen threw: $error'}',
    );
  }

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const MainApp(home: QuizApp()));
    await pumpUntil(tester, find.text('Start a round'));
  }

  /// Taps and drives the route transition without settling.
  Future<void> tapAndPump(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
  }

  /// Home is a lazy ListView, so cards below the fold are not built until
  /// scrolled into view.
  Future<void> openCard(WidgetTester tester, String label) async {
    final finder = find.text(label);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
    }
    await tapAndPump(tester, finder);
  }

  testWidgets('home screen renders once local data is loaded', (tester) async {
    await pumpApp(tester);

    expect(find.text('Stapaka'), findsOneWidget);
    expect(find.text('Daily challenge'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Start a round opens the setup screen', (tester) async {
    await pumpApp(tester);

    await tapAndPump(tester, find.text('Start a round'));

    expect(tester.takeException(), isNull);
    expect(find.text('New round'), findsOneWidget);
    expect(find.text('All categories'), findsOneWidget);
  });

  testWidgets('a round starts and shows a question', (tester) async {
    await pumpApp(tester);

    await tapAndPump(tester, find.text('Start a round'));
    await tapAndPump(tester, find.textContaining('Start Classic'));

    expect(tester.takeException(), isNull);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('1 / 15'), findsOneWidget);
  });

  /// Scrolls the current list until [label] is built, then returns its finder.
  Future<Finder> reveal(WidgetTester tester, String label) async {
    final finder = find.text(label);
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
    }
    return finder;
  }

  testWidgets('categories screen lists every pack', (tester) async {
    await pumpApp(tester);

    await openCard(tester, 'Browse categories');
    expect(tester.takeException(), isNull);
    expect(find.text('Categories'), findsOneWidget);

    for (final name in const [
      'Athletics',
      'Tennis',
      'Motorsport',
      'Cycling',
    ]) {
      final finder = await reveal(tester, name);
      expect(finder, findsWidgets, reason: '$name missing');
    }
  });

  testWidgets('a category opens setup preselected', (tester) async {
    await pumpApp(tester);

    await openCard(tester, 'Browse categories');
    final olympics = await reveal(tester, 'Motorsport');
    await tapAndPump(tester, olympics);

    expect(tester.takeException(), isNull);
    expect(find.text('New round'), findsOneWidget);
  });

  testWidgets('statistics screen opens', (tester) async {
    await pumpApp(tester);

    await openCard(tester, 'Statistics');

    expect(tester.takeException(), isNull);
    expect(find.text('LEADERBOARD'), findsOneWidget);
  });

  testWidgets('mistakes screen opens', (tester) async {
    await pumpApp(tester);

    await openCard(tester, 'Review mistakes');

    expect(tester.takeException(), isNull);
    expect(find.text('Mistakes'), findsOneWidget);
  });

  testWidgets('bookmarks screen opens', (tester) async {
    await pumpApp(tester);

    await openCard(tester, 'Bookmarks');

    expect(tester.takeException(), isNull);
    expect(find.text('No bookmarks yet'), findsOneWidget);
  });

  testWidgets('packs & data screen opens', (tester) async {
    await pumpApp(tester);

    await openCard(tester, 'Packs & data');

    expect(tester.takeException(), isNull);
    expect(find.text('Copy progress'), findsOneWidget);
  });

  testWidgets('daily challenge starts', (tester) async {
    await pumpApp(tester);

    await tapAndPump(tester, find.text('Daily challenge'));

    expect(tester.takeException(), isNull);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('1 / 10'), findsOneWidget);
  });
}
