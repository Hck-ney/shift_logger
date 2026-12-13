import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../shift_entry/domain/shift_record.dart';
import '../../../shift_entry/presentation/controllers/shift_entry_controller.dart';
import '../../../shift_entry/presentation/widgets/notes_card.dart';
import '../../../shift_entry/presentation/widgets/overtime_card.dart';
import '../../../shift_entry/presentation/widgets/register_float_card.dart';
import '../../../shift_entry/presentation/widgets/shift_hours_card.dart';
import '../date_label.dart';

/// One saved day. Opens LOCKED (plain text, no inputs). Tapping Edit swaps
/// in the same form controls used on the Shift Entry screen.
class HistoryDetailPage extends StatefulWidget {
  const HistoryDetailPage({super.key, required this.record});

  final ShiftRecord record;

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  late ShiftRecord _record = widget.record;
  ShiftEntryController? _editor;
  bool _saving = false;

  bool get _editing => _editor != null;

  @override
  void dispose() {
    _editor?.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _startEditing() async {
    final editor = ShiftEntryController(date: _record.date);
    await editor.load(); // fills the form from this day's saved entry
    if (!mounted) {
      editor.dispose();
      return;
    }
    setState(() => _editor = editor);
  }

  void _closeEditor() {
    final editor = _editor;
    setState(() => _editor = null);
    // Dispose after the frame so the old form is gone from the tree first.
    WidgetsBinding.instance.addPostFrameCallback((_) => editor?.dispose());
  }

  Future<void> _save() async {
    final editor = _editor;
    if (editor == null || !editor.canSave || _saving) return;
    setState(() => _saving = true);
    try {
      final saved = await editor.saveEdits(_record.status);
      if (!mounted) return;
      setState(() {
        _record = saved;
        _saving = false;
      });
      _closeEditor();
      _toast('Changes saved');
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _toast('Could not save changes');
    }
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text('Discard changes?'),
            content: const Text('Your edits have not been saved.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep editing'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Discard'),
              ),
            ],
          ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final editor = _editor;

    return PopScope(
      canPop: !_editing,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _confirmDiscard() && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(historyDateLabel(_record.date),
                  style: AppTextStyles.titleMd),
              Text(
                _editing
                    ? 'Editing'
                    : (_record.isSubmitted
                    ? 'Submitted · view only'
                    : 'Draft · view only'),
                style: AppTextStyles.caption.copyWith(
                  color:
                  _editing ? AppColors.primary : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            if (!_editing)
              Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: FilledButton.tonalIcon(
                  onPressed: _startEditing,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              _ModeBanner(editing: _editing),
              const SizedBox(height: AppSpacing.md),
              if (editor == null)
                _ReadOnlyView(record: _record)
              else
                ListenableBuilder(
                  listenable: editor,
                  builder: (context, _) =>
                      Column(
                        children: [
                          ShiftHoursCard(controller: editor),
                          const SizedBox(height: AppSpacing.md),
                          OvertimeCard(controller: editor),
                          const SizedBox(height: AppSpacing.md),
                          RegisterFloatCard(controller: editor),
                          const SizedBox(height: AppSpacing.md),
                          NotesCard(controller: editor),
                        ],
                      ),
                ),
            ],
          ),
        ),

        bottomNavigationBar: editor == null
            ? null
            : _EditBar(
          editor: editor,
          saving: _saving,
          onCancel: _closeEditor,
          onSave: _save,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- banner

class _ModeBanner extends StatelessWidget {
  const _ModeBanner({required this.editing});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    final color = editing ? AppColors.primary : AppColors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: editing
            ? AppColors.primary.withValues(alpha: 0.08)
            : AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(editing ? Icons.edit : Icons.lock_outline, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(editing ? 'Editing this record' : 'View only',
                    style: AppTextStyles.titleMd.copyWith(color: color)),
                Text(
                  editing
                      ? 'Nothing changes until you tap Save changes.'
                      : 'This record is locked. Tap Edit to change it.',
                  style: AppTextStyles.bodySm
                      .copyWith(color: AppColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------- edit bar

class _EditBar extends StatelessWidget {
  const _EditBar({
    required this.editor,
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  final ShiftEntryController editor;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: ListenableBuilder(
            listenable: editor,
            builder: (context, _) =>
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving ? null : onCancel,
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: editor.canSave && !saving ? onSave : null,
                        icon: saving
                            ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: const Text('Save changes'),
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

// ------------------------------------------------------ read-only view

class _ReadOnlyView extends StatelessWidget {
  const _ReadOnlyView({required this.record});

  final ShiftRecord record;

  String _money(double v) => '₱${v.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final ot = record.overtime;
    final updated = record.updatedAt;

    return Column(
      children: [
        _LockedCard(
          icon: Icons.schedule,
          title: 'Shift Hours & Roster',
          rows: [
            _Row('Time In', formatClock(record.timeIn), mono: true),
            _Row('Time Out', formatClock(record.timeOut), mono: true),
            _Row(
                'Total', '${ot.totalHours.toStringAsFixed(1)} hrs', mono: true),
            _Row(
                'Break', '${ot.breakHours.toStringAsFixed(1)} hrs', mono: true),
            _Row('Worked', '${ot.workedHours.toStringAsFixed(1)} hrs',
                mono: true),
            _Row(
              'Overtime',
              ot.hasOvertime
                  ? '(${formatHoursMinutes(ot.overtimeHours)})'
                  : 'None',
              mono: true,
            ),
            _Row('Manager Approver', record.managerName ?? '—'),
            _Row('Supervisor', record.supervisorName ?? '—'),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        _LockedCard(
          icon: Icons.point_of_sale,
          title: 'Register Float / Drawer',
          rows: [
            _Row('Short', _money(record.shortAmount), mono: true),
            _Row('Over', _money(record.overAmount), mono: true),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                icon: Icons.sticky_note_2_outlined,
                title: 'Notes & Handovers',
                trailing: _LockIcon(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                record.notes
                    .trim()
                    .isEmpty ? 'No notes' : record.notes,
                style: AppTextStyles.bodyMd.copyWith(
                  color: record.notes
                      .trim()
                      .isEmpty
                      ? AppColors.outline
                      : AppColors.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Last saved ${formatShiftDate(updated)} · '
              '${formatClock(updated.hour + updated.minute / 60)}',
          style:
          AppTextStyles.caption.copyWith(color: AppColors.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _LockIcon extends StatelessWidget {
  const _LockIcon();

  @override
  Widget build(BuildContext context) =>
      const Icon(Icons.lock_outline, size: 16, color: AppColors.outline);
}

class _Row {
  const _Row(this.label, this.value, {this.mono = false});

  final String label;
  final String value;
  final bool mono;
}

/// A card of plain label/value rows. Deliberately no boxes or arrows, so it
/// can't be mistaken for an input.
class _LockedCard extends StatelessWidget {
  const _LockedCard(
      {required this.icon, required this.title, required this.rows});

  final IconData icon;
  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          SectionHeader(
            icon: icon,
            title: title,
            trailing: const _LockIcon(),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: AppColors.outlineVariant.withValues(alpha: 0.5),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(rows[i].label,
                      style: AppTextStyles.bodyMd
                          .copyWith(color: AppColors.onSurfaceVariant)),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.right,
                      style: rows[i].mono
                          ? AppTextStyles.labelNumericMd
                          : AppTextStyles.titleMd,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
