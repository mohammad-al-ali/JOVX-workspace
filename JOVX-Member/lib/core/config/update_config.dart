/// Where in-app updates may be downloaded from. The server names the file; the app only accepts
/// a link under this prefix, so a wrong or tampered answer cannot point the updater elsewhere.
///
/// Override per build with `--dart-define=JOVX_UPDATE_URL_PREFIX=https://...` (must be https).
abstract final class UpdateConfig {
  static const allowedUrlPrefix = String.fromEnvironment(
    'JOVX_UPDATE_URL_PREFIX',
    defaultValue: 'https://github.com/mohammad-al-ali/jovx-releases/releases/download/',
  );
}
