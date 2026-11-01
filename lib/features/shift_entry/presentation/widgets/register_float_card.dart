import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../controllers/shift_entry_controller.dart';

class RegisterFloatCard extends StatelessWidget {
  const RegisterFloatCard({super.key, required this.controller});
  final ShiftEntryController controller;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.point_of_sale,
            iconSize: 22,
            title: 'Register Float / Drawer',
            titleStyle: AppTextStyles.headlineSm,
            trailing: const PillBadge(
              label: 'Till #2',
              foreground: AppColors.tertiaryContainer,
              background: AppColors.surfaceContainerLow,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Record any drawer discrepancy or float variance at end of shift.',
            style: AppTextStyles.caption
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: 'Short (\$)',
                  labelColor: AppColors.onSurface,
                  helper: Text('Cash shortage amount',
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.onSurfaceVariant)),
                  child: _MoneyField(
                    value: controller.drawerShort,
                    onChanged: controller.setDrawerShort,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: LabeledField(
                  label: 'Over (\$)',
                  labelColor: AppColors.onSurface,
                  helper: Text('Cash surplus amount',
                      style: AppTextStyles.caption
                          .copyWith(color: AppColors.onSurfaceVariant)),
                  child: _MoneyField(
                    value: controller.drawerOver,
                    onChanged: controller.setDrawerOver,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Stateful so a restored draft can fill the field after first build.
class _MoneyField extends StatefulWidget {
  const _MoneyField({required this.value, required this.onChanged});
  final double value;
  final ValueChanged<String> onChanged;

  @override
  State<_MoneyField> createState() => _MoneyFieldState();
}

class _MoneyFieldState extends State<_MoneyField> {
  late final TextEditingController _text = TextEditingController(
    text: widget.value == 0 ? '' : widget.value.toString(),
  );

  @override
  void didUpdateWidget(covariant _MoneyField old) {
    super.didUpdateWidget(old);
    final typed = double.tryParse(_text.text) ?? 0;
    if (typed != widget.value) {
      _text.text = widget.value == 0 ? '' : widget.value.toString();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1)),
        ],
      ),
      child: TextField(
        controller: _text,
        onChanged: widget.onChanged,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
        ],
        style: AppTextStyles.labelNumericMd,
        decoration: InputDecoration(
          hintText: '0',
          hintStyle:
              AppTextStyles.labelNumericMd.copyWith(color: AppColors.outline),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Text('\$',
                style: AppTextStyles.labelNumericMd
                    .copyWith(color: AppColors.onSurfaceVariant)),
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        ),
      ),
    );
  }
}
