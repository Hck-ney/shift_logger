import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Label (with optional required asterisk) above a form control.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.child,
    this.required = false,
    this.helper,
    this.labelColor = AppColors.onSurfaceVariant,
  });

  final String label;
  final Widget child;
  final bool required;
  final Widget? helper;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTextStyles.titleMd.copyWith(color: labelColor)),
            if (required)
              Text(' *',
                  style: AppTextStyles.titleMd.copyWith(color: AppColors.error)),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        child,
        if (helper != null) ...[
          const SizedBox(height: 2),
          helper!,
        ],
      ],
    );
  }
}
