import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/money_formatters.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_dropdown_field.dart';
import '../../../../core/widgets/labeled_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../backup/data/backup_service.dart';
import '../../../backup/presentation/widgets/backup_card.dart';
import '../../../shift_entry/data/shift_record_store.dart';
import '../../domain/cutoff_calculator.dart';
import '../../domain/user_profile.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _store = ShiftRecordStore();
  final _name = TextEditingController();
  final _rate = TextEditingController();
  final _otRate = TextEditingController();
  final _sss = TextEditingController();
  final _philhealth = TextEditingController();
  final _pagibig = TextEditingController();
  DeductionTiming _sssWhen = DeductionTiming.every;
  DeductionTiming _philhealthWhen = DeductionTiming.every;
  DeductionTiming _pagibigWhen = DeductionTiming.every;

  UserProfile _saved = const UserProfile();
  int _first = 7;
  int _second = 20;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _store.revision.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    _store.revision.removeListener(_reload);
    _name.dispose();
    _rate.dispose();
    _otRate.dispose();
    _sss.dispose();
    _philhealth.dispose();
    _pagibig.dispose();
    super.dispose();
  }

  // ---- form <-> profile ----

  UserProfile get _form => UserProfile(
        name: _name.text.trim(),
        hourlyRate: double.tryParse(_rate.text) ?? 0,
        overtimeRate:
            _otRate.text.trim().isEmpty ? null : double.tryParse(_otRate.text),
        cutoffFirst: _first,
        cutoffSecond: _second,
        sss: Deduction(_amount(_sss), _sssWhen),
        philhealth: Deduction(_amount(_philhealth), _philhealthWhen),
        pagibig: Deduction(_amount(_pagibig), _pagibigWhen),
      );

  bool get _cutoffValid => _first < _second;
  bool get _canSave => _form != _saved && _cutoffValid && !_saving;

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  double _amount(TextEditingController c) => double.tryParse(c.text) ?? 0;

  void _setText(TextEditingController c, String v) {
    if (c.text != v) c.text = v;
  }

  void _fill(UserProfile p) {
    _setText(_name, p.name);
    _setText(_rate, p.hourlyRate == 0 ? '' : _num(p.hourlyRate));
    _setText(_otRate, p.overtimeRate == null ? '' : _num(p.overtimeRate!));
    _first = p.cutoffFirst;
    _second = p.cutoffSecond;
    _setText(_sss, p.sss.amount == 0 ? '' : _num(p.sss.amount));
    _setText(_philhealth,
        p.philhealth.amount == 0 ? '' : _num(p.philhealth.amount));
    _setText(_pagibig, p.pagibig.amount == 0 ? '' : _num(p.pagibig.amount));
    _sssWhen = p.sss.timing;
    _philhealthWhen = p.philhealth.timing;
    _pagibigWhen = p.pagibig.timing;
  }

  Future<void> _reload() async {
    final p = await _store.readProfile();
    if (!mounted) return;
    setState(() {
      final untouched = !_loaded || _form == _saved;
      _saved = p;
      _loaded = true;
      if (untouched) _fill(p); // never overwrite what the user is typing
    });
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (!_canSave) return;
    FocusScope.of(context).unfocus();
    final profile = _form;
    setState(() => _saving = true);
    try {
      await _store.saveProfile(profile);
      // Keep the Documents/ShiftLog copy in step (it includes the profile).
      try {
        await BackupService().backup(await _store.exportJson());
      } catch (_) {}
      if (!mounted) return;
      setState(() => _saved = profile);
      _toast('Profile saved');
    } catch (_) {
      _toast('Could not save your profile');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // ---- UI ----

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());

    const gap = SizedBox(height: AppSpacing.md);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.margin),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        _detailsCard(),
        gap,
        _cutoffCard(),
        gap,
        _deductionsCard(),
        gap,
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: _canSave ? _save : null,
            icon: _saving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.save_outlined, size: 18),
            label: Text(_canSave || _saving ? 'Save profile' : 'Profile saved'),
          ),
        ),
        gap,
        const BackupCard(),
      ],
    );
  }

  Widget _detailsCard() {
    final rate = double.tryParse(_rate.text) ?? 0;
    final otBlank = _otRate.text.trim().isEmpty;
    final ot = double.tryParse(_otRate.text) ?? 0;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.person_outline,
            iconSize: 22,
            title: 'Profile',
            titleStyle: AppTextStyles.headlineSm,
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Name',
            labelColor: AppColors.onSurface,
            child: _InputBox(
              controller: _name,
              hint: 'Your name',
              capitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Pay per hour',
            labelColor: AppColors.onSurface,
            helper: Text('Regular rate, in pesos',
                style: AppTextStyles.caption
                    .copyWith(color: AppColors.onSurfaceVariant)),
            child: _InputBox(
              controller: _rate,
              hint: '0.00',
              prefix: '₱',
              numeric: true,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          LabeledField(
            label: 'Overtime pay per hour (optional)',
            labelColor: AppColors.onSurface,
            helper: Text(
              otBlank
                  ? 'Leave blank to use your pay per hour'
                      '${rate > 0 ? ' (${formatPeso(rate)})' : ''}'
                  : 'Overtime hours are paid at ${formatPeso(ot)} per hour',
              style: AppTextStyles.caption
                  .copyWith(color: AppColors.onSurfaceVariant),
            ),
            child: _InputBox(
              controller: _otRate,
              hint: rate > 0 ? _num(rate) : '0.00',
              prefix: '₱',
              numeric: true,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cutoffCard() {
    final days = [for (var d = 1; d <= 27; d++) d];

    DropdownMenuItem<int> item(int d) => DropdownMenuItem(
          value: d,
          child: Text(ordinal(d), style: AppTextStyles.labelNumericMd),
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.calendar_month_outlined,
            iconSize: 22,
            title: 'Cutoff dates',
            titleStyle: AppTextStyles.headlineSm,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Your pay period closes on these days of every month.',
            style: AppTextStyles.caption
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: 'First cutoff',
                  labelColor: AppColors.onSurface,
                  child: AppDropdownField<int>(
                    value: _first,
                    items: [for (final d in days) item(d)],
                    onChanged: (v) => setState(() => _first = v ?? _first),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: LabeledField(
                  label: 'Second cutoff',
                  labelColor: AppColors.onSurface,
                  child: AppDropdownField<int>(
                    value: _second,
                    items: [for (final d in days) item(d)],
                    onChanged: (v) => setState(() => _second = v ?? _second),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _cutoffValid
                ? 'Periods run the ${ordinal(_second + 1)} to the '
                    '${ordinal(_first)}, and the ${ordinal(_first + 1)} to the '
                    '${ordinal(_second)}.'
                : 'The first cutoff must come before the second.',
            style: AppTextStyles.caption.copyWith(
              color: _cutoffValid ? AppColors.onSurfaceVariant : AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
  Widget _deductionsCard() {
    String timingLabel(DeductionTiming t) {
      switch (t) {
        case DeductionTiming.every:
          return 'Every cutoff';
        case DeductionTiming.first:
          return 'Only the ${ordinal(_first)}';
        case DeductionTiming.second:
          return 'Only the ${ordinal(_second)}';
      }
    }

    Widget row({
      required String label,
      required TextEditingController controller,
      required DeductionTiming timing,
      required ValueChanged<DeductionTiming> onTiming,
    }) {
      return LabeledField(
        label: label,
        labelColor: AppColors.onSurface,
        child: Row(
          children: [
            Expanded(
              flex: 5,
              child: _InputBox(
                controller: controller,
                hint: '0.00',
                prefix: '₱',
                numeric: true,
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 6,
              child: AppDropdownField<DeductionTiming>(
                value: timing,
                items: [
                  for (final t in DeductionTiming.values)
                    DropdownMenuItem(
                      value: t,
                      child: Text(timingLabel(t), style: AppTextStyles.bodyMd),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) onTiming(v);
                },
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.receipt_long_outlined,
            iconSize: 22,
            title: 'Deductions',
            titleStyle: AppTextStyles.headlineSm,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Enter what your payslip deducts, then choose which cutoff it '
                'comes off. These are taken from your estimated payout.',
            style: AppTextStyles.caption
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          row(
            label: 'SSS',
            controller: _sss,
            timing: _sssWhen,
            onTiming: (t) => setState(() => _sssWhen = t),
          ),
          const SizedBox(height: AppSpacing.md),
          row(
            label: 'PhilHealth',
            controller: _philhealth,
            timing: _philhealthWhen,
            onTiming: (t) => setState(() => _philhealthWhen = t),
          ),
          const SizedBox(height: AppSpacing.md),
          row(
            label: 'Pag-IBIG',
            controller: _pagibig,
            timing: _pagibigWhen,
            onTiming: (t) => setState(() => _pagibigWhen = t),
          ),
        ],
      ),
    );
  }
}

/// Same look as the form inputs on the Shift Entry screen.
class _InputBox extends StatelessWidget {
  const _InputBox({
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.prefix,
    this.numeric = false,
    this.capitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String hint;
  final String? prefix;
  final bool numeric;
  final TextCapitalization capitalization;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final style = numeric ? AppTextStyles.labelNumericMd : AppTextStyles.bodyMd;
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
        controller: controller,
        onChanged: onChanged,
        textCapitalization: capitalization,
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.name,
        inputFormatters: numeric
            ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))]
            : null,
        style: style,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: style.copyWith(color: AppColors.outline),
          prefixIcon: prefix == null
              ? null
              : Padding(
                  padding: const EdgeInsets.only(left: 12, right: 4),
                  child: Text(prefix!,
                      style: style.copyWith(color: AppColors.onSurfaceVariant)),
                ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 0, minHeight: 0),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
      ),
    );
  }
}
