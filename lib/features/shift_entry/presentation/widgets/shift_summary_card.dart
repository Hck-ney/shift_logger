import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../controllers/shift_entry_controller.dart';

class ShiftSummaryCard extends StatelessWidget {
  const ShiftSummaryCard({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    final ot = controller.overtime;
    final isDraft = controller.status != SubmissionStatus.submitted;

    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 20, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  formatShiftDate(controller.date),
                  style: AppTextStyles.titleMd,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _StatusChip(isDraft: isDraft),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _Metric(
                    label: 'Scheduled',
                    value:
                        '${ShiftEntryController.scheduledHours.toStringAsFixed(1)} hrs',
                    alignment: CrossAxisAlignment.start,
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Logged Time',
                    value: '${ot.totalHours.toStringAsFixed(1)} hrs',
                    color: AppColors.primary,
                    alignment: CrossAxisAlignment.center,
                  ),
                ),
                Expanded(
                  child: _Metric(
                    label: 'Eligible OT',
                    value: ot.hasOvertime
                        ? '+${ot.overtimeHours.toStringAsFixed(1)} hr'
                        : '0.0 hrs',
                    color: ot.hasOvertime
                        ? AppColors.tertiaryContainer
                        : AppColors.onSurfaceVariant,
                    alignment: CrossAxisAlignment.end,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.alignment,
    this.color = AppColors.onSurface,
  });

  final String label;
  final String value;
  final Color color;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(label,
            style: AppTextStyles.caption
                .copyWith(color: AppColors.onSurfaceVariant)),
        Text(
          value,
          style: AppTextStyles.labelNumericMd
              .copyWith(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isDraft});
  final bool isDraft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulsingDot(
            color: isDraft
                ? AppColors.secondaryContainer
                : AppColors.tertiaryContainer,
            animate: isDraft,
          ),
          const SizedBox(width: 6),
          Text(
            isDraft ? 'Draft / In Progress' : 'Submitted',
            style: AppTextStyles.caption
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot({required this.color, required this.animate});
  final Color color;
  final bool animate;

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
    lowerBound: 0.4,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate) _anim.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _PulsingDot old) {
    super.didUpdateWidget(old);
    if (widget.animate) {
      if (!_anim.isAnimating) _anim.repeat(reverse: true);
    } else {
      _anim.stop();
      _anim.value = 1;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      ),
    );
  }
}
