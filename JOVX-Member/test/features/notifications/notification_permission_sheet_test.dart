import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_strings.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_permission_gateway.dart';

import '../member_bar/member_bar_harness.dart';

class _Gateway implements NotificationPermissionGateway {
  _Gateway({this.allowed = false, this.grantsOnRequest = false});

  bool? allowed;
  bool grantsOnRequest;
  int asked = 0;
  int requests = 0;
  int settingsOpened = 0;
  bool opens = true;

  @override
  Future<bool?> isAllowed() async {
    asked++;
    return allowed;
  }

  @override
  Future<void> request() async {
    requests++;
    if (grantsOnRequest) allowed = true;
  }

  @override
  Future<bool> openSettings() async {
    settingsOpened++;
    return opens;
  }
}

class _EmptyInbox extends NotificationsRepository {
  @override
  Future<JovxNotificationsSnapshot> load({int offset = 0, int limit = NotificationsRepository.pageSize}) async =>
      const JovxNotificationsSnapshot(
        unread: JovxNotificationCount(total: 0, store: 0, support: 0, rewards: 0, jovx: 0),
        rows: [],
      );
}

class _FamilyController extends ShellTestController {
  _FamilyController() : super(signedIn: true);

  @override
  bool get isFamilyAccount => true;
}

void main() {
  setUpAll(loadAppFonts);

  Future<void> open(
    WidgetTester t,
    _Gateway gateway, {
    bool signedIn = true,
    bool fromBell = true,
    ShellTestController? controller,
  }) async {
    mockStorage(t);
    phone(t);
    final shellController = controller ?? ShellTestController(signedIn: signedIn);
    addTearDown(shellController.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: NotificationsScreen(
          controller: shellController,
          repository: _EmptyInbox(),
          offerNotificationsPermission: fromBell,
          permissions: gateway,
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  final sheetTitle = find.text(JovxNotificationsStrings.permissionTitle);

  testWidgets('notifications are off: the sheet is offered over the inbox', (t) async {
    await open(t, _Gateway());

    expect(sheetTitle, findsOneWidget);
    expect(find.text(JovxNotificationsStrings.permissionBody), findsOneWidget);
    expect(find.text(JovxNotificationsStrings.permissionEnable), findsOneWidget);
    expect(find.text(JovxNotificationsStrings.permissionLater), findsOneWidget);
    expect(find.text(JovxNotificationsStrings.empty), findsOneWidget, reason: 'the inbox opened under it');
    await close(t);
  });

  testWidgets('a family member is offered it too', (t) async {
    await open(t, _Gateway(), controller: _FamilyController());

    expect(sheetTitle, findsOneWidget);
    await close(t);
  });

  testWidgets('notifications are on: no sheet', (t) async {
    await open(t, _Gateway(allowed: true));

    expect(sheetTitle, findsNothing);
    await close(t);
  });

  testWidgets('push is off or unsupported here: no sheet', (t) async {
    await open(t, _Gateway(allowed: null));

    expect(sheetTitle, findsNothing);
    await close(t);
  });

  testWidgets('a guest is not offered it, and the phone is not even asked', (t) async {
    final gateway = _Gateway();
    await open(t, gateway, signedIn: false);

    expect(sheetTitle, findsNothing);
    expect(gateway.asked, 0);
    await close(t);
  });

  testWidgets('an inbox opened by a tapped push does not offer it', (t) async {
    final gateway = _Gateway();
    await open(t, gateway, fromBell: false);

    expect(sheetTitle, findsNothing);
    expect(gateway.asked, 0);
    await close(t);
  });

  testWidgets('«ليس الآن» closes it and asks nothing', (t) async {
    final gateway = _Gateway();
    await open(t, gateway);

    await t.tap(find.byKey(const Key('notification-permission-later')));
    await t.pumpAndSettle();

    expect(sheetTitle, findsNothing);
    expect(gateway.requests, 0);
    await close(t);
  });

  testWidgets('enabling asks the phone and, once granted, closes with a confirmation', (t) async {
    final gateway = _Gateway(grantsOnRequest: true);
    await open(t, gateway);

    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle(const Duration(milliseconds: 100));

    expect(gateway.requests, 1);
    expect(sheetTitle, findsNothing);
    expect(find.text(JovxNotificationsStrings.permissionEnabled), findsOneWidget);
    expect(gateway.settingsOpened, 0);
    await t.pump(const Duration(seconds: 5));
    await close(t);
  });

  testWidgets('still refused: the sheet stays with a hint, and the next tap opens the phone settings', (t) async {
    final gateway = _Gateway();
    await open(t, gateway);

    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));

    expect(sheetTitle, findsOneWidget);
    expect(find.byKey(const Key('notification-permission-hint')), findsOneWidget);
    expect(find.text(JovxNotificationsStrings.permissionOpenSettings), findsOneWidget);
    expect(gateway.settingsOpened, 0);

    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));

    expect(gateway.requests, 1, reason: 'the prompt is not asked again');
    expect(gateway.settingsOpened, 1);
    expect(sheetTitle, findsOneWidget);
    await close(t);
  });

  testWidgets('coming back from the phone settings with notifications on closes the sheet', (t) async {
    final gateway = _Gateway();
    await open(t, gateway);
    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));

    gateway.allowed = true;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.pumpAndSettle(const Duration(milliseconds: 100));

    expect(sheetTitle, findsNothing);
    expect(find.text(JovxNotificationsStrings.permissionEnabled), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await close(t);
  });

  testWidgets('a settings page that cannot be opened says so in one line', (t) async {
    final gateway = _Gateway()..opens = false;
    await open(t, gateway);
    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byKey(const Key('notification-permission-enable')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));

    expect(gateway.settingsOpened, 1);
    expect(find.byKey(const Key('notification-permission-settings-failed')), findsOneWidget);
    expect(find.text(JovxNotificationsStrings.permissionSettingsFailed), findsOneWidget);
    expect(find.byKey(const Key('notification-permission-hint')), findsNothing);
    await close(t);
  });

  group('the sheet closes once, never taking the inbox with it', () {
    final navigator = GlobalKey<NavigatorState>();

    /// The inbox as a page over another, so a second pop would be seen.
    Future<_Gateway> openOverPage(WidgetTester t) async {
      mockStorage(t);
      phone(t);
      final controller = ShellTestController(signedIn: true);
      addTearDown(controller.dispose);
      final gateway = _Gateway();
      await t.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: JovxPremiumTheme.light,
          builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
          home: const Scaffold(body: Text('الصفحة الأولى')),
        ),
      );
      unawaited(navigator.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(
          controller: controller,
          repository: _EmptyInbox(),
          offerNotificationsPermission: true,
          permissions: gateway,
        ),
      )));
      await t.pumpAndSettle(const Duration(milliseconds: 100));
      return gateway;
    }

    Future<void> needSettings(WidgetTester t) async {
      await t.tap(find.byKey(const Key('notification-permission-enable')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
    }

    testWidgets('two «back in the app» events pop the sheet once', (t) async {
      final gateway = await openOverPage(t);
      await needSettings(t);
      gateway.allowed = true;

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle(const Duration(milliseconds: 100));

      expect(sheetTitle, findsNothing);
      expect(find.byType(NotificationsScreen), findsOneWidget, reason: 'the inbox is still open');
      expect(find.text('الصفحة الأولى'), findsNothing);
      await t.pump(const Duration(seconds: 5));
      await close(t);
    });

    testWidgets('«ليس الآن» and the return from settings together pop once', (t) async {
      final gateway = await openOverPage(t);
      await needSettings(t);
      gateway.allowed = true;

      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.tap(find.byKey(const Key('notification-permission-later')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pumpAndSettle(const Duration(milliseconds: 100));

      expect(sheetTitle, findsNothing);
      expect(find.byType(NotificationsScreen), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await close(t);
    });
  });
}
