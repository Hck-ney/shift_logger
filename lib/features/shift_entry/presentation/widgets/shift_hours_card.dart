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
import '../controllers/shift_entry_controller.dart';

class ShiftHoursCard extends StatelessWidget {
  const ShiftHoursCard({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.schedule,
            iconSize: 22,
            title: 'Shift Hours & Roster',
            titleStyle: AppTextStyles.headlineSm,
            trailing: const PillBadge(label: 'Station #04'),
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
                        DropdownMenuItem(
                          value: t,
                          child: Text(formatClock(t),
                              style: AppTextStyles.labelNumericMd),
                        ),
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
                        DropdownMenuItem(
                          value: t,
                          child: Text(formatClock(t),
                              style: AppTextStyles.labelNumericMd),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Manager Approver',
            required: true,
            helper: Row(
              children: [
                const Icon(Icons.verified_user_outlined,
                    size: 14, color: AppColors.tertiary),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    'Supervisor on duty at North Gate Operations',
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            child: AppDropdownField<Manager>(
              value: controller.manager,
              hint: 'Select Manager...',
              onChanged: controller.setManager,
              items: [
                for (final m in Manager.all)
                  DropdownMenuItem(
                    value: m,
                    child: Text(m.displayName,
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
