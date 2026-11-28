import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../domain/app_version.dart';
import '../domain/release_info.dart';
import 'update_config.dart';

/// A problem with a readable message for the user.
class UpdateException implements Exception {
  const UpdateException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Thrown inside a download that the user cancelled.
class UpdateCancelled implements Exception {
  const UpdateCancelled();
}

class CancelToken {
  bool cancelled = false;
}

/// 26214400 -> "25.0 MB"
String formatBytes(int bytes) =>
    '${(bytes / 1048576).toStringAsFixed(1)} MB';

/// Looks for a new release on GitHub, downloads it, and asks Android to
/// install it. The Android side is in MainActivity.java.
class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _channel = MethodChannel('shiftlog/update');

  bool get isSupported => Platform.isAndroid;

  /// The version of the app that is running now, e.g. "1.0.1".
  Future<String> installedVersion() async {
    if (!isSupported) return '0.0.0';
    try {
      final v = await _channel.invokeMethod<String>('appVersion');
      return v ?? '0.0.0';
    } on MissingPluginException {
      return '0.0.0';
    } on PlatformException {
      return '0.0.0';
    }
  }

  /// Asks GitHub for the latest release and compares it with this app.
  Future<UpdateCheckResult> check() async {
    if (!isSupported) {
      return UpdateCheckResult.failed('Updates are only available on Android.');
    }
    if (UpdateConfig.isPlaceholder) {
      return UpdateCheckResult.failed(
          'The releases repository is not set yet. Edit update_config.dart.');
    }

    try {
      final response = await _client.get(
        Uri.https(
          'api.github.com',
          '/repos/${UpdateConfig.owner}/${UpdateConfig.repo}/releases/latest',
        ),
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'ShiftLog-App',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 404) {
        return UpdateCheckResult.failed(
            'No release found. Check the repository name, and that it is public.');
      }
      if (response.statusCode == 403 || response.statusCode == 429) {
        return UpdateCheckResult.failed(
            'GitHub is limiting requests right now. Try again in a while.');
      }
      if (response.statusCode != 200) {
        return UpdateCheckResult.failed(
            'GitHub answered with an error (${response.statusCode}).');
      }

      final release = ReleaseInfo.fromGithubJson(
          jsonDecode(response.body) as Map<String, dynamic>);
      if (release == null) {
        return UpdateCheckResult.failed(
            'The latest release has no APK file attached.');
      }

      final installed = await installedVersion();
      return AppVersion.isNewer(release.version, installed)
          ? UpdateCheckResult.available(installed, release)
          : UpdateCheckResult.upToDate(installed);
    } on SocketException {
      return UpdateCheckResult.failed('No internet connection.');
    } on TimeoutException {
      return UpdateCheckResult.failed('The connection timed out. Try again.');
    } on FormatException {
      return UpdateCheckResult.failed('GitHub sent a reply the app could not read.');
    } catch (_) {
      return UpdateCheckResult.failed('Could not check for updates.');
    }
  }

  Future<Directory> _updatesDir() async {
    // Android's cache folder: the FileProvider in the manifest shares exactly
    // this "updates" sub-folder with the installer.
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Removes APK files left from an earlier update.
  Future<void> cleanupOldDownloads() async {
    try {
      final dir = await _updatesDir();
      await for (final entity in dir.list()) {
        if (entity is File) await entity.delete();
      }
    } catch (_) {}
  }

  /// Downloads the release APK. [onProgress] reports bytes received and the
  /// total size. Throws [UpdateException] with a readable message, or
  /// [UpdateCancelled] if [cancel] was set.
  Future<File> download(
    ReleaseInfo release, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancel,
  }) async {
    final dir = await _updatesDir();
    final file = File('${dir.path}/shiftlog-update.apk');
    if (await file.exists()) await file.delete();

    final http.StreamedResponse response;
    try {
      response = await _client
          .send(http.Request('GET', Uri.parse(release.assetUrl)))
          .timeout(const Duration(seconds: 30));
    } on SocketException {
      throw const UpdateException('No internet connection.');
    } on TimeoutException {
      throw const UpdateException('The connection timed out. Try again.');
    }
    if (response.statusCode != 200) {
      throw UpdateException(
          'The download failed (error ${response.statusCode}).');
    }

    final total = response.contentLength ?? release.assetSize;
    final sink = file.openWrite();
    var received = 0;
    try {
      // The timeout catches a download that has stalled.
      await for (final chunk
          in response.stream.timeout(const Duration(seconds: 30))) {
        if (cancel?.cancelled ?? false) throw const UpdateCancelled();
        sink.add(chunk);
        received += chunk.length;
        onProgress(received, total);
      }
      await sink.flush();
      await sink.close();
    } on SocketException {
      await _discard(sink, file);
      throw const UpdateException('The connection was lost during the download.');
    } on TimeoutException {
      await _discard(sink, file);
      throw const UpdateException('The download stalled. Check your connection.');
    } catch (_) {
      await _discard(sink, file);
      rethrow;
    }

    // A half-finished file must never reach the installer.
    if (release.assetSize > 0 && received != release.assetSize) {
      await file.delete();
      throw const UpdateException('The download was incomplete. Please try again.');
    }
    return file;
  }

  Future<void> _discard(IOSink sink, File file) async {
    try {
      await sink.close();
    } catch (_) {}
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  /// True if Android lets ShiftLog install apps ("Install unknown apps").
  Future<bool> canInstall() async {
    try {
      return await _channel.invokeMethod<bool>('canInstall') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Opens Android's "Install unknown apps" screen for ShiftLog.
  Future<void> openInstallSettings() async {
    try {
      await _channel.invokeMethod<bool>('openInstallSettings');
    } on MissingPluginException {
      // nothing to open
    }
  }

  /// Opens Android's installer for [apk]. Returns false if it could not open.
  Future<bool> install(File apk) async {
    try {
      return await _channel
              .invokeMethod<bool>('installApk', {'path': apk.path}) ??
          false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
