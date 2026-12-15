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
    this.requiredAfter,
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

  /// When an optional update becomes required, if the server announced a date.
  final DateTime? requiredAfter;

  bool get available => action != UpdateAction.none;

  /// The download size, rounded up.
  int get megabytes => (sizeBytes / (1024 * 1024)).ceil();

  /// How many whole megabytes [progress] (0..1) of the download are.
  int megabytesAt(double progress) => (progress.clamp(0.0, 1.0) * sizeBytes / (1024 * 1024)).floor();
  bool get isRequired => action == UpdateAction.required;

  /// Whether [other] is the very same offer (same build, same file, same urgency).
  bool sameOfferAs(AppUpdate other) =>
      action == other.action &&
      buildNumber == other.buildNumber &&
      downloadUrl == other.downloadUrl &&
      sha256 == other.sha256 &&
      requiredAfter == other.requiredAfter;
}

enum AppUpdateFailureKind {
  /// The download failed for a reason not listed below (for example the host answered with an error).
  network,

  /// The download host did not answer, or stopped sending, within the time limit.
  timeout,

  /// No connection to the download host.
  offline,

  /// The host sent more than the server announced; the download was stopped.
  tooLarge,

  /// The phone has no room left for the file.
  storage,

  /// The downloaded file is not the file the server described, or is not a build of this app
  /// signed with this app's key. It is deleted, never installed.
  integrity,

  /// The system installer could not be opened.
  install,

  /// The member stopped the download. Not a failure: nothing is counted or shown.
  cancelled;

  /// Whether the bytes downloaded before this are kept on the phone, so the next attempt
  /// continues after them instead of starting again.
  bool get keepsDownload =>
      this == network || this == timeout || this == offline || this == storage || this == cancelled;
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
  ///
  /// A connection that drops or stalls is picked up again without the caller doing anything.
  /// When the download does fail or is stopped, the bytes it brought are kept
  /// ([AppUpdateFailureKind.keepsDownload]) and the next call continues after them.
  Future<String> download(AppUpdate update, {void Function(double progress)? onProgress});

  /// Stops the running download, if any. That download then throws
  /// [AppUpdateFailure] with [AppUpdateFailureKind.cancelled]; what it brought is kept.
  void cancelDownload();

  /// Checks that the file is a build of this app signed with this app's key, then hands it
  /// to the system installer. Throws [AppUpdateFailure].
  Future<void> install(String path);
}

/// Remembers which optional build the user postponed, so it is offered once per build.
abstract interface class PostponedUpdateStore {
  Future<int> read();
  Future<void> write(int buildNumber);
}

/// Opens the offer's download link outside the app: the way out when the in-app install keeps failing.
typedef UpdateLinkOpener = Future<bool> Function(String url);
