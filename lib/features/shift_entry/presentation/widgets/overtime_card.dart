import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/overtime_calculator.dart';
import '../controllers/shift_entry_controller.dart';

class OvertimeCard extends StatelessWidget {
  const OvertimeCard({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    final ot = controller.overtime;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.more_time,
            iconColor: AppColors.primaryContainer,
            title: 'Overtime Calculation',
            trailing: PillBadge(label: 'Automated', radius: 999),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Shift Window & Total',
                  style: AppTextStyles.bodyMd
                      .copyWith(color: AppColors.onSurfaceVariant),
                ),
                const SizedBox(height: 2),
                // Stacked under the label so long times never overflow the row.
                Text(
                  '${formatClock(controller.timeIn)} to '
                      '${formatClock(controller.timeOut)} '
                      '(${ot.totalHours.toStringAsFixed(1)} hrs)',
                  style: AppTextStyles.labelNumericMd,
                ),
                const SizedBox(height: AppSpacing.sm),
                Align(
                  alignment: Alignment.center,
                  child: _OtPill(result: ot),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OtPill extends StatelessWidget {
  const _OtPill({required this.result});
  final OvertimeResult result;

  @override
  Widget build(BuildContext context) {
    final active = result.hasOvertime;
    final fg = active ? AppColors.onPrimary : AppColors.onSurface;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: active ? AppColors.primary : AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      // FittedBox shrinks the content instead of overflowing on narrow screens.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.bolt, size: 18, color: fg),
            const SizedBox(width: 6),
            Text(
              active
                  ? 'OT: ${result.overtimeHours.toStringAsFixed(1)} hr '
                  '(${formatHoursMinutes(result.overtimeHours)})'
                  : '0.0 hrs (No Overtime)',
              style: AppTextStyles.labelNumericMd.copyWith(
                  color: fg, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
