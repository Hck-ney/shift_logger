import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/manager.dart';
import '../../domain/shift_options.dart';
import '../../domain/supervisor.dart';
import '../controllers/shift_entry_controller.dart';
import '../../domain/overtime_calculator.dart';

class ShiftHoursCard extends StatelessWidget {
  const ShiftHoursCard({super.key, required this.controller});

  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    final needsApprover = controller.requireApprover && !controller.hasApprover;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.schedule,
            iconSize: 22,
            title: 'Shift Hours',
            titleStyle: AppTextStyles.headlineSm,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Time In',
                  required: true,
                  child: AppDropdownField<double>(
                    value: controller.timeIn,
                    onChanged: controller.setTimeIn,
                    items: [
                      for (final t in ShiftOptions.timeInOptions)
                        DropdownMenuItem(value: t, child: _TimeLabel(t)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: LabeledField(
                  label: 'Time Out',
                  required: true,
                  child: AppDropdownField<double>(
                    value: controller.timeOut,
                    onChanged: controller.setTimeOut,
                    items: [
                      for (final t in ShiftOptions.timeOutOptions)
                        DropdownMenuItem(value: t, child: _TimeLabel(t)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Lunch Break',
            helper: Text(
              'Overtime counts after '
                  '${OvertimeCalculator.standardWorkHours.toStringAsFixed(
                  0)} hours '
                  'of work (break not included)',
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.onSurfaceVariant),
            ),
            child: AppDropdownField<double>(
              value: controller.breakHours,
              onChanged: controller.setBreakHours,
              items: [
                for (final b in ShiftOptions.breakOptions)
                  DropdownMenuItem(
                    value: b,
                    child: Text(_breakLabel(b),
                        style: AppTextStyles.labelNumericMd),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Manager Approver',
            required: needsApprover,
            child: AppDropdownField<Manager?>(
              value: controller.manager,
              hint: 'Select Manager...',
              onChanged: controller.setManager,
              items: [
                DropdownMenuItem<Manager?>(
                  value: null,
                  child: Text('None',
                      style: AppTextStyles.bodyMd
                          .copyWith(color: AppColors.onSurfaceVariant)),
                ),
                for (final m in Manager.all)
                  DropdownMenuItem<Manager?>(
                    value: m,
                    child: Text(m.displayName,
                        style: AppTextStyles.bodyMd,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Supervisor',
            required: needsApprover,
            helper: needsApprover
                ? Text(
              'Fill in at least one: Manager Approver or Supervisor',
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.error),
            )
                : !controller.requireApprover
                ? Text(
              'Manager and Supervisor are optional for previous days',
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.onSurfaceVariant),
            )
                : null,
            child: AppDropdownField<Supervisor?>(
              value: controller.supervisor,
              hint: 'Select Supervisor...',
              onChanged: controller.setSupervisor,
              items: [
                DropdownMenuItem<Supervisor?>(
                  value: null,
                  child: Text('None',
                      style: AppTextStyles.bodyMd
                          .copyWith(color: AppColors.onSurfaceVariant)),
                ),
                for (final s in Supervisor.all)
                  DropdownMenuItem<Supervisor?>(
                    value: s,
                    child: Text(s.displayName,
                        style: AppTextStyles.bodyMd,
                        overflow: TextOverflow.ellipsis),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "5:00 PM (17:00)": the 12-hour time, then the 24-hour (military) time
/// in a lighter shade. Shrinks slightly on narrow screens instead of
/// overflowing the dropdown.
class _TimeLabel extends StatelessWidget {
  const _TimeLabel(this.hours);

  /// Decimal hours, e.g. 17.5 = 5:30 PM.
  final double hours;

  String get _military {
    final h = hours.floor();
    final m = ((hours - h) * 60).round();
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final base = AppTextStyles.labelNumericMd;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: formatClock(hours), style: base),
            TextSpan(
              text: ' ($_military)',
              style: base.copyWith(
                color: AppColors.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

String _breakLabel(double hours) {
  final whole = hours == hours.roundToDouble();
  final n = whole ? hours.toInt().toString() : hours.toString();
  return '$n ${hours == 1 ? 'hour' : 'hours'}';
}