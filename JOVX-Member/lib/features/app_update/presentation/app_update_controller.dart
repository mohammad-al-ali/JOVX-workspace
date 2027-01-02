import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_update_providers.dart';
import '../domain/app_update.dart';

enum AppUpdateStage { idle, available, downloading, installing, failed }

final class AppUpdateState {
  const AppUpdateState({
    this.stage = AppUpdateStage.idle,
    this.update = AppUpdate.none,
    this.progress = 0,
    this.failure,
    this.failures = 0,
    this.handOffs = 0,
    this.inPage = false,
  });

  /// After this many attempts that did not replace the app, the prompt also offers the browser.
  static const attemptsBeforeBrowser = 2;

  final AppUpdateStage stage;
  final AppUpdate update;

  /// Download progress, 0..1. After a download that was stopped or failed with its bytes kept,
  /// how far it got: the next attempt continues from there.
  final double progress;
  final AppUpdateFailureKind? failure;

  /// Attempts that failed for this offer.
  final int failures;

  /// Times this offer was given to the system installer and the user is still here.
  final int handOffs;

  /// The update page is open and shows this offer itself.
  final bool inPage;

  /// Whether the prompt should be on screen.
  bool get visible => stage != AppUpdateStage.idle && update.available;

  /// A required update cannot be postponed.
  bool get blocking => visible && update.isRequired;

  /// An optional prompt stays away while the update page shows the same offer;
  /// a required one always covers the app.
  bool get prompting => visible && (blocking || !inPage);

  AppUpdateState onPage(bool open) => AppUpdateState(
        stage: stage,
        update: update,
        progress: progress,
        failure: failure,
        failures: failures,
        handOffs: handOffs,
        inPage: open,
      );

  /// The in-app install keeps failing or keeps not happening: also offer the same link in the browser.
  bool get offersBrowser =>
      visible && (failures >= attemptsBeforeBrowser || handOffs >= attemptsBeforeBrowser);
}

/// The answer to a check the member asked for.
enum ManualCheck { upToDate, available, failed }

final appUpdateControllerProvider = NotifierProvider<AppUpdateController, AppUpdateState>(AppUpdateController.new);

class AppUpdateController extends Notifier<AppUpdateState> {
  static const _recheckAfter = Duration(hours: 1);
  DateTime? _checkedAt;
  bool _checking = false;
  bool _starting = false;

  /// The member stopped the running download.
  bool _cancelled = false;

  /// Highest optional build the user postponed in this run, known before the store has saved it.
  int _dismissedBuild = 0;

  /// Whether the update page is open.
  bool _inPage = false;

  @override
  set state(AppUpdateState value) => super.state = value.onPage(_inPage);

  @override
  AppUpdateState build() => const AppUpdateState();

  bool get _busy =>
      _starting || state.stage == AppUpdateStage.downloading || state.stage == AppUpdateStage.installing;

  /// Asks the server whether this build should update. Silent on failure: a failed check
  /// must never get between the user and the app.
  Future<void> check({bool force = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    // The open update page checks for itself.
    if (_checking || _busy || _inPage) return;
    final last = _checkedAt;
    if (!force && last != null && DateTime.now().difference(last) < _recheckAfter) return;
    _checking = true;
    try {
      final update = await ref.read(appUpdateRepositoryProvider).check();
      _checkedAt = DateTime.now();
      // A download or install started, or the page opened, while the server was answering.
      if (_busy || _inPage) return;
      if (!update.available) {
        state = const AppUpdateState();
        return;
      }
      // The in-memory answer is read after the store's: "later" may have been tapped while waiting.
      final postponed =
          !update.isRequired && (await _postponed(update) || update.buildNumber <= _dismissedBuild);
      if (_busy) return;
      if (postponed) {
        state = const AppUpdateState();
        return;
      }
      // The same offer is already on screen: keep its failure message and counter.
      if (state.visible && state.update.sameOfferAs(update)) return;
      state = AppUpdateState(stage: AppUpdateStage.available, update: update);
    } on Object {
      // Keep whatever is shown; the next launch or resume asks again.
    } finally {
      _checking = false;
    }
  }

  /// Asks now, because the member wants to know: no waiting period, and an
  /// offer they postponed earlier is shown again.
  Future<ManualCheck> checkNow() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return ManualCheck.failed;
    if (_busy) return ManualCheck.available;
    try {
      final update = await ref.read(appUpdateRepositoryProvider).check();
      _checkedAt = DateTime.now();
      if (_busy) return ManualCheck.available;
      if (!update.available) {
        state = const AppUpdateState();
        return ManualCheck.upToDate;
      }
      if (!(state.visible && state.update.sameOfferAs(update))) {
        state = AppUpdateState(stage: AppUpdateStage.available, update: update);
      }
      return ManualCheck.available;
    } on Object {
      return ManualCheck.failed;
    }
  }

  void openPage() {
    _inPage = true;
    state = state;
  }

  /// Leaving the page: an offer the member had postponed goes back to being quiet.
  Future<void> closePage() async {
    _inPage = false;
    state = state;
    final update = state.update;
    if (state.stage != AppUpdateStage.available || update.isRequired) return;
    if (await _postponed(update) || update.buildNumber <= _dismissedBuild) {
      if (!_busy && !_inPage) state = const AppUpdateState();
    }
  }

  /// Downloads, verifies and opens the installer. A call while one is running is ignored.
  Future<void> start() async {
    if (_starting) return;
    final update = state.update;
    if (!update.available) return;
    _starting = true;
    _cancelled = false;
    final failures = state.failures;
    final handOffs = state.handOffs;
    AppUpdateState at(AppUpdateStage stage, {double progress = 0}) =>
        AppUpdateState(stage: stage, update: update, progress: progress, failures: failures, handOffs: handOffs);
    try {
      final repository = ref.read(appUpdateRepositoryProvider);
      // What an earlier attempt left on the phone: the bar starts there, not at zero.
      final kept = state.progress;
      state = at(AppUpdateStage.downloading, progress: kept);
      var shownPermille = (kept * 1000).floor();
      final path = await repository.download(
        update,
        onProgress: (value) {
          final permille = (value * 1000).floor();
          // One state change per tenth of a percent, so the megabytes move as they arrive,
          // not one per network chunk.
          if (permille == shownPermille || state.stage != AppUpdateStage.downloading) return;
          shownPermille = permille;
          state = at(AppUpdateStage.downloading, progress: value);
        },
      );
      // Stopped just as the download finished: nothing is installed.
      if (_cancelled) throw const AppUpdateFailure(AppUpdateFailureKind.cancelled);
      state = at(AppUpdateStage.installing, progress: 1);
      await repository.install(path);
      // The system installer is in front now. If the user cancels it, offer the update again;
      // the counters are kept, so a hand-off that keeps leading nowhere ends in the browser offer.
      state = AppUpdateState(
        stage: AppUpdateStage.available,
        update: update,
        failures: failures,
        handOffs: handOffs + 1,
      );
    } on Object catch (error) {
      if (_cancelled || (error is AppUpdateFailure && error.kind == AppUpdateFailureKind.cancelled)) {
        // Stopping is the member's choice, not a failure: the offer is shown again,
        // with how far the download got.
        state = at(AppUpdateStage.available, progress: state.progress);
        return;
      }
      final kind = error is AppUpdateFailure ? error.kind : AppUpdateFailureKind.network;
      state = AppUpdateState(
        stage: AppUpdateStage.failed,
        update: update,
        progress: kind.keepsDownload ? state.progress : 0,
        failure: kind,
        failures: failures + 1,
        handOffs: handOffs,
      );
    } finally {
      _starting = false;
    }
  }

  /// Stops the running download. The offer is shown again, optional or required, and the
  /// attempt is not counted as a failure; what was downloaded is kept for the next start.
  /// Ignored once the file went to the installer.
  void cancel() {
    if (state.stage != AppUpdateStage.downloading || _cancelled) return;
    _cancelled = true;
    ref.read(appUpdateRepositoryProvider).cancelDownload();
  }

  /// Hides an optional update until a newer build is offered. Ignored for a required one.
  Future<void> postpone() async {
    final update = state.update;
    if (!update.available || update.isRequired || _busy) return;
    if (update.buildNumber > _dismissedBuild) _dismissedBuild = update.buildNumber;
    state = const AppUpdateState();
    try {
      await ref.read(postponedUpdateStoreProvider).write(update.buildNumber);
    } on Object {
      // Not remembered: the prompt simply returns on the next launch.
    }
    // A check that was already under way may have put the postponed offer back meanwhile.
    final now = state;
    if (now.stage == AppUpdateStage.available &&
        !now.update.isRequired &&
        now.update.buildNumber <= _dismissedBuild &&
        !_busy) {
      state = const AppUpdateState();
    }
  }

  /// Opens the offer's own download link in the browser. Only once the in-app install kept failing.
  Future<void> openInBrowser() async {
    if (!state.offersBrowser) return;
    try {
      await ref.read(updateLinkOpenerProvider)(state.update.downloadUrl);
    } on Object {
      // Nothing to open it with: the prompt stays as it is.
    }
  }

  Future<bool> _postponed(AppUpdate update) async {
    try {
      return await ref.read(postponedUpdateStoreProvider).read() >= update.buildNumber;
    } on Object {
      return false;
    }
  }
}
