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

class ShiftHoursCard extends StatelessWidget {
  const ShiftHoursCard({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    // Today: only one of Manager / Supervisor is needed, so the required
    // asterisk disappears from both once either is filled in.
    // Previous days: neither is required.
    final needsApprover = controller.requireApprover && !controller.hasApprover;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.schedule,
            iconSize: 22,
            title: 'Shift Hours & Roster',
            titleStyle: AppTextStyles.headlineSm,
            trailing: const _LaneBadge(
              label: 'Lane 8',
              icon: Icons.shopping_cart_outlined,
            ),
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
                    : Row(
                        children: [
                          const Icon(Icons.verified_user_outlined,
                              size: 14, color: AppColors.tertiary),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Supervisor on duty at North Gate Operations',
                              style: AppTextStyles.caption.copyWith(
                                  color: AppColors.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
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

/// Small badge with an icon, used for the lane label in the card header.
class _LaneBadge extends StatelessWidget {
  const _LaneBadge({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
