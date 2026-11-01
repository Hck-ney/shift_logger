import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';

/// Shown until the user allows file access.
class StorageAccessCard extends StatelessWidget {
  const StorageAccessCard({super.key, required this.onAllow});
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            icon: Icons.folder_open,
            iconSize: 22,
            title: 'Keep your records after reinstall',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Allow file access so ShiftLog can keep its records in '
            'Documents/ShiftLog. That folder stays on your phone even if '
            'the app is uninstalled, and the app picks it up again when you '
            'reinstall.',
            style: AppTextStyles.bodySm
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onAllow,
              icon: const Icon(Icons.lock_open, size: 18),
              label: const Text('Allow file access'),
            ),
          ),
        ],
      ),
    );
  }
}
