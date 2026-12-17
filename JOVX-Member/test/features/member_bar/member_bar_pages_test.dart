import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_guest_gate_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_member_location_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_shell_strings.dart';
import 'package:jovx_flutter_clean/core/router/app_shell.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_brand_panel.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_premium_bottom_nav.dart';
import 'package:jovx_flutter_clean/features/account/data/legal_document_repository.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_deletion_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_details_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/account_security_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/change_pin_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/legal_document_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/privacy_hub_screen.dart';
import 'package:jovx_flutter_clean/features/account/presentation/sensitive_account_route.dart';
import 'package:jovx_flutter_clean/features/app_update/presentation/app_update_screen.dart';
import 'package:jovx_flutter_clean/features/catalog/data/catalog_repository.dart';
import 'package:jovx_flutter_clean/features/family/presentation/family_screen.dart';
import 'package:jovx_flutter_clean/features/home/domain/home_offer.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_discounts_screen.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_location_repository.dart';
import 'package:jovx_flutter_clean/features/member_location/domain/member_place.dart';
import 'package:jovx_flutter_clean/features/member_location/presentation/member_location_controller.dart';
import 'package:jovx_flutter_clean/features/member_location/presentation/member_location_screen.dart';
import 'package:jovx_flutter_clean/features/membership/renewal_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notification_unread_count.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';
import 'package:jovx_flutter_clean/features/partners/presentation/partner_details_screen.dart';
import 'package:jovx_flutter_clean/features/points/presentation/points_screen.dart';
import 'package:jovx_flutter_clean/features/profile/presentation/profile_screen.dart';
import 'package:jovx_flutter_clean/features/savings/presentation/savings_screen.dart';
import 'package:jovx_flutter_clean/features/store/domain/product_place_repository.dart';
import 'package:jovx_flutter_clean/features/store/presentation/product_details_screen.dart';
import 'package:jovx_flutter_clean/features/support/presentation/support_screen.dart';
import 'package:jovx_flutter_clean/features/partners/domain/partner_directory.dart';

import 'member_bar_harness.dart';

const _account = Key('member-bar-account');
const _bell = Key('member-bar-bell');

class _LegalText implements LegalDocumentRepository {
  @override
  Future<String?> read(String key) async => 'نص قانوني قصير';
}

class _NoPlace implements ProductPlaceRepository {
  @override
  Future<DirectoryStore?> store(
    String storeId, {
    double? latitude,
    double? longitude,
  }) async => null;
}

class _NoLocation implements MemberLocationRepository {
  @override
  Future<SavedLocation?> read() async => null;
  @override
  Future<SavedLocation?> save(CapturedPosition position) async => null;
  @override
  Future<void> delete() async {}
}

class _NoPlaceStore implements MemberPlaceStore {
  @override
  Future<MemberPlace?> read() async => null;
  @override
  Future<void> write(MemberPlace place) async {}
  @override
  Future<void> clear() async {}
}

/// Every inner member page that must carry the bar, by name.
final Map<String, Widget Function(JovxController)> memberPages = {
  'account details': (c) => AccountDetailsScreen(controller: c),
  'account security hub': (c) => const AccountSecurityScreen(),
  'privacy hub': (c) => const PrivacyHubScreen(),
  'legal document': (c) =>
      LegalDocumentScreen(privacy: true, repository: _LegalText()),
  'support': (c) => const SupportScreen(),
  'support chat': (c) =>
      const SupportChatScreen(ticketId: 't1', fallbackSubject: 'خدمة العملاء'),
  'notifications': (c) => NotificationsScreen(controller: c),
  'family': (c) => const FamilyScreen(isFamilyAccount: false),
  'renewal': (c) => RenewalScreen(controller: c),
  'member location': (c) => MemberLocationScreen(
    controller: MemberLocationController(
      repository: _NoLocation(),
      places: _NoPlaceStore(),
    ),
  ),
  'app update': (c) => const AppUpdateScreen(version: _version),
  'points': (c) => PointsScreen(controller: c),
  'points history': (c) => PointsScreen(controller: c, historyOnly: true),
  'home discounts': (c) => HomeDiscountsScreen(appController: c),
  'product details': (c) => ProductDetailsScreen(
    offer: HomeOffer(
      id: 'p1',
      name: 'قهوة عربية',
      storeName: 'مقهى الشام',
      storeId: 's1',
      price: 1000,
      memberPrice: 900,
      discountPercent: 10,
    ),
    places: _NoPlace(),
  ),
  'partner details': (c) => PartnerDetailsScreen(
    controller: c,
    partner: const PartnerSummary(
      id: 'legacy-1',
      slug: 'p1',
      name: 'ناصيف',
      category: 'التسوق',
      discount: 15,
      imageUrl: '',
      description: '',
      location: 'الحسكة',
      featured: false,
    ),
  ),
  'savings': (c) => SavingsScreen(controller: c),
  'profile': (c) => ProfileScreen(controller: c),
};

Future<String> _version() async => '1.0.0+1';

Rect _rect(WidgetTester tester, Key key) {
  expect(find.byKey(key), findsOneWidget, reason: '$key');
  return tester.getRect(find.byKey(key));
}

/// The place of the two icons on Home at [size]: every other page must match.
({Rect account, Rect bell}) _reference(WidgetTester tester) =>
    (account: _rect(tester, _account), bell: _rect(tester, _bell));

void _expectIcons(
  WidgetTester tester,
  ({Rect account, Rect bell}) reference,
  String where,
) {
  expect(_rect(tester, _account), reference.account, reason: '$where: account');
  expect(_rect(tester, _bell), reference.bell, reason: '$where: bell');
}

void main() {
  setUpAll(loadAppFonts);

  group('the account is in the right corner, the bell at the left end', () {
    testWidgets('on Home', (tester) async {
      await pumpShell(tester);
      final ref = _reference(tester);
      // RTL: the account is the rightmost mark, the bell the leftmost.
      expect(ref.account.left, greaterThan(ref.bell.left));
      expect(ref.bell.width, 40);
      expect(ref.account.width, 40);
      // Each circle is 12 from its screen edge (390 wide).
      expect(ref.bell.left, 12);
      expect(390 - ref.account.right, 12);
      expect(ref.bell.top, ref.account.top);
      await closeApp(tester);
    });
  });

  for (final narrow in [false, true]) {
    final label = narrow ? '320 wide at text scale 1.3' : '390 wide';
    final size = narrow ? const Size(320, 640) : const Size(390, 844);
    final scale = narrow ? 1.3 : 1.0;

    group('the four tabs, $label', () {
      testWidgets('both icons at one place, still there after scrolling, the '
          'bottom bar visible', (tester) async {
        final shell = await pumpShell(tester, size: size, textScale: scale);
        final ref = _reference(tester);
        for (var tab = 0; tab < shellTabCount; tab++) {
          shell.selectExternalTab(tab);
          await settle(tester);
          expect(shell.currentIndex, tab);
          _expectIcons(tester, ref, 'tab $tab');
          expect(find.byType(JovxPremiumBottomNav), findsOneWidget);

          if (find.byType(Scrollable).evaluate().isNotEmpty) {
            await tester.dragFrom(
              Offset(size.width / 2, size.height / 2),
              const Offset(0, -400),
            );
            await settle(tester);
            _expectIcons(tester, ref, 'tab $tab scrolled');
            expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: 'tab $tab');
        }
        await closeApp(tester);
      });
    });

    group('every inner member page, $label', () {
      for (final entry in memberPages.entries) {
        testWidgets(entry.key, (tester) async {
          final shell = await pumpShell(tester, size: size, textScale: scale);
          final ref = _reference(tester);
          final controller = shell.widget.controller;

          expect(shell.pushMemberPage(() => entry.value(controller)), isTrue);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: entry.key);

          _expectIcons(tester, ref, entry.key);
          expect(
            find.byType(JovxPremiumBottomNav),
            findsOneWidget,
            reason: '${entry.key}: the bottom bar stays',
          );
          // A bar with a back button, and none on the cover.
          if (entry.key != 'points history') {
            expect(
              find.byWidgetPredicate(
                (widget) =>
                    widget is BackButton ||
                    (widget is JovxBrandCircleButton &&
                        widget.tooltip == JovxShellStrings.backTooltip),
              ),
              findsOneWidget,
              reason: '${entry.key}: back',
            );
          }

          if (find.byType(Scrollable).evaluate().isNotEmpty) {
            await tester.dragFrom(
              Offset(size.width / 2, size.height / 2),
              const Offset(0, -300),
            );
            await settle(tester);
            _expectIcons(tester, ref, '${entry.key} scrolled');
            expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: entry.key);
          // Close the page while the app is still up, as the member does.
          await tester.binding.handlePopRoute();
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '${entry.key}: back');
          await closeApp(tester);
        });
      }
    });
  }

  group('the exceptions have neither the icons nor the bottom bar', () {
    Future<BuildContext> openSecurity(WidgetTester tester) async {
      final shell = await pumpShell(tester);
      shell.pushMemberPage(() => const AccountSecurityScreen());
      await settle(tester);
      expect(find.byKey(_account), findsOneWidget);
      return tester.element(find.byType(AccountSecurityScreen));
    }

    testWidgets('the PIN page covers the shell, and back lands where it was', (
      tester,
    ) async {
      await openSecurity(tester);
      await tester.tap(find.byKey(const Key('security-change-pin')));
      await settle(tester);
      expect(find.byType(ChangePinScreen), findsOneWidget);
      expect(find.byKey(_account), findsNothing);
      expect(find.byKey(_bell), findsNothing);
      expect(find.byType(JovxPremiumBottomNav), findsNothing);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(ChangePinScreen), findsNothing);
      expect(find.byType(AccountSecurityScreen), findsOneWidget);
      expect(find.byKey(_account), findsOneWidget);
      expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('the account-deletion page, and a page opened from inside it', (
      tester,
    ) async {
      final context = await openSecurity(tester);
      unawaited(
        pushSensitiveAccountPage<void>(context, const AccountDeletionScreen()),
      );
      await settle(tester);
      expect(find.byType(AccountDeletionScreen), findsOneWidget);
      expect(find.byKey(_account), findsNothing);
      expect(find.byKey(_bell), findsNothing);
      expect(find.byType(JovxPremiumBottomNav), findsNothing);

      // The privacy link inside it opens on the same, root navigator.
      final deletion = tester.element(find.byType(AccountDeletionScreen));
      unawaited(
        Navigator.of(deletion).push<void>(
          MaterialPageRoute(
            builder: (_) =>
                LegalDocumentScreen(privacy: true, repository: _LegalText()),
          ),
        ),
      );
      await settle(tester);
      expect(find.byType(LegalDocumentScreen), findsOneWidget);
      expect(find.byKey(_account), findsNothing);
      expect(find.byType(JovxPremiumBottomNav), findsNothing);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(AccountDeletionScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(AccountDeletionScreen), findsNothing);
      expect(find.byType(AccountSecurityScreen), findsOneWidget);
      expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('the privacy hub opens the deletion page on the root too', (
      tester,
    ) async {
      final shell = await pumpShell(tester);
      shell.pushMemberPage(() => const PrivacyHubScreen());
      await settle(tester);
      await tester.tap(find.text('حذف الحساب والبيانات'));
      await settle(tester);
      expect(find.byType(AccountDeletionScreen), findsOneWidget);
      expect(find.byKey(_account), findsNothing);
      expect(find.byType(JovxPremiumBottomNav), findsNothing);
      await closeApp(tester);
    });

    testWidgets('a legal page outside the shell has a bar without the icons', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LegalDocumentScreen(privacy: false, repository: _LegalText()),
        ),
      );
      await tester.pump();
      expect(find.byKey(_account), findsNothing);
      expect(find.byKey(_bell), findsNothing);
      expect(find.text('الشروط والأحكام'), findsOneWidget);
    });
  });

  group('pushes open inside the shell', () {
    testWidgets('the bell and the account button', (tester) async {
      final controller = ShellTestController(signedIn: true);
      addTearDown(controller.dispose);
      await pumpShell(tester, controller: controller);
      await tester.tap(find.byKey(_bell));
      await settle(tester);
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.tap(find.byKey(_account));
      await settle(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a tapped push opens its member page in the shell', (
      tester,
    ) async {
      final shell = await pumpShell(tester);
      final context = tester.element(find.byType(AppShell));
      final controller = shell.widget.controller;
      for (final (action, page) in [
        ('savings', find.byType(SavingsScreen)),
        ('support', find.byType(SupportScreen)),
        ('profile', find.byType(ProfileScreen)),
      ]) {
        bool? opened;
        unawaited(
          openNotificationPayload(context, controller, {
            'action_type': action,
          }).then((value) => opened = value),
        );
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(opened, isTrue, reason: action);
        expect(page, findsOneWidget, reason: action);
        expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
        expect(find.byKey(_account), findsOneWidget, reason: action);
        expect(find.byKey(_bell), findsOneWidget, reason: action);
        expect(tester.takeException(), isNull, reason: action);
      }
      await closeApp(tester);
    });

    testWidgets('a push that finds a page on the root closes it first', (
      tester,
    ) async {
      final shell = await pumpShell(tester);
      final context = tester.element(find.byType(AppShell));
      unawaited(
        pushSensitiveAccountPage<void>(context, const AccountDeletionScreen()),
      );
      await settle(tester);
      expect(find.byType(JovxPremiumBottomNav), findsNothing);

      unawaited(
        openNotificationPayload(context, shell.widget.controller, {
          'action_type': 'savings',
        }),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(AccountDeletionScreen), findsNothing);
      expect(find.byType(SavingsScreen), findsOneWidget);
      expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
      await closeApp(tester);
    });

    testWidgets('a cold start waits for the shell to mount', (tester) async {
      var opened = false;
      unawaited(
        openJovxShellPage(() => const SupportScreen()).then((v) => opened = v),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(opened, isFalse, reason: 'there is no shell yet');
      await pumpShell(tester);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(opened, isTrue);
      expect(find.byType(SupportScreen), findsOneWidget);
      expect(find.byType(JovxPremiumBottomNav), findsOneWidget);
      await closeApp(tester);
    });
  });

  group('the same page is not stacked on itself', () {
    testWidgets('the account button on the profile', (tester) async {
      final shell = await pumpShell(tester);
      await tester.tap(find.byKey(_account));
      await settle(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      await tester.tap(find.byKey(_account));
      await settle(tester);
      await tester.tap(find.byKey(_account));
      await settle(tester);
      expect(find.byType(ProfileScreen, skipOffstage: false), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(ProfileScreen), findsNothing);
      expect(shell.currentIndex, homeTabIndex);
      await closeApp(tester);
    });

    testWidgets('the bell on the notifications page', (tester) async {
      final controller = ShellTestController(signedIn: true);
      addTearDown(controller.dispose);
      await pumpShell(tester, controller: controller);
      await tester.tap(find.byKey(_bell));
      await settle(tester);
      await tester.tap(find.byKey(_bell));
      await settle(tester);
      expect(
        find.byType(NotificationsScreen, skipOffstage: false),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(NotificationsScreen), findsNothing);
      await closeApp(tester);
    });
  });

  group('one unread-count request however many pages open', () {
    testWidgets('and the bell shows the count on every page', (tester) async {
      final controller = ShellTestController(signedIn: true);
      addTearDown(controller.dispose);
      final repository = CountingNotificationsRepository(total: 4);
      final unread = NotificationUnreadCount(
        controller: controller,
        repository: repository,
        firstLoadDelay: const Duration(milliseconds: 100),
      );
      addTearDown(unread.dispose);
      final shell = await pumpShell(
        tester,
        controller: controller,
        unread: unread,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(repository.requests, 1);

      for (final name in ['profile', 'legal document', 'savings', 'support']) {
        shell.pushMemberPage(() => memberPages[name]!(controller));
        await settle(tester);
        expect(
          find.byKey(const Key('notification-bell-badge')),
          findsOneWidget,
          reason: name,
        );
        expect(find.text('4'), findsWidgets, reason: name);
      }
      shell.selectExternalTab(storeTabIndex);
      await settle(tester);
      shell.selectExternalTab(cardTabIndex);
      await settle(tester);
      expect(repository.requests, 1, reason: 'opening pages asks nothing');
      await closeApp(tester);
    });

    testWidgets('and one more when the app returns to the foreground', (
      tester,
    ) async {
      final controller = ShellTestController(signedIn: true);
      addTearDown(controller.dispose);
      final repository = CountingNotificationsRepository(total: 1);
      final unread = NotificationUnreadCount(
        controller: controller,
        repository: repository,
      );
      addTearDown(unread.dispose);
      await pumpShell(tester, controller: controller, unread: unread);
      await tester.pump(const Duration(seconds: 1));
      expect(repository.requests, 1);

      // A push arrived while the app was in the background.
      repository.total = 2;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      expect(repository.requests, 2);
      expect(unread.value, 2);
      await closeApp(tester);
    });
  });

  group('a guest', () {
    testWidgets('sees both icons; the bell shows its notice and the account '
        'opens the guest profile', (tester) async {
      await pumpShell(tester);
      expect(find.byKey(_account), findsOneWidget);
      expect(find.byKey(_bell), findsOneWidget);

      await tester.tap(find.byKey(_bell));
      await settle(tester);
      expect(find.text(JovxGuestGateStrings.sheetTitle), findsOneWidget);
      expect(find.byType(NotificationsScreen), findsNothing);

      // Close the sheet by its barrier; the page below is still there.
      await tester.tapAt(const Offset(10, 10));
      await settle(tester);
      expect(find.text(JovxGuestGateStrings.sheetTitle), findsNothing);
      await tester.tap(find.byKey(_account));
      await settle(tester);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('أنت تستخدم التطبيق كزائر'), findsOneWidget);
      expect(find.byKey(_account), findsOneWidget);
      expect(find.byKey(_bell), findsOneWidget);
      await closeApp(tester);
    });
  });

  testWidgets('the location page keeps its own words', (tester) async {
    // Guards the title the bar shows for a page that reads it from strings.
    final shell = await pumpShell(tester);
    shell.pushMemberPage(
      () => MemberLocationScreen(
        controller: MemberLocationController(
          repository: _NoLocation(),
          places: _NoPlaceStore(),
        ),
      ),
    );
    await settle(tester);
    expect(find.text(JovxMemberLocationStrings.title), findsWidgets);
    await closeApp(tester);
  });
}
