/// What the server decided about this installed build. The app never decides itself.
enum UpdateAction { none, optional, required }

/// A newer build offered by the server.
final class AppUpdate {
  const AppUpdate({
    required this.action,
    required this.versionName,
    required this.buildNumber,
    required this.downloadUrl,
    required this.sha256,
    required this.sizeBytes,
    this.notes = '',
  });

  /// Nothing to install.
  static const none = AppUpdate(
    action: UpdateAction.none,
    versionName: '',
    buildNumber: 0,
    downloadUrl: '',
    sha256: '',
    sizeBytes: 0,
  );

  final UpdateAction action;
  final String versionName;
  final int buildNumber;
  final String downloadUrl;

  /// Lowercase hex digest the downloaded file must match before it is installed.
  final String sha256;
  final int sizeBytes;
  final String notes;

  bool get available => action != UpdateAction.none;
  bool get isRequired => action == UpdateAction.required;
}

enum AppUpdateFailureKind {
  network,

  /// The downloaded file is not the file the server described. It is deleted, never installed.
  integrity,

  /// The system installer could not be opened.
  install,
}

final class AppUpdateFailure implements Exception {
  const AppUpdateFailure(this.kind);
  final AppUpdateFailureKind kind;

  @override
  String toString() => 'AppUpdateFailure(${kind.name})';
}

/// Checks for, downloads and installs app updates.
abstract interface class AppUpdateRepository {
  /// Asks the server about the installed build. Throws [AppUpdateFailure].
  Future<AppUpdate> check();

  /// Downloads and verifies the update; returns the local file path.
  /// [onProgress] receives 0..1. Throws [AppUpdateFailure].
  Future<String> download(AppUpdate update, {void Function(double progress)? onProgress});

  /// Hands the verified file to the system installer. Throws [AppUpdateFailure].
  Future<void> install(String path);
}
