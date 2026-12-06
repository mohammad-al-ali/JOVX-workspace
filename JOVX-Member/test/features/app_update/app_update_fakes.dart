import 'dart:async';

import 'package:jovx_flutter_clean/features/app_update/domain/app_update.dart';

/// A scripted [AppUpdateRepository] for controller and widget tests.
class FakeUpdateRepository implements AppUpdateRepository {
  AppUpdate offer = AppUpdate.none;
  AppUpdateFailure? checkFailure;
  AppUpdateFailure? downloadFailure;
  AppUpdateFailure? installFailure;
  Completer<void>? holdCheck;
  Completer<void>? holdDownload;
  Completer<void>? holdInstall;

  /// Progress values reported before the download is held.
  List<double> progress = [0.5];
  int checks = 0;
  int downloads = 0;
  int cancels = 0;
  bool _cancelRequested = false;
  final installed = <String>[];

  @override
  Future<AppUpdate> check() async {
    checks++;
    final answer = offer;
    await holdCheck?.future;
    if (checkFailure != null) throw checkFailure!;
    return answer;
  }

  @override
  Future<String> download(AppUpdate update, {void Function(double progress)? onProgress}) async {
    downloads++;
    for (final value in progress) {
      onProgress?.call(value);
    }
    await holdDownload?.future;
    if (_cancelRequested) {
      _cancelRequested = false;
      throw const AppUpdateFailure(AppUpdateFailureKind.cancelled);
    }
    if (downloadFailure != null) throw downloadFailure!;
    onProgress?.call(1);
    return '/cache/jovx-member-${update.buildNumber}.apk';
  }

  /// Stops a held download, the way the real one stops on its cancel token.
  @override
  void cancelDownload() {
    cancels++;
    _cancelRequested = true;
    final hold = holdDownload;
    if (hold != null && !hold.isCompleted) hold.complete();
  }

  @override
  Future<void> install(String path) async {
    await holdInstall?.future;
    if (installFailure != null) throw installFailure!;
    installed.add(path);
  }
}

class FakePostponedStore implements PostponedUpdateStore {
  int build = 0;
  Completer<void>? holdRead;

  @override
  Future<int> read() async {
    final stored = build;
    await holdRead?.future;
    return stored;
  }

  @override
  Future<void> write(int buildNumber) async => build = buildNumber;
}

AppUpdate fakeUpdate(UpdateAction action, {int build = 2001}) => AppUpdate(
      action: action,
      versionName: '0.17.88+$build',
      buildNumber: build,
      downloadUrl: 'https://github.com/o/jovx-releases/releases/download/member-$build/app.apk',
      sha256: 'c' * 64,
      sizeBytes: 60000000,
    );
