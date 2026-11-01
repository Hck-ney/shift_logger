import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../controllers/shift_entry_controller.dart';
import '../widgets/action_buttons.dart';
import '../widgets/notes_card.dart';
import '../widgets/overtime_card.dart';
import '../widgets/register_float_card.dart';
import '../widgets/shift_hours_card.dart';
import '../widgets/shift_summary_card.dart';
import '../widgets/storage_access_card.dart';

class ShiftEntryPage extends StatefulWidget {
  const ShiftEntryPage({super.key});

  @override
  State<ShiftEntryPage> createState() => _ShiftEntryPageState();
}

class _ShiftEntryPageState extends State<ShiftEntryPage> {
  late final ShiftEntryController _controller = ShiftEntryController();

  @override
  void initState() {
    super.initState();
    _controller.load(); // fills the form from today's saved entry, if any
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surface,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          const gap = SizedBox(height: AppSpacing.md);
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.margin,
              AppSpacing.md,
              AppSpacing.margin,
              AppSpacing.xl,
            ),
            children: [
              if (_controller.needsStorageAccess) ...[
                StorageAccessCard(onAllow: _controller.requestStorageAccess),
                gap,
              ],
              ShiftSummaryCard(controller: _controller),
              gap,
              ShiftHoursCard(controller: _controller),
              gap,
              OvertimeCard(controller: _controller),
              gap,
              RegisterFloatCard(controller: _controller),
              gap,
              NotesCard(controller: _controller),
              gap,
              ActionButtons(controller: _controller),
            ],
          );
        },
      ),
    );
  }
}
