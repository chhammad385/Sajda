import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models/prayer_record.dart';
import '../../state/day_actions.dart';
import 'ui.dart';

/// Compact row showing a prayer, its calculated time, and recorded status.
/// Tapping opens the editor.
class PrayerTile extends StatelessWidget {
  final PrayerName prayer;
  final String? timeLabel;
  final PrayerRecord? record;
  final VoidCallback onTap;

  const PrayerTile({
    super.key,
    required this.prayer,
    required this.record,
    required this.onTap,
    this.timeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final status = record;
    final Color accent;
    final IconData glyph;
    final Widget badge;
    if (status == null) {
      accent = AppColors.unrecorded;
      glyph = Icons.add_rounded;
      badge = const StatusBadge(
        'Unrecorded',
        AppColors.unrecorded,
        icon: Icons.radio_button_unchecked,
      );
    } else if (status.isPrayed) {
      accent = AppColors.prayed;
      glyph = Icons.check_rounded;
      final method = status.method;
      badge = StatusBadge(
        method == null ? 'Prayed' : 'Prayed · ${method.shortLabel}',
        AppColors.prayed,
        icon: Icons.check_circle,
      );
    } else {
      accent = AppColors.notPrayed;
      glyph = Icons.close_rounded;
      badge = const StatusBadge(
        'Not prayed',
        AppColors.notPrayed,
        icon: Icons.highlight_off,
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(glyph, size: 18, color: accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(prayer.label, style: AppText.bodyStrong),
                  if (timeLabel != null)
                    Text(
                      timeLabel!,
                      style: AppText.caption.copyWith(
                        color: context.onSoft,
                        fontFeatures: AppText.num.fontFeatures,
                      ),
                    ),
                ],
              ),
            ),
            badge,
          ],
        ),
      ),
    );
  }
}

/// Opens the prayer editor as a modal bottom sheet.
Future<void> showPrayerEditor(
  BuildContext context,
  WidgetRef ref, {
  required String dateKey,
  required PrayerName prayer,
  required PrayerRecord? existing,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) =>
        _PrayerEditor(dateKey: dateKey, prayer: prayer, existing: existing),
  );
}

class _PrayerEditor extends ConsumerStatefulWidget {
  final String dateKey;
  final PrayerName prayer;
  final PrayerRecord? existing;
  const _PrayerEditor({
    required this.dateKey,
    required this.prayer,
    required this.existing,
  });

  @override
  ConsumerState<_PrayerEditor> createState() => _PrayerEditorState();
}

class _PrayerEditorState extends ConsumerState<_PrayerEditor> {
  PrayerStatus? _status;
  PrayerMethod? _method;
  Timeliness? _timeliness;
  late final TextEditingController _note;

  @override
  void initState() {
    super.initState();
    _status = widget.existing?.status;
    _method = widget.existing?.method;
    _timeliness = widget.existing?.timeliness;
    _note = TextEditingController(text: widget.existing?.note ?? '');
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_status == null) return;
    await ref
        .read(dayActionsProvider)
        .setPrayer(
          widget.dateKey,
          widget.prayer,
          status: _status!,
          method: _method,
          timeliness: _timeliness,
          note: _note.text,
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _clear() async {
    await ref
        .read(dayActionsProvider)
        .clearPrayer(widget.dateKey, widget.prayer);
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
              widget.prayer.label,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: AppSpacing.md),
            // Primary outcome
            Row(
              children: [
                Expanded(
                  child: _ChoiceCard(
                    label: 'Prayed',
                    icon: Icons.check_circle_outline,
                    color: AppColors.prayed,
                    selected: _status == PrayerStatus.prayed,
                    onTap: () => setState(() => _status = PrayerStatus.prayed),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ChoiceCard(
                    label: 'Not prayed',
                    icon: Icons.cancel_outlined,
                    color: AppColors.notPrayed,
                    selected: _status == PrayerStatus.notPrayed,
                    onTap: () => setState(() {
                      _status = PrayerStatus.notPrayed;
                      _method = null;
                      _timeliness = null;
                    }),
                  ),
                ),
              ],
            ),
            if (_status == PrayerStatus.prayed) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                'Method (optional)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final m in PrayerMethod.values)
                    ChoiceChip(
                      label: Text(m.label),
                      selected: _method == m,
                      onSelected: (_) =>
                          setState(() => _method = _method == m ? null : m),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'On time or late (optional)',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final t in Timeliness.values)
                    ChoiceChip(
                      label: Text(t.label),
                      selected: _timeliness == t,
                      onSelected: (_) => setState(
                        () => _timeliness = _timeliness == t ? null : t,
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('prayer-note'),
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
                    onPressed: _clear,
                    icon: const Icon(Icons.undo),
                    label: const Text('Clear'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _status == null ? null : _save,
                  child: const Text('Save'),
                ),
              ],
            ),
            if (widget.existing == null)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sm),
                child: InfoNote(
                  'Leaving a prayer unrecorded is fine — it is never counted as missed.',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _ChoiceCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.chip),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 16),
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
            const SizedBox(height: 6),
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
