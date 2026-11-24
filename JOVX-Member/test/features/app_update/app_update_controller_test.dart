import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/app_update/domain/app_update.dart';
import 'package:jovx_flutter_clean/features/app_update/presentation/app_update_controller.dart';

class _Repository implements AppUpdateRepository {
  AppUpdate offer = AppUpdate.none;
  AppUpdateFailure? checkFailure;
  AppUpdateFailure? downloadFailure;
  AppUpdateFailure? installFailure;
  Completer<void>? holdDownload;
  int checks = 0;
  final installed = <String>[];

  @override
  Future<AppUpdate> check() async {
    checks++;
    if (checkFailure != null) throw checkFailure!;
    return offer;
  }

  @override
  Future<String> download(AppUpdate update, {void Function(double progress)? onProgress}) async {
    onProgress?.call(0.5);
    await holdDownload?.future;
    if (downloadFailure != null) throw downloadFailure!;
    onProgress?.call(1);
    return '/cache/jovx-member-${update.buildNumber}.apk';
  }

  @override
  Future<void> install(String path) async {
    if (installFailure != null) throw installFailure!;
    installed.add(path);
  }
}

class _Postponed implements PostponedUpdateStore {
  int build = 0;
  @override
  Future<int> read() async => build;
  @override
  Future<void> write(int buildNumber) async => build = buildNumber;
}

AppUpdate _update(UpdateAction action, {int build = 2001}) => AppUpdate(
      action: action,
      versionName: '0.17.88+$build',
      buildNumber: build,
      downloadUrl: 'https://github.com/o/jovx-releases/releases/download/member-$build/app.apk',
      sha256: 'c' * 64,
      sizeBytes: 60000000,
    );

void main() {
  late _Repository repository;
  late _Postponed postponed;
  late ProviderContainer container;

  AppUpdateController controller() => container.read(appUpdateControllerProvider.notifier);
  AppUpdateState state() => container.read(appUpdateControllerProvider);

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    repository = _Repository();
    postponed = _Postponed();
    container = ProviderContainer(overrides: [
      appUpdateRepositoryProvider.overrideWithValue(repository),
      postponedUpdateStoreProvider.overrideWithValue(postponed),
    ]);
  });
  tearDown(() {
    container.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  test('nothing is shown when the server offers nothing or the check fails', () async {
    await controller().check();
    expect(state().visible, isFalse);

    repository.checkFailure = const AppUpdateFailure(AppUpdateFailureKind.network);
    await controller().check(force: true);
    expect(state().visible, isFalse);
    expect(state().stage, AppUpdateStage.idle);
  });

  test('only Android checks for updates', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    repository.offer = _update(UpdateAction.required);
    await controller().check();
    expect(repository.checks, 0);
    expect(state().visible, isFalse);
  });

  test('a required update blocks and cannot be postponed', () async {
    repository.offer = _update(UpdateAction.required);
    await controller().check();
    expect(state().blocking, isTrue);

    await controller().postpone();
    expect(state().blocking, isTrue);
    expect(postponed.build, 0);
  });

  test('an optional update is offered once per build', () async {
    repository.offer = _update(UpdateAction.optional);
    await controller().check();
    expect(state().visible, isTrue);
    expect(state().blocking, isFalse);

    await controller().postpone();
    expect(state().visible, isFalse);
    expect(postponed.build, 2001);

    await controller().check(force: true);
    expect(state().visible, isFalse, reason: 'the postponed build is not offered again');

    repository.offer = _update(UpdateAction.optional, build: 2002);
    await controller().check(force: true);
    expect(state().update.buildNumber, 2002);

    repository.offer = _update(UpdateAction.required);
    await controller().check(force: true);
    expect(state().blocking, isTrue, reason: 'a postponed build that became required is shown');
  });

  test('checks are throttled unless forced', () async {
    await controller().check();
    await controller().check();
    expect(repository.checks, 1);
    await controller().check(force: true);
    expect(repository.checks, 2);
  });

  test('start downloads, hands the file to the installer and keeps offering the update', () async {
    repository.offer = _update(UpdateAction.optional);
    repository.holdDownload = Completer<void>();
    await controller().check();

    final running = controller().start();
    await Future<void>.delayed(Duration.zero);
    expect(state().stage, AppUpdateStage.downloading);
    expect(state().progress, 0.5);
    await controller().postpone();
    expect(state().stage, AppUpdateStage.downloading, reason: 'a running download is not dismissed');

    repository.holdDownload!.complete();
    await running;
    expect(repository.installed, ['/cache/jovx-member-2001.apk']);
    expect(state().stage, AppUpdateStage.available);
  });

  test('a failed download or install shows the reason and can be retried', () async {
    repository.offer = _update(UpdateAction.required);
    await controller().check();

    repository.downloadFailure = const AppUpdateFailure(AppUpdateFailureKind.integrity);
    await controller().start();
    expect(state().stage, AppUpdateStage.failed);
    expect(state().failure, AppUpdateFailureKind.integrity);
    expect(state().blocking, isTrue);
    expect(repository.installed, isEmpty, reason: 'an unverified file is never installed');

    repository.downloadFailure = null;
    repository.installFailure = const AppUpdateFailure(AppUpdateFailureKind.install);
    await controller().start();
    expect(state().failure, AppUpdateFailureKind.install);

    repository.installFailure = null;
    await controller().start();
    expect(state().stage, AppUpdateStage.available);
    expect(repository.installed.length, 1);
  });
}
