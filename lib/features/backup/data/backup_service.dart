import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class BackupService {
  static const _channel = MethodChannel('shiftlog/backup');

  static const backupFileName = 'shiftlog_backup.json';

  /// Public-folder backup is implemented for Android only.
  bool get canBackup => Platform.isAndroid;

  /// Returns true when the copy was written.
  Future<bool> backup(String json) async {
    if (!canBackup) return false;
    try {
      final ok = await _channel.invokeMethod<bool>('saveToDocuments', {
        'fileName': backupFileName,
        'content': json,
      });
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('Backup PlatformException: ${e.code} ${e.message}');
      return false;
    } on MissingPluginException {
      debugPrint('Backup: native channel not found. MainActivity code is not '
          'in the running app (or the app was only hot restarted).');
      return false;
    }
  }

  /// Opens the system file picker. Returns the file's text, or null if the
  /// user cancels.
  Future<String?> pickBackupText() async {
    // FileType.any: some Android pickers grey out .json files. The content
    // is validated after reading, so nothing is lost by not filtering.
    final file = await FilePicker.pickFile(type: FileType.any);
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    return utf8.decode(bytes);
  }
}
