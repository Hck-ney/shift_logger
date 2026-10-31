import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/time_formatters.dart';
import '../controllers/shift_entry_controller.dart';

class ActionButtons extends StatelessWidget {
  const ActionButtons({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.status;
    final submitted = status == SubmissionStatus.submitted;
    final submitting = status == SubmissionStatus.submitting;

    final Widget submitIcon = submitting
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
          )
        : Icon(
            submitted ? Icons.check_circle : Icons.assignment_turned_in_outlined,
            size: 20,
          );

    final submitLabel = submitting
        ? 'Transmitting Shift...'
        : submitted
            ? 'Submitted to ${controller.manager?.name ?? ''}'
            : 'Submit Shift for ${formatShiftDate(controller.date)}';

    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: FilledButton.icon(
            onPressed:
                controller.canSubmit && !submitted ? controller.submit : null,
            icon: submitIcon,
            label: Flexible(
              child: Text(submitLabel,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleLg.copyWith(color: Colors.white)),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: submitted ? AppColors.tertiary : AppColors.primary,
              disabledBackgroundColor:
                  submitted ? AppColors.tertiary : AppColors.outlineVariant,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: submitted || submitting ? null : controller.saveDraft,
            icon: Icon(
              controller.draftJustSaved ? Icons.done : Icons.bookmark_outline,
              size: 18,
            ),
            label: Text(
              controller.draftJustSaved ? 'Draft Saved Locally' : 'Save as Draft',
              style: AppTextStyles.titleMd,
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceContainerLowest,
              foregroundColor: AppColors.onSurface,
              elevation: 1,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusLg)),
            ),
          ),
        ),
      ],
    );
  }
}
