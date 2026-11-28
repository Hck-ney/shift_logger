import 'app_version.dart';

/// The latest GitHub release, reduced to what the updater needs.
class ReleaseInfo {
  const ReleaseInfo({
    required this.tag,
    required this.version,
    required this.notes,
    required this.assetName,
    required this.assetUrl,
    required this.assetSize,
  });

  /// Exactly as on GitHub, e.g. "v1.1.0".
  final String tag;

  /// Clean version, e.g. "1.1.0".
  final String version;

  /// The release description you wrote.
  final String notes;

  final String assetName;
  final String assetUrl;

  /// Size in bytes (0 if GitHub did not say).
  final int assetSize;

  /// The notes without Markdown symbols, ready to show in a dialog.
  String get plainNotes => notes
      .split('\n')
      .map((line) {
        var s = line.trimRight();
        s = s.replaceFirst(RegExp(r'^\s*#{1,6}\s*'), '');
        s = s.replaceFirst(RegExp(r'^\s*[-*]\s+'), '\u2022 ');
        return s.replaceAll('**', '').replaceAll('`', '');
      })
      .join('\n')
      .trim();

  /// Reads GitHub's "latest release" reply. Returns null when the release
  /// has no tag or no APK file attached.
  static ReleaseInfo? fromGithubJson(Map<String, dynamic> json) {
    final tag = json['tag_name'] as String?;
    if (tag == null) return null;

    Map<String, dynamic>? apk;
    for (final asset
        in (json['assets'] as List? ?? const []).whereType<Map<String, dynamic>>()) {
      final name = (asset['name'] as String?) ?? '';
      if (name.toLowerCase().endsWith('.apk')) {
        apk = asset;
        break;
      }
    }
    if (apk == null) return null;

    final url = apk['browser_download_url'] as String?;
    if (url == null) return null;

    return ReleaseInfo(
      tag: tag,
      version: AppVersion.tryParse(tag)?.toString() ?? tag,
      notes: (json['body'] as String?) ?? '',
      assetName: (apk['name'] as String?) ?? 'update.apk',
      assetUrl: url,
      assetSize: (apk['size'] as num?)?.toInt() ?? 0,
    );
  }
}

enum UpdateCheckKind { upToDate, available, failed }

class UpdateCheckResult {
  const UpdateCheckResult._(this.kind, this.installedVersion,
      {this.release, this.message});

  factory UpdateCheckResult.upToDate(String installed) =>
      UpdateCheckResult._(UpdateCheckKind.upToDate, installed);

  factory UpdateCheckResult.available(String installed, ReleaseInfo release) =>
      UpdateCheckResult._(UpdateCheckKind.available, installed,
          release: release);

  factory UpdateCheckResult.failed(String message) =>
      UpdateCheckResult._(UpdateCheckKind.failed, '', message: message);

  final UpdateCheckKind kind;
  final String installedVersion;
  final ReleaseInfo? release;
  final String? message;
}
