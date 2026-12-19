import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../shift_entry/data/shift_record_store.dart';
import '../../../shift_entry/domain/shift_record.dart';
import '../date_label.dart';
import 'history_detail_page.dart';
import 'log_previous_day_page.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Every saved day, newest first. Tap a day to open it (read-only),
/// or use the button on top to log a day that was missed.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _store = ShiftRecordStore();
  List<ShiftRecord>? _records;
  String _profileName = '';

  @override
  void initState() {
    super.initState();
    _store.revision.addListener(
        _load); // refresh after any save / edit / restore
    _load();
  }

  @override
  void dispose() {
    _store.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final all = await _store.readAll();
      all.sort((a, b) => b.date.compareTo(a.date));

      final profile = await _store.readProfile();

      if (!mounted) return;

      setState(() {
        _records = all;
        _profileName = profile.name;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to refresh: $e')),
      );
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openRecord(ShiftRecord record) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HistoryDetailPage(record: record),
      ),
    );
  }

  /// Pick a past day. Today and future days can't be chosen: today is
  /// logged on the Shift Entry tab.
  Future<void> _logPreviousDay() async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    final picked = await showDatePicker(
      context: context,
      initialDate: yesterday,
      firstDate: DateTime(2000),
      lastDate: yesterday,
      helpText: 'Which day do you want to log?',
      confirmText: 'Continue',
    );
    if (picked == null || !mounted) return;

    // One record per day: if it already exists, open it instead.
    final existing = await _store.find(ShiftRecord.keyFor(picked));
    if (!mounted) return;
    if (existing != null) {
      _toast('${historyDateLabel(
          picked)} already has a record. Opened it for you.');
      _openRecord(existing);
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => LogPreviousDayPage(date: picked),
      ),
    );
    if (saved == true) _toast('Logged ${historyDateLabel(picked)}');
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    if (records == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin, AppSpacing.md, AppSpacing.margin, 0),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: _logPreviousDay,
              icon: const Icon(Icons.event_available_outlined, size: 20),
              label: const Text('Log a previous day'),
            ),
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: records.isEmpty
                ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 300,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(
                        'No saved days yet.\n'
                            'Submit a shift on the Shift Entry tab, or restore your '
                            'previous records from Profile → Backup & Restore → Restore.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyMd.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            )
                : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.margin),
              itemCount: records.length,
              separatorBuilder: (context, index) =>
              const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) =>
                  _RecordTile(
                    record: records[i],
                    onTap: () => _openRecord(records[i]),
                    profileName: _profileName,
                  ),
            ),
          ),
        ),

      ],
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile(
      {required this.record, required this.onTap, required this.profileName});

  final ShiftRecord record;
  final VoidCallback onTap;
  final String profileName;

  @override
  Widget build(BuildContext context) {
    final ot = record.overtime;
    final approvers = [record.managerName, record.supervisorName]
        .whereType<String>()
        .join(' & ');

    return Material(
      color: AppColors.surfaceContainerLowest,
      elevation: 1,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(historyDateLabel(record.date),
                        style: AppTextStyles.titleMd),
                    const SizedBox(height: 2),
                    Text(
                      '${formatClock(record.timeIn)} to '
                          '${formatClock(record.timeOut)} '
                          '(${ot.totalHours.toStringAsFixed(1)} hrs)',
                      style: AppTextStyles.labelNumericMd.copyWith(
                          fontSize: 12),
                    ),
                    if (approvers.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        approvers,
                        style: AppTextStyles.caption
                            .copyWith(color: AppColors.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        PillBadge(
                          label: record.isSubmitted ? 'Submitted' : 'Draft',
                          radius: 999,
                          background: record.isSubmitted
                              ? AppColors.surfaceContainerLow
                              : AppColors.surfaceContainerHigh,
                          foreground: record.isSubmitted
                              ? AppColors.tertiaryContainer
                              : AppColors.onSurfaceVariant,
                        ),
                        if (ot.hasOvertime)
                          PillBadge(
                            label: 'OT +${ot.overtimeHours.toStringAsFixed(
                                1)} hr',
                            radius: 999,
                            background: AppColors.primary,
                            foreground: AppColors.onPrimary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text: '$profileName\n'
                          '${DateFormat('MM/dd/yy').format(record.date)}\n'
                          '${formatTime(record.timeIn)}-${formatTime(
                          record.timeOut - ot.overtimeHours)}\n'
                          '${ot.overtimeHours > 0
                          ? (ot.overtimeHours > 1
                          ? '${ot.overtimeHours} hrs ot'
                          : '${ot.overtimeHours} hr ot')
                          : ''}',
                    ),
                  );

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Shift details copied')),
                  );
                },
                icon: const Icon(Icons.copy),
                tooltip: 'Copy shift details',
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
