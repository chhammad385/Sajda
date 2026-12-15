import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models/quran_record.dart';
import '../../data/models/tahajjud_record.dart';
import '../../state/day_actions.dart';
import 'ui.dart';

Future<void> showQuranEditor(
  BuildContext context,
  WidgetRef ref, {
  required String dateKey,
  required QuranRecord? existing,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _QuranEditor(dateKey: dateKey, existing: existing),
  );
}

Future<void> showTahajjudEditor(
  BuildContext context,
  WidgetRef ref, {
  required String dateKey,
  required TahajjudRecord? existing,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TahajjudEditor(dateKey: dateKey, existing: existing),
  );
}

class _CompletedToggle extends StatelessWidget {
  final bool? completed; // null => nothing selected yet
  final ValueChanged<bool> onChanged;
  const _CompletedToggle({required this.completed, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _mini(
            context,
            'Completed',
            Icons.check_circle_outline,
            AppColors.prayed,
            completed == true,
            () => onChanged(true),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _mini(
            context,
            'Not completed',
            Icons.cancel_outlined,
            AppColors.notPrayed,
            completed == false,
            () => onChanged(false),
          ),
        ),
      ],
    );
  }

  Widget _mini(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    bool selected,
    VoidCallback onTap,
  ) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.16) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected
                ? color
                : Theme.of(context).colorScheme.outline.withValues(alpha: 0.4),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? color : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuranEditor extends ConsumerStatefulWidget {
  final String dateKey;
  final QuranRecord? existing;
  const _QuranEditor({required this.dateKey, required this.existing});
  @override
  ConsumerState<_QuranEditor> createState() => _QuranEditorState();
}

class _QuranEditorState extends ConsumerState<_QuranEditor> {
  bool? _completed;
  late final TextEditingController _pages;
  late final TextEditingController _minutes;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _completed = widget.existing?.completed;
    _pages = TextEditingController(
      text: widget.existing?.pages?.toString() ?? '',
    );
    _minutes = TextEditingController(
      text: widget.existing?.minutes?.toString() ?? '',
    );
    _note = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _pages.dispose();
    _minutes.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_completed == null) return;
    await ref
        .read(dayActionsProvider)
        .setQuran(
          widget.dateKey,
          completed: _completed!,
          pages: int.tryParse(_pages.text),
          minutes: int.tryParse(_minutes.text),
          note: _note.text,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quran recitation',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.md),
            _CompletedToggle(
              completed: _completed,
              onChanged: (v) => setState(() => _completed = v),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('quran-pages'),
                    controller: _pages,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Pages (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: TextField(
                    key: const ValueKey('quran-minutes'),
                    controller: _minutes,
                    autocorrect: false,
                    enableSuggestions: false,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Minutes (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('quran-note'),
              controller: _note,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (widget.existing != null)
                  TextButton.icon(
                    onPressed: () async {
                      await ref
                          .read(dayActionsProvider)
                          .clearQuran(widget.dateKey);
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.undo),
                    label: const Text('Clear'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _completed == null ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TahajjudEditor extends ConsumerStatefulWidget {
  final String dateKey;
  final TahajjudRecord? existing;
  const _TahajjudEditor({required this.dateKey, required this.existing});
  @override
  ConsumerState<_TahajjudEditor> createState() => _TahajjudEditorState();
}

class _TahajjudEditorState extends ConsumerState<_TahajjudEditor> {
  bool? _completed;
  late final TextEditingController _minutes;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _completed = widget.existing?.completed;
    _minutes = TextEditingController(
      text: widget.existing?.minutes?.toString() ?? '',
    );
    _note = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _minutes.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_completed == null) return;
    await ref
        .read(dayActionsProvider)
        .setTahajjud(
          widget.dateKey,
          completed: _completed!,
          minutes: int.tryParse(_minutes.text),
          note: _note.text,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md + bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tahajjud',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.md),
            _CompletedToggle(
              completed: _completed,
              onChanged: (v) => setState(() => _completed = v),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('tahajjud-minutes'),
              controller: _minutes,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Minutes (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('tahajjud-note'),
              controller: _note,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
              minLines: 1,
              maxLines: 3,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                if (widget.existing != null)
                  TextButton.icon(
                    onPressed: () async {
                      await ref
                          .read(dayActionsProvider)
                          .clearTahajjud(widget.dateKey);
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.undo),
                    label: const Text('Clear'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _completed == null ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.sm),
              child: InfoNote(
                'Tahajjud is tracked separately and is never part of the five obligatory prayers\' percentage.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
