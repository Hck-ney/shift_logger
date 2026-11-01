import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

/// Permission + location of the public folder that survives an uninstall.
abstract final class StorageAccess {
  /// Only Android has this public-folder behavior. Elsewhere the app falls
  /// back to its private folder.
  static bool get isSupported => Platform.isAndroid;

  static const publicDirPath = '/storage/emulated/0/Documents/ShiftLog';

  static Future<bool> hasAccess() async {
    if (!isSupported) return false;
    // Android 11+: "All files access". Android 10 and below: normal storage.
    return await Permission.manageExternalStorage.isGranted ||
        await Permission.storage.isGranted;
  }

  /// On Android 11+ this opens the system "All files access" screen.
  static Future<bool> request() async {
    if (!isSupported) return false;
    final allFiles = await Permission.manageExternalStorage.request();
    if (allFiles.isGranted) return true;
    return (await Permission.storage.request()).isGranted;
  }
}
