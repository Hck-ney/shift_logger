import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/shift_options.dart';
import '../controllers/shift_entry_controller.dart';

const _tagIcons = <String, IconData>{
  'push_cart': Icons.shopping_cart
};

class NotesCard extends StatefulWidget {
  const NotesCard({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  State<NotesCard> createState() => _NotesCardState();
}

class _NotesCardState extends State<NotesCard> {
  late final TextEditingController _text =
      TextEditingController(text: widget.controller.notes);
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(covariant NotesCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the field in sync when a quick tag modifies the notes.
    if (_text.text != widget.controller.notes) {
      _text.value = TextEditingValue(
        text: widget.controller.notes,
        selection:
            TextSelection.collapsed(offset: widget.controller.notes.length),
      );
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.sticky_note_2_outlined,
            title: 'Additional Notes & Handovers',
            trailing: Text(
              '${c.notes.length}/${ShiftOptions.notesMaxLength}',
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final tag in ShiftOptions.quickTags)
                _TagChip(
                  label: tag.label,
                  icon: _tagIcons[tag.iconKey] ?? Icons.label_outline,
                  onTap: () {
                    c.addQuickTag(tag.label);
                    _focus.requestFocus();
                  },
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x14000000),
                    blurRadius: 3,
                    offset: Offset(0, 1)),
              ],
            ),
            child: TextField(
              controller: _text,
              focusNode: _focus,
              onChanged: c.setNotes,
              maxLines: 3,
              maxLength: ShiftOptions.notesMaxLength,
              buildCounter: (context,
                      {required currentLength,
                      required isFocused,
                      required maxLength}) =>
                  null,
              style: AppTextStyles.bodyMd,
              decoration: InputDecoration(
                hintText:
                    'Enter any shift handovers, delays, discrepancies, or operational notes here...',
                hintStyle:
                    AppTextStyles.bodyMd.copyWith(color: AppColors.outline),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(AppSpacing.sm),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainer,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: AppColors.onSurface),
              const SizedBox(width: 4),
              Text(label, style: AppTextStyles.caption),
            ],
          ),
        ),
      ),
    );
  }
}
