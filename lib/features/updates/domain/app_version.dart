/// A version like 1.2.3. Compared number by number, so 1.10.0 is newer than
/// 1.9.0 (plain text comparison would get that wrong).
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// Reads "1.2.3", "v1.2.3", "1.2.3+4" or "1.2.3-beta". The build number
  /// and any suffix are ignored. Returns null if there is no number at all.
  static AppVersion? tryParse(String text) {
    final m = RegExp(r'^\s*v?(\d+)(?:\.(\d+))?(?:\.(\d+))?').firstMatch(text);
    if (m == null) return null;
    return AppVersion(
      int.parse(m[1]!),
      int.parse(m[2] ?? '0'),
      int.parse(m[3] ?? '0'),
    );
  }

  /// True only when [remote] is clearly newer than [installed].
  /// Anything unreadable counts as "not newer", so a strange tag can never
  /// trigger an update by mistake.
  static bool isNewer(String remote, String installed) {
    final r = tryParse(remote);
    final i = tryParse(installed);
    if (r == null || i == null) return false;
    return r.compareTo(i) > 0;
  }

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  String toString() => '$major.$minor.$patch';
}
