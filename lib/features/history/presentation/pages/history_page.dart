import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../shift_entry/data/shift_record_store.dart';
import '../../../shift_entry/domain/shift_record.dart';
import '../date_label.dart';
import 'history_detail_page.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final _store = ShiftRecordStore();
  List<ShiftRecord>? _records;

  @override
  void initState() {
    super.initState();
    _store.revision.addListener(_load); // refresh after any save / edit / restore
    _load();
  }

  @override
  void dispose() {
    _store.revision.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final all = await _store.readAll();
    all.sort((a, b) => b.date.compareTo(a.date));
    if (!mounted) return;
    setState(() => _records = all);
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    if (records == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            'No saved days yet.\nSubmit a shift or save a draft on the '
            'Shift Entry tab and it will show up here.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMd
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.margin),
      itemCount: records.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) => _RecordTile(
        record: records[i],
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => HistoryDetailPage(record: records[i]),
          ),
        ),
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record, required this.onTap});
  final ShiftRecord record;
  final VoidCallback onTap;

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
                      style: AppTextStyles.labelNumericMd.copyWith(fontSize: 12),
                    ),
                    if (approvers.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(approvers,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.onSurfaceVariant)),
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
                            label: 'OT +${ot.overtimeHours.toStringAsFixed(1)} hr',
                            radius: 999,
                            background: AppColors.primary,
                            foreground: AppColors.onPrimary,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.outline),
            ],
          ),
        ),
      ),
    );
  }
}
