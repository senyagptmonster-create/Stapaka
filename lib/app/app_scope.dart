import 'package:flutter/widgets.dart';

import '../data/progress_repository.dart';
import '../data/question_repository.dart';

/// Hands the two repositories down the tree. They are created once and never
/// swapped, so dependents never need to rebuild because of this widget.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.questions,
    required this.progress,
    required super.child,
  });

  final QuestionRepository questions;
  final ProgressRepository progress;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      questions != oldWidget.questions || progress != oldWidget.progress;
}
