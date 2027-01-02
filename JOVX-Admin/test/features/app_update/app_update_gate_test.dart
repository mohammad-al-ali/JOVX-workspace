import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/app_update/app_update_providers.dart';
import 'package:jovx_admin_flutter/features/app_update/domain/app_update.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_gate.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_widgets.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_strings.dart';

import 'app_update_fakes.dart';

const _strings = AppUpdateStrings();

/// Stands for the app under the gate: counts taps and keeps state that must survive the prompt.
class _App extends StatefulWidget {
  const _App();
  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  int taps = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Semantics(
          container: true,
          label: 'app content',
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const TextField(),
              ElevatedButton(onPressed: () => setState(() => taps++), child: Text('taps $taps')),
            ],
          ),
        ),
      );
}

void main() {
  late FakeUpdateRepository repository;
  late List<String> browser;

  setUp(() {
    repository = FakeUpdateRepository();
    browser = [];
  });

  /// Mounts the gate the way the app does; the first frame is before the check answers.
  Future<_AppState> mount(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appUpdateRepositoryProvider.overrideWithValue(repository),
        postponedUpdateStoreProvider.overrideWithValue(FakePostponedStore()),
        updateLinkOpenerProvider.overrideWithValue((url) async {
          browser.add(url);
          return true;
        }),
      ],
      child: MaterialApp(
        builder: (context, child) => AppUpdateGate(
          strings: _strings,
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const _App(),
      ),
    ));
    return tester.state<_AppState>(find.byType(_App));
  }

  Future<void> answer(WidgetTester tester) async {
    await tester.pump();
    await tester.pump();
  }

  /// The labels of the buttons on the prompt, top to bottom.
  List<String> buttons() => find
      .descendant(of: find.byType(AppUpdatePrompt), matching: find.bySubtype<ButtonStyleButton>())
      .evaluate()
      .map((button) => find.descendant(of: find.byWidget(button.widget), matching: find.byType(Text)))
      .map((label) => (label.evaluate().single.widget as Text).data!)
      .toList();

  testWidgets('without an update the app is shown alone and works', (tester) async {
    final app = await mount(tester);
    await answer(tester);

    expect(find.byType(AppUpdatePrompt), findsNothing);
    await tester.tap(find.byType(ElevatedButton));
    expect(app.taps, 1);
  });

  testWidgets('an optional update shows a card and the app stays usable', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    final app = await mount(tester);
    expect(find.byType(AppUpdatePrompt), findsNothing);
    await answer(tester);

    expect(find.text(_strings.updateAvailableTitle), findsOneWidget);
    expect(find.text(_strings.updateLater), findsOneWidget);
    expect(tester.state<_AppState>(find.byType(_App)), same(app), reason: 'the app was not rebuilt from scratch');

    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(app.taps, 1);
    expect(find.text('taps 1'), findsOneWidget);

    await tester.tap(find.text(_strings.updateLater));
    await tester.pump();
    expect(find.byType(AppUpdatePrompt), findsNothing);
    expect(tester.state<_AppState>(find.byType(_App)), same(app));
  });

  testWidgets('a required update covers the app and blocks it', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.required);
    final app = await mount(tester);
    await tester.tap(find.byType(ElevatedButton));
    expect(app.taps, 1, reason: 'usable until the server answers');
    await answer(tester);

    expect(find.text(_strings.updateRequiredTitle), findsOneWidget);
    expect(find.text(_strings.updateRequiredBody), findsOneWidget);
    expect(find.text(_strings.updateLater), findsNothing);
    expect(tester.state<_AppState>(find.byType(_App)), same(app), reason: 'the app was not rebuilt from scratch');
    expect(app.taps, 1, reason: 'its state survived the prompt');

    await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
    await tester.pump();
    expect(app.taps, 1, reason: 'nothing underneath reacts');
    expect(find.text('taps 1').hitTestable(), findsNothing);
  });

  testWidgets('an optional offer coming and going leaves the focused field alone', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.holdCheck = Completer<void>();
    await mount(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final field = tester.state(find.byType(TextField));
    final focus = tester.widget<EditableText>(find.byType(EditableText)).focusNode;
    expect(focus.hasPrimaryFocus, isTrue);

    // The offer arrives while the user is typing.
    repository.holdCheck!.complete();
    await answer(tester);
    expect(find.byType(AppUpdatePrompt), findsOneWidget);
    expect(focus.hasPrimaryFocus, isTrue, reason: 'the card did not take the focus');
    expect(tester.state(find.byType(TextField)), same(field));
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode, same(focus));
    await tester.enterText(find.byType(TextField), 'still typing');

    await tester.tap(find.text(_strings.updateLater));
    await tester.pump();
    expect(find.byType(AppUpdatePrompt), findsNothing);
    expect(focus.hasPrimaryFocus, isTrue, reason: 'nor did dismissing it');
    expect(tester.state(find.byType(TextField)), same(field));
    expect(tester.widget<EditableText>(find.byType(EditableText)).focusNode, same(focus));
    expect(find.text('still typing'), findsOneWidget);
  });

  testWidgets('a required offer takes the focus away and hides the app from touch and semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    repository.offer = fakeUpdate(UpdateAction.required);
    repository.holdCheck = Completer<void>();
    await mount(tester);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    final field = tester.state(find.byType(TextField));
    final focus = tester.widget<EditableText>(find.byType(EditableText)).focusNode;
    expect(focus.hasPrimaryFocus, isTrue);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    expect(find.semantics.byLabel('app content'), findsOneWidget);

    repository.holdCheck!.complete();
    await answer(tester);
    expect(find.text(_strings.updateRequiredTitle), findsOneWidget);
    expect(focus.hasFocus, isFalse, reason: 'the keyboard does not keep typing into the covered app');
    expect(find.byType(TextField).hitTestable(), findsNothing);
    expect(find.semantics.byLabel('app content'), findsNothing, reason: 'a screen reader cannot reach it');
    expect(tester.state(find.byType(TextField)), same(field), reason: 'covered, not rebuilt');

    await tester.tap(find.byType(TextField), warnIfMissed: false);
    await tester.pump();
    expect(focus.hasFocus, isFalse);
    semantics.dispose();
  });

  testWidgets('after two failed attempts the prompt offers the browser', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.required);
    repository.downloadFailure = const AppUpdateFailure(AppUpdateFailureKind.network);
    await mount(tester);
    await answer(tester);

    await tester.tap(find.text(_strings.updateNow));
    await answer(tester);
    expect(find.text(_strings.updateFailedNetwork), findsOneWidget);
    expect(find.text(_strings.updateOpenInBrowser), findsNothing);
    // Half of the file arrived before the failure: the prompt says it is kept and offers to go on.
    expect(find.text(_strings.updateKept('28.6', '57.2')), findsOneWidget);
    expect(find.text(_strings.updateRetry), findsNothing);

    await tester.tap(find.text(_strings.updateResume));
    await answer(tester);
    expect(find.text(_strings.updateOpenInBrowser), findsOneWidget);

    await tester.tap(find.text(_strings.updateOpenInBrowser));
    await tester.pump();
    expect(browser, [repository.offer.downloadUrl]);
  });

  testWidgets('the prompt scrolls instead of overflowing at a large text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    repository.offer = fakeUpdate(UpdateAction.required);
    repository.downloadFailure = const AppUpdateFailure(AppUpdateFailureKind.install);
    await mount(tester);
    await answer(tester);
    expect(tester.takeException(), isNull);

    // The action is below the fold of the prompt: it is reached by scrolling, and still works.
    await tester.ensureVisible(find.text(_strings.updateNow));
    await tester.pump();
    await tester.tap(find.text(_strings.updateNow));
    await answer(tester);

    expect(find.text(_strings.updateFailedInstall), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.descendant(of: find.byType(AppUpdatePrompt), matching: find.byType(SingleChildScrollView)),
        findsOneWidget);
  });

  testWidgets('while downloading the prompt shows the download and one button, to stop it', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.holdDownload = Completer<void>();
    await mount(tester);
    await answer(tester);
    expect(find.byKey(const Key('app-update-cancel')), findsNothing);

    await tester.tap(find.text(_strings.updateNow));
    await tester.pump();
    expect(find.text(_strings.updateDownloadingTitle), findsOneWidget);
    expect(find.text(_strings.updateDownloaded('28.6', '57.2')), findsOneWidget);
    expect(find.text('\u206650%\u2069'), findsOneWidget);
    // The size is under the bar, so the line above names the version only.
    expect(find.text(_strings.updateInstalledVersion('0.17.88')), findsOneWidget);
    expect(find.text(_strings.updateVersionLine('0.17.88', 58)), findsNothing);
    expect(find.text(_strings.updateDownloadHint), findsOneWidget);
    // Nothing that cannot be pressed is on the card.
    expect(find.text(_strings.updateNow), findsNothing);
    expect(find.text(_strings.updateLater), findsNothing);
    expect(buttons(), [_strings.updateCancel]);

    await tester.tap(find.byKey(const Key('app-update-cancel')));
    await tester.pump();
    await tester.pump();
    expect(repository.cancels, 1);
    expect(find.byKey(const Key('app-update-cancel')), findsNothing);
    expect(find.text(_strings.updateFailedNetwork), findsNothing);
    // Stopped, not lost: the card offers to continue from what is on the phone.
    expect(find.text(_strings.updateAvailableTitle), findsOneWidget);
    expect(find.text(_strings.updateKept('28.6', '57.2')), findsOneWidget);
    expect(buttons(), [_strings.updateResume, _strings.updateLater]);
  });

  testWidgets('the downloaded figures count from one report to the next', (tester) async {
    Widget figures(double progress) => MaterialApp(
          home: Scaffold(
            body: AppUpdateProgress(
              update: fakeUpdate(UpdateAction.optional),
              progress: progress,
              strings: _strings,
            ),
          ),
        );
    String percent(int value) => '\u2066$value%\u2069';

    await tester.pumpWidget(figures(0.2));
    expect(find.text(percent(20)), findsOneWidget);
    expect(find.text(_strings.updateDownloaded('11.4', '57.2')), findsOneWidget);

    await tester.pumpWidget(figures(0.6));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(percent(40)), findsOneWidget, reason: 'half way through the count');
    expect(find.text(_strings.updateDownloaded('22.9', '57.2')), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text(percent(60)), findsOneWidget);
    expect(find.text(_strings.updateDownloaded('34.3', '57.2')), findsOneWidget);
  });

  testWidgets('while the installer is opening the prompt has no buttons', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.holdInstall = Completer<void>();
    await mount(tester);
    await answer(tester);

    await tester.tap(find.text(_strings.updateNow));
    await tester.pump();
    await tester.pump();
    expect(find.text(_strings.updateInstallHint), findsOneWidget);
    expect(buttons(), isEmpty);

    repository.holdInstall!.complete();
    await answer(tester);
    expect(buttons(), [_strings.updateNow, _strings.updateLater]);
  });

  testWidgets('a failure that kept nothing offers to try again, not to continue', (tester) async {
    repository.offer = fakeUpdate(UpdateAction.optional);
    repository.downloadFailure = const AppUpdateFailure(AppUpdateFailureKind.integrity);
    await mount(tester);
    await answer(tester);

    await tester.tap(find.text(_strings.updateNow));
    await answer(tester);
    expect(find.text(_strings.updateFailedIntegrity), findsOneWidget);
    expect(find.text(_strings.updateKept('28.6', '57.2')), findsNothing);
    expect(buttons(), [_strings.updateRetry, _strings.updateLater]);
  });
}
