import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/app_update/app_update_providers.dart';
import 'package:jovx_flutter_clean/features/app_update/domain/app_update.dart';
import 'package:jovx_flutter_clean/features/app_update/presentation/app_update_controller.dart';

import 'app_update_fakes.dart';

void main() {
  late FakeUpdateRepository repository;
  late FakePostponedStore postponed;
  late List<String> browser;
  late ProviderContainer container;

  AppUpdateController controller() => container.read(appUpdateControllerProvider.notifier);
  AppUpdateState state() => container.read(appUpdateControllerProvider);
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    repository = FakeUpdateRepository();
    postponed = FakePostponedStore();
    browser = [];
    container = ProviderContainer(overrides: [
      appUpdateRepositoryProvider.overrideWithValue(repository),
      postponedUpdateStoreProvider.overrideWithValue(postponed),
      updateLinkOpenerProvider.overrideWithValue((url) async {
        browser.add(url);
        return true;
      }),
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
    repository.offer = fakeUpdate(UpdateAction.required);
    await controller().check();
    expect(repository.checks, 0);
    expect(state().visible, isFalse);
  });

  test('a required update blocks and cannot be postponed', () async {
    repository.offer = fakeUpdate(UpdateAction.required);
    await controller().check();
    expect(state().blocking, isTrue);

    await controller().postpone();
    expect(state().blocking, isTrue);
    expect(postponed.build, 0);
  });

  test('an optional update is offered once per build', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    await controller().check();
    expect(state().visible, isTrue);
    expect(state().blocking, isFalse);

    await controller().postpone();
    expect(state().visible, isFalse);
    expect(postponed.build, 2001);

    await controller().check(force: true);
    expect(state().visible, isFalse, reason: 'the postponed build is not offered again');

    repository.offer = fakeUpdate(UpdateAction.optional, build: 2002);
    await controller().check(force: true);
    expect(state().update.buildNumber, 2002);

    repository.offer = fakeUpdate(UpdateAction.required);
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
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.holdDownload = Completer<void>();
    await controller().check();

    final running = controller().start();
    await settle();
    expect(state().stage, AppUpdateStage.downloading);
    expect(state().progress, 0.5);
    await controller().postpone();
    expect(state().stage, AppUpdateStage.downloading, reason: 'a running download is not dismissed');

    repository.holdDownload!.complete();
    await running;
    expect(repository.installed, ['/cache/jovx-member-2001.apk']);
    expect(state().stage, AppUpdateStage.available);
  });

  test('a check that answers during a download does not reset it', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    await controller().check();

    // The next check is on its way to the server, and will say "nothing", when the user taps update.
    repository.offer = AppUpdate.none;
    repository.holdCheck = Completer<void>();
    final checking = controller().check(force: true);
    await settle();
    repository.holdDownload = Completer<void>();
    final running = controller().start();
    await settle();
    expect(state().stage, AppUpdateStage.downloading);

    repository.holdCheck!.complete();
    await checking;
    expect(state().stage, AppUpdateStage.downloading);
    expect(state().progress, 0.5);

    repository.holdDownload!.complete();
    await running;
    expect(repository.installed.length, 1);
  });

  test('a second start is ignored while downloading and while installing', () async {
    repository.offer = fakeUpdate(UpdateAction.required);
    repository.holdDownload = Completer<void>();
    repository.holdInstall = Completer<void>();
    await controller().check();

    final running = controller().start();
    await settle();
    await controller().start();
    expect(repository.downloads, 1, reason: 'ignored while downloading');

    repository.holdDownload!.complete();
    await settle();
    expect(state().stage, AppUpdateStage.installing);
    await controller().start();
    await controller().check(force: true);
    expect(repository.downloads, 1, reason: 'ignored while installing');
    expect(state().stage, AppUpdateStage.installing);

    repository.holdInstall!.complete();
    await running;
    expect(repository.installed.length, 1);
    expect(state().stage, AppUpdateStage.available);
  });

  test('progress changes the state once per tenth of a percent', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.progress = [0.001, 0.0014, 0.0019, 0.002, 0.1012, 0.1018, 0.1025];
    repository.holdDownload = Completer<void>();
    await controller().check();

    final seen = <double>[];
    final subscription = container.listen(appUpdateControllerProvider, (_, next) {
      if (next.stage == AppUpdateStage.downloading) seen.add(next.progress);
    });
    final running = controller().start();
    await settle();
    expect(seen, [0, 0.001, 0.002, 0.1012, 0.1025]);

    repository.holdDownload!.complete();
    await running;
    subscription.close();
  });

  test('a failed download or install shows the reason and can be retried', () async {
    repository.offer = fakeUpdate(UpdateAction.required);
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

  test('after two failures in a row the browser is offered, with the offer link only', () async {
    repository.offer = fakeUpdate(UpdateAction.required);
    repository.downloadFailure = const AppUpdateFailure(AppUpdateFailureKind.network);
    await controller().check();

    await controller().openInBrowser();
    expect(browser, isEmpty, reason: 'not offered before the in-app install failed');

    await controller().start();
    expect(state().failures, 1);
    expect(state().offersBrowser, isFalse);

    await controller().start();
    expect(state().failures, 2);
    expect(state().offersBrowser, isTrue);

    await controller().check(force: true);
    expect(state().offersBrowser, isTrue, reason: 'coming back to the app with the same offer keeps it');
    expect(state().stage, AppUpdateStage.failed);

    await controller().openInBrowser();
    expect(browser, [repository.offer.downloadUrl]);

    repository.downloadFailure = null;
    await controller().start();
    expect(state().stage, AppUpdateStage.available);
    expect(state().offersBrowser, isTrue, reason: 'a hand-off does not take the way out away');
  });

  test('after two hand-offs that did not replace the app the browser is offered too', () async {
    repository.offer = fakeUpdate(UpdateAction.required);
    await controller().check();

    await controller().start();
    expect(state().handOffs, 1);
    expect(state().offersBrowser, isFalse);

    await controller().check(force: true);
    expect(state().handOffs, 1, reason: 'coming back from the installer with the same offer keeps the count');

    await controller().start();
    expect(state().handOffs, 2);
    expect(state().stage, AppUpdateStage.available);
    expect(state().offersBrowser, isTrue);
    await controller().openInBrowser();
    expect(browser, [repository.offer.downloadUrl]);

    repository.offer = fakeUpdate(UpdateAction.required, build: 2002);
    await controller().check(force: true);
    expect(state().handOffs, 0, reason: 'a different offer starts again');
    expect(state().offersBrowser, isFalse);
  });

  test('postponing while a check waits on the store does not bring the card back', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    await controller().check();
    expect(state().visible, isTrue);

    // The next check has the same offer and is reading the store when the user taps "later".
    postponed.holdRead = Completer<void>();
    final checking = controller().check(force: true);
    await settle();
    await controller().postpone();
    expect(state().visible, isFalse);

    postponed.holdRead!.complete();
    await checking;
    expect(state().visible, isFalse);
    expect(postponed.build, 2001);
  });

  test('cancel stops the download and offers the update again without counting a failure', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    await controller().check();
    repository.holdDownload = Completer<void>();
    final running = controller().start();
    await settle();
    expect(state().stage, AppUpdateStage.downloading);

    controller().cancel();
    await running;
    expect(repository.cancels, 1);
    expect(state().stage, AppUpdateStage.available);
    expect(state().failures, 0);
    expect(state().failure, isNull);
    expect(repository.installed, isEmpty);

    // It can be started again at once.
    repository.holdDownload = null;
    await controller().start();
    expect(repository.installed, hasLength(1));
  });

  test('a stopped download remembers how far it got, and the next start begins there', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.progress = [0.4];
    await controller().check();
    repository.holdDownload = Completer<void>();
    final running = controller().start();
    await settle();
    controller().cancel();
    await running;
    expect(state().stage, AppUpdateStage.available);
    expect(state().progress, 0.4);

    final seen = <double>[];
    final subscription = container.listen(appUpdateControllerProvider, (_, next) {
      if (next.stage == AppUpdateStage.downloading) seen.add(next.progress);
    });
    repository.progress = [0.4, 0.7];
    repository.holdDownload = Completer<void>();
    final again = controller().start();
    await settle();
    expect(seen, [0.4, 0.7], reason: 'the bar does not fall back to zero');

    repository.holdDownload!.complete();
    await again;
    subscription.close();
    expect(state().progress, 0, reason: 'the file went to the installer: nothing is left to continue');
  });

  test('a failure keeps the progress only when the downloaded bytes are kept', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.progress = [0.3];
    await controller().check();

    for (final kind in [
      AppUpdateFailureKind.network,
      AppUpdateFailureKind.timeout,
      AppUpdateFailureKind.offline,
      AppUpdateFailureKind.storage,
    ]) {
      repository.downloadFailure = AppUpdateFailure(kind);
      await controller().start();
      expect(state().stage, AppUpdateStage.failed);
      expect(state().progress, 0.3, reason: '$kind keeps what was downloaded');
    }

    for (final kind in [AppUpdateFailureKind.integrity, AppUpdateFailureKind.tooLarge]) {
      repository.downloadFailure = AppUpdateFailure(kind);
      await controller().start();
      expect(state().progress, 0, reason: '$kind deletes the file');
    }

    repository.downloadFailure = null;
    repository.installFailure = const AppUpdateFailure(AppUpdateFailureKind.install);
    await controller().start();
    expect(state().failure, AppUpdateFailureKind.install);
    expect(state().progress, 0, reason: 'the file is complete: there is no download to continue');
  });

  test('a required update can be cancelled too and still blocks the app', () async {
    repository.offer = fakeUpdate(UpdateAction.required);
    await controller().check();
    repository.holdDownload = Completer<void>();
    final running = controller().start();
    await settle();
    controller().cancel();
    await running;
    expect(state().stage, AppUpdateStage.available);
    expect(state().blocking, isTrue);
    expect(state().failures, 0);
  });

  test('cancel is ignored when nothing is downloading', () async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    await controller().check();
    controller().cancel();
    expect(repository.cancels, 0);
    expect(state().stage, AppUpdateStage.available);
  });
}
