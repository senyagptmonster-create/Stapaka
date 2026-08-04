import 'package:flutter/material.dart';

import '../screens/home_screen.dart';
import 'app_scope.dart';
import 'theme.dart';

/// Entry point of the quiz itself. The repositories are owned by `MainApp` and
/// handed down through [AppScope]; this widget only waits for them to finish
/// reading local data.
class QuizApp extends StatelessWidget {
  const QuizApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return AnimatedBuilder(
      animation: Listenable.merge([scope.questions, scope.progress]),
      builder: (context, _) {
        final ready = scope.questions.isLoaded && scope.progress.isLoaded;
        if (!ready) {
          return const Scaffold(
            backgroundColor: AppColors.base,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
          );
        }
        return const HomeScreen();
      },
    );
  }
}
