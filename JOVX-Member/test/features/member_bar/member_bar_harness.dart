
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/core/router/app_shell.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notification_unread_count.dart';
import 'package:jovx_flutter_clean/features/savings/domain/savings_models.dart';

/// A controller with no network. [signedIn] decides what `loggedIn` says; a
/// guest is the default.
class ShellTestController extends JovxController {
  ShellTestController({this.signedIn = false});

  bool signedIn;

  @override
  bool get loggedIn => signedIn;

  @override
  Future<PublicCatalog?> loadCatalog({bool force = false}) async => null;
  @override
  Future<void> refreshPointsBalance() async {}
  @override
  Future<SavingsSnapshot?> refreshSavings({bool force = false}) async => null;
  @override
  Future<void> refreshMember() async {}

  void change({required bool signedIn}) {
    this.signedIn = signedIn;
    notifyListeners();
  }
}

/// Counts the unread-count requests the shell makes.
class CountingNotificationsRepository extends NotificationsRepository {
  CountingNotificationsRepository({this.total = 0});

  int total;
  int requests = 0;

  @override
  Future<JovxNotificationCount> unreadCount() async {
    requests++;
    return JovxNotificationCount(
      total: total,
      store: 0,
      support: 0,
      rewards: 0,
      jovx: total,
    );
  }

  @override
  Future<JovxNotificationCount?> unreadCountCached() async => null;
}

Future<void> loadAppFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final fonts = FontLoader('IBMPlexSansArabic')
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));
  await fonts.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

void mockStorage(WidgetTester tester) {
  SharedPreferences.setMockInitialValues({});
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    channel,
    (_) async => null,
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
}

void phone(WidgetTester tester, {Size size = const Size(390, 844)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// The app as the member sees it: the theme, RTL, the text scale, and the
/// shell with its key. The shell's own unread count comes from [unread].
Future<JovxAppShellState> pumpShell(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  JovxController? controller,
  NotificationUnreadCount? unread,
}) async {
  mockStorage(tester);
  phone(tester, size: size);
  final shellController = controller ?? ShellTestController();
  if (controller == null) addTearDown(shellController.dispose);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: JovxPremiumTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
        home: AppShell(
          key: jovxAppShellKey,
          controller: shellController,
          unreadCount: unread,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  return tester.state<JovxAppShellState>(find.byType(AppShell));
}

Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 20));
}

/// Lets a page open or close.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}
