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
  });

  /// After this many failed attempts in a row the prompt also offers the browser.
  static const failuresBeforeBrowser = 2;

  final AppUpdateStage stage;
  final AppUpdate update;

  /// Download progress, 0..1.
  final double progress;
  final AppUpdateFailureKind? failure;

  /// Attempts that failed in a row for this offer.
  final int failures;

  /// Whether the prompt should be on screen.
  bool get visible => stage != AppUpdateStage.idle && update.available;

  /// A required update cannot be postponed.
  bool get blocking => visible && update.isRequired;

  /// The in-app install keeps failing: also offer the same link in the browser.
  bool get offersBrowser => visible && failures >= failuresBeforeBrowser;
}

final appUpdateControllerProvider = NotifierProvider<AppUpdateController, AppUpdateState>(AppUpdateController.new);

class AppUpdateController extends Notifier<AppUpdateState> {
  static const _recheckAfter = Duration(hours: 1);
  DateTime? _checkedAt;
  bool _checking = false;
  bool _starting = false;

  @override
  AppUpdateState build() => const AppUpdateState();

  bool get _busy =>
      _starting || state.stage == AppUpdateStage.downloading || state.stage == AppUpdateStage.installing;

  /// Asks the server whether this build should update. Silent on failure: a failed check
  /// must never get between the user and the app.
  Future<void> check({bool force = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_checking || _busy) return;
    final last = _checkedAt;
    if (!force && last != null && DateTime.now().difference(last) < _recheckAfter) return;
    _checking = true;
    try {
      final update = await ref.read(appUpdateRepositoryProvider).check();
      _checkedAt = DateTime.now();
      // A download or install started while the server was answering: leave it alone.
      if (_busy) return;
      if (!update.available) {
        state = const AppUpdateState();
        return;
      }
      final postponed = !update.isRequired && await _postponed(update);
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

  /// Downloads, verifies and opens the installer. A call while one is running is ignored.
  Future<void> start() async {
    if (_starting) return;
    final update = state.update;
    if (!update.available) return;
    _starting = true;
    final failures = state.failures;
    try {
      final repository = ref.read(appUpdateRepositoryProvider);
      state = AppUpdateState(stage: AppUpdateStage.downloading, update: update, failures: failures);
      var shownPercent = 0;
      final path = await repository.download(
        update,
        onProgress: (value) {
          final percent = (value * 100).floor();
          // One state change per whole percent, not one per network chunk.
          if (percent == shownPercent || state.stage != AppUpdateStage.downloading) return;
          shownPercent = percent;
          state = AppUpdateState(
            stage: AppUpdateStage.downloading,
            update: update,
            progress: value,
            failures: failures,
          );
        },
      );
      state = AppUpdateState(stage: AppUpdateStage.installing, update: update, progress: 1, failures: failures);
      await repository.install(path);
      // The system installer is in front now. If the user cancels it, offer the update again.
      state = AppUpdateState(stage: AppUpdateStage.available, update: update);
    } on AppUpdateFailure catch (failure) {
      state = AppUpdateState(
        stage: AppUpdateStage.failed,
        update: update,
        failure: failure.kind,
        failures: failures + 1,
      );
    } on Object {
      state = AppUpdateState(
        stage: AppUpdateStage.failed,
        update: update,
        failure: AppUpdateFailureKind.network,
        failures: failures + 1,
      );
    } finally {
      _starting = false;
    }
  }

  /// Hides an optional update until a newer build is offered. Ignored for a required one.
  Future<void> postpone() async {
    final update = state.update;
    if (!update.available || update.isRequired || _busy) return;
    state = const AppUpdateState();
    try {
      await ref.read(postponedUpdateStoreProvider).write(update.buildNumber);
    } on Object {
      // Not remembered: the prompt simply returns on the next launch.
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
