/// WHERE THE APP LOOKS FOR NEW VERSIONS.
///
/// Replace the two placeholders with your PUBLIC releases repository, the one
/// that holds only the release APKs, e.g. github.com/marquez/shiftlog-releases
///
abstract final class UpdateConfig {
  static const owner = 'Hck-ney';
  static const repo = 'shift_logger';

  static bool get isPlaceholder =>
      owner.startsWith('YOUR_') || repo.startsWith('YOUR_');
}
