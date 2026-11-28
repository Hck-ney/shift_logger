import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../data/update_service.dart';
import '../../domain/release_info.dart';
import '../pages/update_progress_page.dart';

/// "App updates": shows the installed version and a Check for updates button.
class UpdateCard extends StatefulWidget {
  const UpdateCard({super.key});

  @override
  State<UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends State<UpdateCard> {
  final _service = UpdateService();
  String? _installed;
  bool _checking = false;
  String? _message;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _service.installedVersion().then((v) {
      if (mounted) setState(() => _installed = v);
    });
    _service.cleanupOldDownloads(); // removes the APK from a previous update
  }

  Future<void> _check() async {
    setState(() {
      _checking = true;
      _message = null;
    });
    final result = await _service.check();
    if (!mounted) return;
    setState(() => _checking = false);

    switch (result.kind) {
      case UpdateCheckKind.failed:
        setState(() {
          _message = result.message;
          _isError = true;
        });
      case UpdateCheckKind.upToDate:
        setState(() {
          _message = 'You\u2019re up to date (version ${result.installedVersion}).';
          _isError = false;
        });
      case UpdateCheckKind.available:
        await _confirmAndUpdate(result.release!, result.installedVersion);
    }
  }

  Future<void> _confirmAndUpdate(ReleaseInfo release, String installed) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Update available'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ShiftLog $installed \u2192 ${release.version}',
                style: AppTextStyles.titleMd,
              ),
              if (release.plainNotes.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text('What\u2019s new', style: AppTextStyles.titleMd),
                const SizedBox(height: AppSpacing.xs),
                Text(release.plainNotes, style: AppTextStyles.bodySm),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                '${release.assetSize > 0 ? 'Download size: ${formatBytes(release.assetSize)}. ' : ''}'
                'Your records and profile stay on your phone.',
                style: AppTextStyles.caption
                    .copyWith(color: AppColors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (go == true && mounted) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => UpdateProgressPage(release: release),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            icon: Icons.system_update_alt,
            iconSize: 22,
            title: 'App updates',
            titleStyle: AppTextStyles.headlineSm,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            _installed == null
                ? 'ShiftLog'
                : 'ShiftLog version ${_installed == '0.0.0' ? '\u2014' : _installed}',
            style: AppTextStyles.bodyMd
                .copyWith(color: AppColors.onSurfaceVariant),
          ),
          if (_message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _isError ? Icons.error_outline : Icons.check_circle_outline,
                  size: 18,
                  color: _isError ? AppColors.error : AppColors.tertiaryContainer,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _message!,
                    style: AppTextStyles.bodySm.copyWith(
                      color: _isError
                          ? AppColors.error
                          : AppColors.tertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: _checking ? null : _check,
              icon: _checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.refresh, size: 18),
              label: Text(_checking ? 'Checking...' : 'Check for updates'),
            ),
          ),
        ],
      ),
    );
  }
}
