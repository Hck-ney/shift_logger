import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../shift_entry/domain/shift_record.dart';
import '../../../shift_entry/presentation/controllers/shift_entry_controller.dart';
import '../../../shift_entry/presentation/widgets/notes_card.dart';
import '../../../shift_entry/presentation/widgets/overtime_card.dart';
import '../../../shift_entry/presentation/widgets/register_float_card.dart';
import '../../../shift_entry/presentation/widgets/shift_hours_card.dart';
import '../date_label.dart';

/// A blank form for a past day that has no record yet.
/// Pops with `true` once the day has been saved.
class LogPreviousDayPage extends StatefulWidget {
  const LogPreviousDayPage({super.key, required this.date});
  final DateTime date;

  @override
  State<LogPreviousDayPage> createState() => _LogPreviousDayPageState();
}

class _LogPreviousDayPageState extends State<LogPreviousDayPage> {
  late final ShiftEntryController _controller =
      ShiftEntryController(date: widget.date);

  bool _touched = false; // true once the user has changed anything
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The controller only notifies when the user edits something here.
    _controller.addListener(_markTouched);
  }

  void _markTouched() {
    if (!_touched && mounted) setState(() => _touched = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save(RecordStatus status) async {
    if (_saving || !_controller.canSave) return;
    setState(() => _saving = true);
    try {
      await _controller.saveEdits(status);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      _toast('Could not save. Please try again.');
    }
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: Text('${historyDateLabel(widget.date)} has not been saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_touched || _saving,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _confirmLeave() && mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Log previous day', style: AppTextStyles.titleMd),
              Text(
                historyDateLabel(widget.date),
                style: AppTextStyles.caption.copyWith(color: AppColors.secondary),
              ),
            ],
          ),
        ),
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(AppSpacing.margin),
            children: [
              _DateBanner(date: widget.date),
              const SizedBox(height: AppSpacing.md),
              ShiftHoursCard(controller: _controller),
              const SizedBox(height: AppSpacing.md),
              OvertimeCard(controller: _controller),
              const SizedBox(height: AppSpacing.md),
              RegisterFloatCard(controller: _controller),
              const SizedBox(height: AppSpacing.md),
              NotesCard(controller: _controller),
            ],
          ),
        ),
        bottomNavigationBar: Material(
          color: AppColors.surfaceContainerLowest,
          elevation: 8,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) {
                  final canSave = _controller.canSave && !_saving;
                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed:
                              canSave ? () => _save(RecordStatus.draft) : null,
                          child: const Text('Save draft'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        flex: 2,
                        child: FilledButton.icon(
                          onPressed: canSave
                              ? () => _save(RecordStatus.submitted)
                              : null,
                          icon: _saving
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.assignment_turned_in_outlined,
                                  size: 18),
                          label: const Text('Submit shift'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Makes it obvious that this form is NOT for today.
class _DateBanner extends StatelessWidget {
  const _DateBanner({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.history, color: AppColors.secondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Logging a previous day',
                    style: AppTextStyles.titleMd
                        .copyWith(color: AppColors.secondary)),
                Text(
                  'This entry will be saved to ${historyDateLabel(date)}, '
                  'not to today.',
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
