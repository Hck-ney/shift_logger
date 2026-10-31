import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Icon + title on the left, optional trailing widget on the right.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor = AppColors.secondary,
    this.iconSize = 20,
    this.titleStyle,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final Color iconColor;
  final double iconSize;
  final TextStyle? titleStyle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: iconSize, color: iconColor),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(title, style: titleStyle ?? AppTextStyles.titleLg),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Small rounded label used as a trailing badge.
class PillBadge extends StatelessWidget {
  const PillBadge({
    super.key,
    required this.label,
    this.background = AppColors.surfaceContainer,
    this.foreground = AppColors.onSurfaceVariant,
    this.radius = 4,
  });

  final String label;
  final Color background;
  final Color foreground;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(label, style: AppTextStyles.caption.copyWith(color: foreground)),
    );
  }
}
