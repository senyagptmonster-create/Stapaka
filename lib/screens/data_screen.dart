import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../data/import_outcome.dart';
import '../widgets/common.dart';

/// Import and export without any network or storage permission: everything
/// moves through the system clipboard.
class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  final TextEditingController _input = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Packs & data')),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: Listenable.merge([scope.questions, scope.progress]),
          builder: (context, _) {
            final custom = scope.questions.categories
                .where((c) => c.isCustom)
                .toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                const _Note(
                  text:
                      'Everything here stays on this device. Copy the JSON to '
                      'move it somewhere else yourself.',
                ),
                const SizedBox(height: 20),
                const SectionHeader('Export'),
                ActionCard(
                  title: 'Copy progress',
                  subtitle: 'Scores, streaks, achievements and bookmarks',
                  icon: Icons.upload_outlined,
                  onTap: () => _copy(
                    scope.progress.exportJson(),
                    'Progress copied to the clipboard.',
                  ),
                ),
                const SizedBox(height: 10),
                ActionCard(
                  title: 'Copy question packs',
                  subtitle: '${scope.questions.allQuestions.length} questions '
                      'across ${scope.questions.categories.length} pack(s)',
                  icon: Icons.file_copy_outlined,
                  tint: AppColors.warning,
                  onTap: () => _copy(
                    scope.questions.exportPacks(),
                    'Packs copied to the clipboard.',
                  ),
                ),
                const SizedBox(height: 24),
                const SectionHeader('Import'),
                TextField(
                  controller: _input,
                  maxLines: 6,
                  minLines: 4,
                  style: const TextStyle(fontSize: 13, height: 1.4),
                  decoration: const InputDecoration(
                    hintText: 'Paste exported JSON here',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : _pasteFromClipboard,
                        icon: const Icon(Icons.paste, size: 18),
                        label: const Text('Paste'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _busy ? null : () => _input.clear(),
                        icon: const Icon(Icons.clear, size: 18),
                        label: const Text('Clear'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _busy ? null : _importProgress,
                  child: const Text('Merge as progress'),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _busy ? null : _importPacks,
                  child: const Text('Add as question pack'),
                ),
                if (custom.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  const SectionHeader('Imported packs'),
                  for (final category in custom)
                    ActionCard(
                      title: category.name,
                      subtitle: '${category.questions.length} question(s)',
                      icon: Icons.extension_outlined,
                      tint: AppColors.positive,
                      trailing: IconButton(
                        onPressed: () =>
                            scope.questions.removeCustomPack(category.id),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.inkSoft,
                        ),
                        tooltip: 'Remove pack',
                      ),
                      onTap: () {},
                    ),
                ],
                const SizedBox(height: 30),
                const SectionHeader('Danger zone'),
                OutlinedButton(
                  onPressed: _busy ? null : _confirmReset,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.negative,
                    side: const BorderSide(
                      color: AppColors.negative,
                      width: 1.4,
                    ),
                  ),
                  child: const Text('Reset all progress'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _copy(String payload, String message) async {
    await Clipboard.setData(ClipboardData(text: payload));
    _say(message);
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) {
      _say('The clipboard is empty.');
      return;
    }
    _input.text = text;
  }

  Future<void> _importProgress() async {
    setState(() => _busy = true);
    final outcome = await AppScope.of(
      context,
    ).progress.importJson(_input.text);
    if (!mounted) return;
    setState(() => _busy = false);
    _report(outcome);
  }

  Future<void> _importPacks() async {
    setState(() => _busy = true);
    final outcome = await AppScope.of(
      context,
    ).questions.importPacks(_input.text);
    if (!mounted) return;
    setState(() => _busy = false);
    _report(outcome);
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Reset all progress?'),
        content: const Text(
          'Scores, streaks, achievements, bookmarks and the mistake list will '
          'be erased. Question packs are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await AppScope.of(context).progress.resetAll();
    if (!mounted) return;
    _say('Progress reset.');
  }

  void _report(ImportOutcome outcome) {
    _say(outcome.message);
    if (outcome.ok) _input.clear();
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.raised,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: AppColors.inkSoft,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
