import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../logic/achievements.dart';
import '../logic/quiz_session.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import '../models/quiz_mode.dart';
import '../widgets/common.dart';
import '../widgets/question_view.dart';
import 'result_screen.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.session});

  final QuizSession session;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.session.addListener(_onSessionChanged);
    // A session built from an empty pool is already finished.
    if (widget.session.isFinished) _handleFinish();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.session.removeListener(_onSessionChanged);
    widget.session.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The clock must not keep running while the app is in the background.
    switch (state) {
      case AppLifecycleState.resumed:
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        widget.session.pause();
    }
  }

  void _onSessionChanged() {
    if (widget.session.isFinished) _handleFinish();
  }

  void _handleFinish() {
    if (_finishing) return;
    _finishing = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final scope = AppScope.of(context);
      final summary = widget.session.buildSummary();

      List<AchievementDef> unlocked = const [];
      if (summary.total > 0) {
        unlocked = await scope.progress.recordRound(summary);
      }

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultScreen(summary: summary, unlocked: unlocked),
        ),
      );
    });
  }

  Future<void> _confirmQuit() async {
    widget.session.pause();
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Leave this round?'),
        content: const Text('Your progress in this round will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep playing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (leave == true) {
      Navigator.of(context).pop();
    } else {
      widget.session.resume();
    }
  }

  void _submit() {
    HapticFeedback.selectionClick();
    widget.session.submit();
    if (widget.session.isRevealed) {
      if (widget.session.lastCorrect) {
        HapticFeedback.lightImpact();
      } else {
        HapticFeedback.heavyImpact();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedBuilder(
            animation: session,
            builder: (context, _) {
              final question = session.current;
              if (question == null) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                );
              }

              return Stack(
                children: [
                  Column(
                    children: [
                      _TopBar(session: session, onQuit: _confirmQuit),
                      _TimerBar(session: session),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                Pill(session.categoryLabel),
                                Pill(question.difficulty.label),
                                Pill(
                                  question.type.label,
                                  color: AppColors.accent,
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              question.prompt,
                              style: const TextStyle(
                                fontSize: 20,
                                height: 1.35,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              question.type.hint,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.inkSoft,
                              ),
                            ),
                            const SizedBox(height: 18),
                            QuestionView(session: session, question: question),
                            if (session.isRevealed) ...[
                              const SizedBox(height: 8),
                              _Feedback(session: session, question: question),
                            ],
                          ],
                        ),
                      ),
                      _BottomBar(session: session, onSubmit: _submit),
                    ],
                  ),
                  if (session.isPaused)
                    _PauseOverlay(onResume: session.resume),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.session, required this.onQuit});

  final QuizSession session;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    final total = session.totalQuestions;
    final counter = total == null
        ? 'Q${session.questionNumber}'
        : '${session.questionNumber} / $total';

    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: onQuit,
            icon: const Icon(Icons.close, color: AppColors.inkSoft),
            tooltip: 'Leave round',
          ),
          Text(
            counter,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const Spacer(),
          if (session.mode == QuizMode.survival)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < (session.mode.lives ?? 0); i++)
                    Icon(
                      i < session.lives
                          ? Icons.favorite
                          : Icons.favorite_border,
                      size: 18,
                      color: AppColors.negative,
                    ),
                ],
              ),
            ),
          if (session.streak > 1)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Pill(
                '${session.streak}',
                color: AppColors.warning,
                icon: Icons.local_fire_department,
              ),
            ),
          Pill(
            '${session.score}',
            color: AppColors.positive,
            icon: Icons.star_rounded,
          ),
        ],
      ),
    );
  }
}

class _TimerBar extends StatelessWidget {
  const _TimerBar({required this.session});

  final QuizSession session;

  @override
  Widget build(BuildContext context) {
    final fraction = session.timeFraction;
    final color = fraction > 0.5
        ? AppColors.positive
        : (fraction > 0.25 ? AppColors.warning : AppColors.negative);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 7,
              backgroundColor: AppColors.raised,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 5),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              session.mode.usesPerQuestionTimer
                  ? '${session.secondsLeft}s for this question'
                  : '${session.secondsLeft}s left',
              style: const TextStyle(fontSize: 11.5, color: AppColors.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.session, required this.question});

  final QuizSession session;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final correct = session.lastCorrect;
    final tint = correct ? AppColors.positive : AppColors.negative;
    final title = correct
        ? 'Correct'
        : (session.lastTimedOut ? 'Out of time' : 'Not quite');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tint.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.check_circle : Icons.info_outline,
                color: tint,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: tint,
                ),
              ),
            ],
          ),
          if (!correct) ...[
            const SizedBox(height: 8),
            Text(
              'Correct answer: ${question.correctAnswerText}',
              style: const TextStyle(
                fontSize: 14,
                height: 1.35,
                color: AppColors.ink,
              ),
            ),
          ],
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              question.explanation,
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: AppColors.inkSoft,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.session, required this.onSubmit});

  final QuizSession session;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final revealed = session.isRevealed;
    final isLast =
        session.outOfLives ||
        (session.totalQuestions != null &&
            session.questionNumber >= session.totalQuestions!);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: FilledButton(
        onPressed: revealed
            ? session.next
            : (session.canSubmit ? onSubmit : null),
        child: Text(
          revealed ? (isLast ? 'See results' : 'Next question') : 'Submit',
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.base.withValues(alpha: 0.94),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.pause_circle_outline,
                  size: 56,
                  color: AppColors.accent,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Paused',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'The clock is stopped.',
                  style: TextStyle(fontSize: 14, color: AppColors.inkSoft),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 220,
                  child: FilledButton(
                    onPressed: onResume,
                    child: const Text('Resume'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
