import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../logic/quiz_session.dart';
import '../models/question.dart';

enum _OptionState { idle, selected, correct, wrong }

/// Renders whichever question type is on screen and pipes taps back into the
/// session. Stateless on purpose — the draft answer lives in [QuizSession].
class QuestionView extends StatelessWidget {
  const QuestionView({super.key, required this.session, required this.question});

  final QuizSession session;
  final Question question;

  @override
  Widget build(BuildContext context) {
    return switch (question) {
      SingleChoiceQuestion q => _SingleChoiceBody(session: session, question: q),
      MultiChoiceQuestion q => _MultiChoiceBody(session: session, question: q),
      OrderQuestion q => _OrderBody(session: session, question: q),
      PairQuestion q => _PairBody(session: session, question: q),
    };
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.state,
    required this.onTap,
    this.leading,
  });

  final String label;
  final _OptionState state;
  final VoidCallback? onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final (Color border, Color fill, Color text) = switch (state) {
      _OptionState.idle => (AppColors.line, AppColors.surface, AppColors.ink),
      _OptionState.selected => (
        AppColors.accent,
        AppColors.accent.withValues(alpha: 0.16),
        AppColors.ink,
      ),
      _OptionState.correct => (
        AppColors.positive,
        AppColors.positive.withValues(alpha: 0.18),
        AppColors.ink,
      ),
      _OptionState.wrong => (
        AppColors.negative,
        AppColors.negative.withValues(alpha: 0.18),
        AppColors.ink,
      ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: fill,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: 1.6),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 12)],
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: text,
                    ),
                  ),
                ),
                if (state == _OptionState.correct)
                  const Icon(Icons.check_circle, color: AppColors.positive)
                else if (state == _OptionState.wrong)
                  const Icon(Icons.cancel, color: AppColors.negative),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SingleChoiceBody extends StatelessWidget {
  const _SingleChoiceBody({required this.session, required this.question});

  final QuizSession session;
  final SingleChoiceQuestion question;

  @override
  Widget build(BuildContext context) {
    final revealed = session.isRevealed;
    final draft = session.draft is int ? session.draft as int : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < question.options.length; i++)
          _OptionTile(
            label: question.options[i],
            state: _stateFor(i, draft, revealed),
            onTap: revealed ? null : () => session.setDraft(i),
          ),
      ],
    );
  }

  _OptionState _stateFor(int index, int? draft, bool revealed) {
    if (revealed) {
      if (index == question.answerIndex) return _OptionState.correct;
      if (index == draft) return _OptionState.wrong;
      return _OptionState.idle;
    }
    return index == draft ? _OptionState.selected : _OptionState.idle;
  }
}

class _MultiChoiceBody extends StatelessWidget {
  const _MultiChoiceBody({required this.session, required this.question});

  final QuizSession session;
  final MultiChoiceQuestion question;

  @override
  Widget build(BuildContext context) {
    final revealed = session.isRevealed;
    final draft = session.draft is Set<int>
        ? session.draft as Set<int>
        : const <int>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < question.options.length; i++)
          _OptionTile(
            label: question.options[i],
            state: _stateFor(i, draft, revealed),
            onTap: revealed ? null : () => session.toggleMultiChoice(i),
            leading: Icon(
              draft.contains(i)
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              size: 22,
              color: draft.contains(i) ? AppColors.accent : AppColors.inkSoft,
            ),
          ),
      ],
    );
  }

  _OptionState _stateFor(int index, Set<int> draft, bool revealed) {
    if (revealed) {
      if (question.answerIndexes.contains(index)) return _OptionState.correct;
      if (draft.contains(index)) return _OptionState.wrong;
      return _OptionState.idle;
    }
    return draft.contains(index) ? _OptionState.selected : _OptionState.idle;
  }
}

class _OrderBody extends StatelessWidget {
  const _OrderBody({required this.session, required this.question});

  final QuizSession session;
  final OrderQuestion question;

  @override
  Widget build(BuildContext context) {
    final revealed = session.isRevealed;
    final chosen = session.draft is List<String>
        ? session.draft as List<String>
        : const <String>[];
    final remaining = session.orderChoices
        .where((item) => !chosen.contains(item))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (chosen.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: const Text(
              'Your sequence will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkSoft, fontSize: 14),
            ),
          )
        else
          for (var i = 0; i < chosen.length; i++)
            _OptionTile(
              label: chosen[i],
              state: revealed
                  ? (i < question.ordered.length &&
                            question.ordered[i] == chosen[i]
                        ? _OptionState.correct
                        : _OptionState.wrong)
                  : _OptionState.selected,
              onTap: revealed
                  ? null
                  : () => session.toggleOrderChoice(chosen[i]),
              leading: _StepBadge(index: i + 1),
            ),
        if (!revealed && remaining.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Divider(),
          const SizedBox(height: 12),
          for (final item in remaining)
            _OptionTile(
              label: item,
              state: _OptionState.idle,
              onTap: () => session.toggleOrderChoice(item),
              leading: const Icon(
                Icons.add_circle_outline,
                size: 22,
                color: AppColors.inkSoft,
              ),
            ),
        ],
      ],
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$index',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: AppColors.accent,
        ),
      ),
    );
  }
}

class _PairBody extends StatelessWidget {
  const _PairBody({required this.session, required this.question});

  final QuizSession session;
  final PairQuestion question;

  @override
  Widget build(BuildContext context) {
    final revealed = session.isRevealed;
    final draft = session.draft is Map<String, String>
        ? session.draft as Map<String, String>
        : const <String, String>{};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final left in session.pairLefts)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PairRow(
              left: left,
              right: draft[left],
              revealed: revealed,
              correctRight: _correctRightFor(left),
              onTap: revealed ? null : () => _openPicker(context, left, draft),
              onClear: revealed || draft[left] == null
                  ? null
                  : () => session.unlinkPair(left),
            ),
          ),
      ],
    );
  }

  String _correctRightFor(String left) {
    for (final pair in question.pairs) {
      if (pair.left == left) return pair.right;
    }
    return '';
  }

  Future<void> _openPicker(
    BuildContext context,
    String left,
    Map<String, String> draft,
  ) async {
    final taken = draft.entries
        .where((e) => e.key != left)
        .map((e) => e.value)
        .toSet();

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Match for "$left"',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                for (final right in session.pairRights)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(sheetContext).pop(right),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: taken.contains(right)
                            ? AppColors.inkSoft
                            : AppColors.ink,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          taken.contains(right) ? '$right  (in use)' : right,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );

    if (choice != null) session.linkPair(left, choice);
  }
}

class _PairRow extends StatelessWidget {
  const _PairRow({
    required this.left,
    required this.right,
    required this.revealed,
    required this.correctRight,
    required this.onTap,
    required this.onClear,
  });

  final String left;
  final String? right;
  final bool revealed;
  final String correctRight;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final isCorrect = right == correctRight;
    final Color border = revealed
        ? (isCorrect ? AppColors.positive : AppColors.negative)
        : (right == null ? AppColors.line : AppColors.accent);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: 1.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                left,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(
                    Icons.subdirectory_arrow_right,
                    size: 16,
                    color: AppColors.inkSoft,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      right ?? 'Tap to choose',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        color: right == null
                            ? AppColors.inkSoft
                            : AppColors.ink,
                        fontStyle: right == null
                            ? FontStyle.italic
                            : FontStyle.normal,
                      ),
                    ),
                  ),
                  if (onClear != null)
                    IconButton(
                      onPressed: onClear,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.close,
                        size: 18,
                        color: AppColors.inkSoft,
                      ),
                    ),
                ],
              ),
              if (revealed && !isCorrect) ...[
                const SizedBox(height: 6),
                Text(
                  'Correct: $correctRight',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.positive,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
