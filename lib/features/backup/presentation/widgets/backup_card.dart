import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../shift_entry/data/shift_record_store.dart';
import '../../data/backup_service.dart';
import 'restore_guide_sheet.dart';

class BackupCard extends StatefulWidget {
  const BackupCard({super.key});

  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  final _store = ShiftRecordStore();
  final _service = BackupService();
  bool _busy = false;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _backupNow() async {
    setState(() => _busy = true);
    try {
      final ok = await _service.backup(await _store.exportJson());
      _toast(ok
          ? 'Saved to Documents/ShiftLog/${BackupService.backupFileName}'
          : 'Backup failed');
    } catch (_) {
      _toast('Backup failed');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    setState(() => _busy = true);
    try {
      final text = await _service.pickBackupText();
      if (text == null) return; // cancelled
      final result = await _store.importJson(text);
      _toast(result.changed == 0
          ? 'Nothing new to restore (${result.total} days already here)'
          : 'Restored ${result.changed} of ${result.total} days');
    } on BackupFormatException catch (e) {
      _toast(e.message);
    } catch (_) {
      _toast('Could not read that file');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.cloud_done_outlined,
            iconSize: 22,
            title: 'Backup & Restore',
            trailing: IconButton(
              onPressed: () => showRestoreGuide(context),
              icon: const Icon(Icons.help_outline, size: 22),
              color: AppColors.primary,
              tooltip: 'How to restore your data',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _service.canBackup
                ? 'Each time you save, a copy of all your records is written '
                'to Documents/ShiftLog/${BackupService.backupFileName}. '
                'It stays on your phone if the app is uninstalled. After '
                'reinstalling, tap Restore and choose that file.'
                : 'Choose a ShiftLog backup file to restore your records.',
            style: AppTextStyles.bodySm
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              if (_service.canBackup) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _backupNow,
                    icon: const Icon(Icons.backup_outlined, size: 18),
                    label: const Text('Back up now'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _restore,
                  icon: const Icon(Icons.restore, size: 18),
                  label: const Text('Restore'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
