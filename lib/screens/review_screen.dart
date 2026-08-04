import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../logic/quiz_session.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../models/quiz_mode.dart';
import '../widgets/answer_review_card.dart';
import '../widgets/common.dart';
import 'quiz_screen.dart';

enum ReviewSource { mistakes, bookmarks }

/// Shared screen for the two saved lists: questions answered wrong and
/// questions the player bookmarked.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, required this.source});

  final ReviewSource source;

  bool get _isMistakes => source == ReviewSource.mistakes;

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(_isMistakes ? 'Mistakes' : 'Bookmarks')),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([scope.progress, scope.questions]),
          builder: (context, _) {
            final ids = _isMistakes
                ? scope.progress.state.mistakes
                : scope.progress.state.bookmarks;

            final questions = <Question>[
              for (final id in ids) ?scope.questions.questionById(id),
            ];

            if (questions.isEmpty) {
              return EmptyState(
                icon: _isMistakes
                    ? Icons.check_circle_outline
                    : Icons.bookmark_border,
                title: _isMistakes ? 'No mistakes saved' : 'No bookmarks yet',
                message: _isMistakes
                    ? 'Questions you answer incorrectly land here so you can '
                          'work through them later.'
                    : 'Tap the bookmark icon on any question to keep it here.',
              );
            }

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    children: [
                      for (final question in questions)
                        AnswerReviewCard(
                          question: question,
                          bookmarked: scope.progress.isBookmarked(question.id),
                          onToggleBookmark: () =>
                              scope.progress.toggleBookmark(question.id),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                  child: Column(
                    children: [
                      FilledButton(
                        onPressed: () => _rematch(context, questions),
                        child: Text('Practise these ${questions.length}'),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => _confirmClear(context),
                        child: Text(
                          _isMistakes ? 'Clear mistake list' : 'Clear bookmarks',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  void _rematch(BuildContext context, List<Question> questions) {
    final session = QuizSession(
      mode: QuizMode.classic,
      difficulty: Difficulty.normal,
      categoryLabel: _isMistakes ? 'Mistake practice' : 'Bookmarked questions',
      categoryIds: questions.map((q) => q.categoryId).toSet(),
      pool: questions,
      fixedQueue: questions,
    );

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuizScreen(session: session)),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final scope = AppScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(_isMistakes ? 'Clear mistakes?' : 'Clear bookmarks?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (_isMistakes) {
      await scope.progress.clearMistakes();
    } else {
      await scope.progress.clearBookmarks();
    }
  }
}
