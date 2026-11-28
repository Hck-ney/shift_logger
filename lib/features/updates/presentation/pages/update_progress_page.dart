import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../backup/data/backup_service.dart';
import '../../../shift_entry/data/shift_record_store.dart';
import '../../data/update_service.dart';
import '../../domain/release_info.dart';

enum _Phase { backingUp, downloading, needsPermission, installing, failed }

/// The loading screen: backs up, downloads with a progress bar, then opens
/// Android's installer.
class UpdateProgressPage extends StatefulWidget {
  const UpdateProgressPage({super.key, required this.release});
  final ReleaseInfo release;

  @override
  State<UpdateProgressPage> createState() => _UpdateProgressPageState();
}

class _UpdateProgressPageState extends State<UpdateProgressPage>
    with WidgetsBindingObserver {
  final _service = UpdateService();
  final _cancel = CancelToken();

  _Phase _phase = _Phase.backingUp;
  int _received = 0;
  int _total = 0;
  String _error = '';
  File? _apk;

  bool get _busy =>
      _phase == _Phase.backingUp || _phase == _Phase.downloading;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _run();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_busy) _cancel.cancelled = true;
    super.dispose();
  }

  // Coming back from Android's "install unknown apps" screen: carry on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _phase == _Phase.needsPermission) {
      _continueInstall();
    }
  }

  Future<void> _run() async {
    setState(() {
      _phase = _Phase.backingUp;
      _received = 0;
      _total = widget.release.assetSize;
      _error = '';
    });

    // Last safety copy before the app is replaced. A failure never blocks.
    try {
      await BackupService().backup(await ShiftRecordStore().exportJson());
    } catch (_) {}
    if (!mounted || _cancel.cancelled) return;

    setState(() => _phase = _Phase.downloading);
    try {
      _apk = await _service.download(
        widget.release,
        cancel: _cancel,
        onProgress: (received, total) {
          if (mounted) {
            setState(() {
              _received = received;
              _total = total;
            });
          }
        },
      );
      if (!mounted) return;
      await _continueInstall();
    } on UpdateCancelled {
      // The page is already closing.
    } on UpdateException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong while downloading.');
    }
  }

  Future<void> _continueInstall() async {
    final apk = _apk;
    if (apk == null || !mounted) return;

    if (!await _service.canInstall()) {
      if (mounted) setState(() => _phase = _Phase.needsPermission);
      return;
    }
    if (mounted) setState(() => _phase = _Phase.installing);
    final opened = await _service.install(apk);
    if (!opened) _fail('Could not open the Android installer.');
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.failed;
      _error = message;
    });
  }

  void _close() => Navigator.of(context).pop();

  void _cancelAndClose() {
    _cancel.cancelled = true;
    _close();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // While downloading, use the Cancel button instead of back.
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          title: Text('Updating ShiftLog', style: AppTextStyles.titleMd),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(child: _content()),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    switch (_phase) {
      case _Phase.backingUp:
        return _Centered(
          icon: const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(strokeWidth: 4),
          ),
          title: 'Saving a backup copy',
          message: 'Making sure your records are safe before updating.',
          actions: [
            OutlinedButton(onPressed: _cancelAndClose, child: const Text('Cancel')),
          ],
        );

      case _Phase.downloading:
        final fraction = _total > 0 ? (_received / _total).clamp(0.0, 1.0) : null;
        return _Centered(
          icon: const Icon(Icons.downloading, size: 56, color: AppColors.primary),
          title: 'Downloading version ${widget.release.version}',
          message: _total > 0
              ? '${formatBytes(_received)} of ${formatBytes(_total)} '
                  '\u00b7 ${((fraction ?? 0) * 100).round()}%'
              : formatBytes(_received),
          extra: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: fraction, minHeight: 10),
            ),
          ),
          actions: [
            OutlinedButton(onPressed: _cancelAndClose, child: const Text('Cancel')),
          ],
        );

      case _Phase.needsPermission:
        return _Centered(
          icon: const Icon(Icons.lock_open, size: 56, color: AppColors.primary),
          title: 'Allow ShiftLog to install updates',
          message: 'Android needs your permission once. Turn on '
              '\u201cAllow from this source\u201d, then come back. The update '
              'continues by itself.',
          actions: [
            FilledButton(
              onPressed: _service.openInstallSettings,
              child: const Text('Open settings'),
            ),
            TextButton(onPressed: _close, child: const Text('Close')),
          ],
        );

      case _Phase.installing:
        return _Centered(
          icon: const Icon(Icons.system_update,
              size: 56, color: AppColors.primary),
          title: 'Ready to install',
          message: 'Android is asking you to confirm. Tap Update on the next '
              'screen. ShiftLog closes while it installs; tap Open when it '
              'finishes.',
          actions: [
            FilledButton(
              onPressed: _continueInstall,
              child: const Text('Open installer again'),
            ),
            TextButton(onPressed: _close, child: const Text('Close')),
          ],
        );

      case _Phase.failed:
        return _Centered(
          icon: const Icon(Icons.error_outline, size: 56, color: AppColors.error),
          title: 'Update failed',
          message: _error,
          actions: [
            FilledButton(onPressed: _run, child: const Text('Try again')),
            TextButton(onPressed: _close, child: const Text('Close')),
          ],
        );
    }
  }
}

class _Centered extends StatelessWidget {
  const _Centered({
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
    this.extra,
  });

  final Widget icon;
  final String title;
  final String message;
  final Widget? extra;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon,
        const SizedBox(height: AppSpacing.md),
        Text(title,
            textAlign: TextAlign.center, style: AppTextStyles.headlineSm),
        const SizedBox(height: AppSpacing.sm),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMd.copyWith(color: AppColors.onSurfaceVariant),
        ),
        if (extra != null) extra!,
        const SizedBox(height: AppSpacing.md),
        for (final a in actions)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: SizedBox(width: double.infinity, child: a),
          ),
      ],
    );
  }
}
