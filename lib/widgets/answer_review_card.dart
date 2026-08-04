import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import 'common.dart';

/// One question with the correct answer and a short explanation. Used by the
/// result, review and bookmark screens.
class AnswerReviewCard extends StatelessWidget {
  const AnswerReviewCard({
    super.key,
    required this.question,
    required this.bookmarked,
    required this.onToggleBookmark,
    this.givenAnswer,
    this.correct,
    this.timedOut = false,
  });

  final Question question;
  final Object? givenAnswer;
  final bool? correct;
  final bool timedOut;
  final bool bookmarked;
  final VoidCallback onToggleBookmark;

  @override
  Widget build(BuildContext context) {
    final showGiven = correct != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Pill(question.difficulty.label),
                    Pill(question.type.label),
                    if (timedOut)
                      const Pill(
                        'Timed out',
                        color: AppColors.warning,
                        icon: Icons.timer_off_outlined,
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleBookmark,
                tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  color: bookmarked ? AppColors.accent : AppColors.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            question.prompt,
            style: const TextStyle(
              fontSize: 16,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          if (showGiven)
            _Line(
              icon: correct! ? Icons.check_circle : Icons.cancel,
              tint: correct! ? AppColors.positive : AppColors.negative,
              label: 'Your answer',
              value: question.describeAnswer(givenAnswer),
            ),
          if (showGiven) const SizedBox(height: 8),
          _Line(
            icon: Icons.flag_outlined,
            tint: AppColors.positive,
            label: 'Correct answer',
            value: question.correctAnswerText,
          ),
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.raised,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                question.explanation,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: AppColors.inkSoft,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: tint),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14.5,
                  height: 1.35,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
