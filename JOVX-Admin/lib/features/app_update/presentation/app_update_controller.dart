import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/network/api_providers.dart';
import '../data/api_app_update_repository.dart';
import '../domain/app_update.dart';

enum AppUpdateStage { idle, available, downloading, installing, failed }

final class AppUpdateState {
  const AppUpdateState({
    this.stage = AppUpdateStage.idle,
    this.update = AppUpdate.none,
    this.progress = 0,
    this.failure,
  });

  final AppUpdateStage stage;
  final AppUpdate update;

  /// Download progress, 0..1.
  final double progress;
  final AppUpdateFailureKind? failure;

  /// Whether the prompt should be on screen.
  bool get visible => stage != AppUpdateStage.idle && update.available;

  /// A required update cannot be postponed.
  bool get blocking => visible && update.isRequired;
}

/// Remembers which optional build the user postponed, so it is offered once per build.
abstract interface class PostponedUpdateStore {
  Future<int> read();
  Future<void> write(int buildNumber);
}

/// Admin has no preferences plugin; the build number goes in the storage the app already uses.
final class SecureStoragePostponedUpdateStore implements PostponedUpdateStore {
  const SecureStoragePostponedUpdateStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'jovx.admin.app_update.postponed_build';
  final FlutterSecureStorage _storage;

  @override
  Future<int> read() async => int.tryParse(await _storage.read(key: _key) ?? '') ?? 0;

  @override
  Future<void> write(int buildNumber) => _storage.write(key: _key, value: '$buildNumber');
}

final postponedUpdateStoreProvider = Provider<PostponedUpdateStore>((ref) => const SecureStoragePostponedUpdateStore());

final appUpdateRepositoryProvider = Provider<AppUpdateRepository>((ref) {
  return ApiAppUpdateRepository(
    api: ref.watch(jovxApiProvider),
    app: 'admin',
    installedBuild: () async => int.parse((await PackageInfo.fromPlatform()).buildNumber),
    cacheDirectory: getTemporaryDirectory,
    openInstaller: (path) async {
      final result = await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
      return result.type == ResultType.done;
    },
  );
});

final appUpdateControllerProvider = NotifierProvider<AppUpdateController, AppUpdateState>(AppUpdateController.new);

class AppUpdateController extends Notifier<AppUpdateState> {
  static const _recheckAfter = Duration(hours: 1);
  DateTime? _checkedAt;
  bool _checking = false;

  @override
  AppUpdateState build() => const AppUpdateState();

  /// Asks the server whether this build should update. Silent on failure: a failed check
  /// must never get between the user and the app.
  Future<void> check({bool force = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_checking || state.stage == AppUpdateStage.downloading || state.stage == AppUpdateStage.installing) return;
    final last = _checkedAt;
    if (!force && last != null && DateTime.now().difference(last) < _recheckAfter) return;
    _checking = true;
    try {
      final update = await ref.read(appUpdateRepositoryProvider).check();
      _checkedAt = DateTime.now();
      if (!update.available) {
        state = const AppUpdateState();
        return;
      }
      if (!update.isRequired && await _postponed(update)) {
        state = const AppUpdateState();
        return;
      }
      state = AppUpdateState(stage: AppUpdateStage.available, update: update);
    } on Object {
      // Keep whatever is shown; the next launch or resume asks again.
    } finally {
      _checking = false;
    }
  }

  /// Downloads, verifies and opens the installer.
  Future<void> start() async {
    final update = state.update;
    if (!update.available || state.stage == AppUpdateStage.downloading) return;
    final repository = ref.read(appUpdateRepositoryProvider);
    state = AppUpdateState(stage: AppUpdateStage.downloading, update: update);
    try {
      final path = await repository.download(
        update,
        onProgress: (value) {
          if (state.stage == AppUpdateStage.downloading) {
            state = AppUpdateState(stage: AppUpdateStage.downloading, update: update, progress: value);
          }
        },
      );
      state = AppUpdateState(stage: AppUpdateStage.installing, update: update, progress: 1);
      await repository.install(path);
      // The system installer is in front now. If the user cancels it, offer the update again.
      state = AppUpdateState(stage: AppUpdateStage.available, update: update);
    } on AppUpdateFailure catch (failure) {
      state = AppUpdateState(stage: AppUpdateStage.failed, update: update, failure: failure.kind);
    } on Object {
      state = AppUpdateState(stage: AppUpdateStage.failed, update: update, failure: AppUpdateFailureKind.network);
    }
  }

  /// Hides an optional update until a newer build is offered. Ignored for a required one.
  Future<void> postpone() async {
    final update = state.update;
    if (!update.available || update.isRequired) return;
    if (state.stage == AppUpdateStage.downloading || state.stage == AppUpdateStage.installing) return;
    state = const AppUpdateState();
    try {
      await ref.read(postponedUpdateStoreProvider).write(update.buildNumber);
    } on Object {
      // Not remembered: the prompt simply returns on the next launch.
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
