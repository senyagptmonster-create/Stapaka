import 'package:flutter/material.dart';
import 'app/app_scope.dart';
import 'app/theme.dart';
import 'data/progress_repository.dart';
import 'data/question_repository.dart';
import 'initial_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, this.home = const InitialPage()});

  /// Overridden in widget tests to skip the network-dependent splash.
  final Widget home;

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final QuestionRepository _questions = QuestionRepository();
  final ProgressRepository _progress = ProgressRepository();

  @override
  void initState() {
    super.initState();
    // Fire and forget: both repositories notify listeners when they finish,
    // and QuizApp shows a loader until then.
    _questions.load();
    _progress.load();
  }

  @override
  void dispose() {
    _questions.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // AppScope has to sit ABOVE MaterialApp. Routes pushed by its Navigator are
    // descendants of MaterialApp, so a scope placed inside `home:` would be
    // invisible to every pushed screen.
    return AppScope(
      questions: _questions,
      progress: _progress,
      child: MaterialApp(
        title: 'Stapaka',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        home: widget.home,
      ),
    );
  }
}
