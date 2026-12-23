import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/app_update/app_update_providers.dart';
import 'package:jovx_admin_flutter/features/app_update/domain/app_update.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_controller.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_screen.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_strings.dart';

const _strings = AppUpdateStrings();

AppUpdate _offer({DateTime? requiredAfter}) => AppUpdate(
      action: UpdateAction.optional,
      versionName: '1.0.0+7',
      buildNumber: 7,
      downloadUrl: 'https://downloads.test/app.apk',
      sha256: 'a' * 64,
      sizeBytes: 2 * 1024 * 1024,
      requiredAfter: requiredAfter,
    );

class _Repository implements AppUpdateRepository {
  AppUpdate answer = AppUpdate.none;
  bool fail = false;
  final installed = <String>[];

  @override
  Future<AppUpdate> check() async {
    if (fail) throw const AppUpdateFailure(AppUpdateFailureKind.network);
    return answer;
  }

  @override
  Future<String> download(AppUpdate update, {void Function(double progress)? onProgress}) async => 'file.apk';

  @override
  void cancelDownload() {}

  @override
  Future<void> install(String path) async => installed.add(path);
}

class _Postponed implements PostponedUpdateStore {
  int build = 0;

  @override
  Future<int> read() async => build;

  @override
  Future<void> write(int buildNumber) async => build = buildNumber;
}

void main() {
  late _Repository repository;
  late _Postponed postponed;
  late ProviderContainer container;

  setUp(() {
    repository = _Repository();
    postponed = _Postponed();
    container = ProviderContainer(overrides: [
      appUpdateRepositoryProvider.overrideWithValue(repository),
      postponedUpdateStoreProvider.overrideWithValue(postponed),
    ]);
  });
  tearDown(() => container.dispose());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(home: AppUpdateScreen(version: () async => '1.0.0+6')),
    ));
    await tester.pumpAndSettle();
  }

  // The updater exists on Android only.
  void android(String name, Future<void> Function(WidgetTester) body) => testWidgets(name, (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        try {
          await body(tester);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });

  android('says the app is up to date and checks again on request', (tester) async {
    await open(tester);
    expect(find.text(_strings.updateUpToDate), findsOneWidget);

    repository.answer = _offer();
    await tester.tap(find.text(_strings.updateCheckAgain));
    await tester.pumpAndSettle();

    expect(find.text(_strings.updateAvailableTitle), findsOneWidget);
  });

  android('installs a newer build on one tap, showing its deadline', (tester) async {
    repository.answer = _offer(requiredAfter: DateTime(2026, 12, 15));
    await open(tester);
    expect(find.text(_strings.updateRequiredAfter(DateTime(2026, 12, 15))), findsOneWidget);
    expect(find.text(_strings.updateLater), findsNothing);

    await tester.tap(find.text(_strings.updateNow));
    await tester.pumpAndSettle();

    expect(repository.installed, ['file.apk']);
  });

  android('offers a postponed build again, and stays quiet after leaving', (tester) async {
    repository.answer = _offer();
    postponed.build = 7;

    await open(tester);
    expect(find.text(_strings.updateAvailableTitle), findsOneWidget);
    expect(container.read(appUpdateControllerProvider).prompting, isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();

    expect(container.read(appUpdateControllerProvider).visible, isFalse);
  });

  android('says when it could not check', (tester) async {
    repository.fail = true;

    await open(tester);

    expect(find.text(_strings.updateCheckFailed), findsOneWidget);
  });
}
