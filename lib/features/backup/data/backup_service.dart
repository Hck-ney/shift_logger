import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

/// Copies the records file to Documents/ShiftLog (no permission needed on
/// Android 10+), and lets the user pick a backup file to restore.
class BackupService {
  static const _channel = MethodChannel('shiftlog/backup');

  /// Name of the public copy in Documents/ShiftLog.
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
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false; // MainActivity.kt not updated yet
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
