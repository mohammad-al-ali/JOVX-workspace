import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/partner_registration/domain/partner_registration.dart';
import 'package:jovx_admin_flutter/features/partner_registration/partner_registration_providers.dart';
import 'package:jovx_admin_flutter/features/partner_store/domain/partner_store.dart';
import 'package:jovx_admin_flutter/features/partner_store/partner_store_providers.dart';
import 'package:jovx_admin_flutter/features/partner_store/presentation/partner_store_screen.dart';
import 'package:jovx_admin_flutter/features/partner_store/presentation/store_hours_screen.dart';

import '../../support/fake_partner_store.dart';

/// The server's lists: two cities with their areas, two categories.
class _Lists implements PartnerRegistrationRepository {
  bool fail = false;

  @override
  Future<RegistrationOptions> options() async {
    if (fail) throw const PartnerRegistrationException(PartnerRegistrationFailure.network);
    return const RegistrationOptions(
      cities: [LookupOption('c1', 'دمشق'), LookupOption('c2', 'حلب')],
      addresses: [
        AddressOption('a1', 'c1', 'المزة'),
        AddressOption('a3', 'c2', 'الفرقان'),
        AddressOption('a4', 'c2', 'الجميلية'),
      ],
      categories: [LookupOption('k1', 'الطعام'), LookupOption('k2', 'الملابس')],
    );
  }

  @override
  Future<String> register(NewPartner partner) async => throw UnimplementedError();
  @override
  Future<void> activate(String partnerId) async {}
}

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _open(WidgetTester tester, FakePartnerStore store, {_Lists? lists}) async {
  _tall(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        partnerStoreRepositoryProvider.overrideWithValue(store),
        partnerRegistrationRepositoryProvider.overrideWithValue(lists ?? _Lists()),
      ],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: const Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerStoreScreen(partnerId: 'p1', partnerName: 'خالد', storeId: 's1'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Finder _within(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

void main() {
  group('the store page', () {
    testWidgets('shows the store, that it has no hours and no map point yet', (tester) async {
      await _open(tester, FakePartnerStore());
      expect(find.text('محمصة الحارة'), findsWidgets);
      expect(find.text('الطعام · دمشق، المزة'), findsOneWidget);
      expect(_within('store-phone', 'غير محدد'), findsOneWidget);
      expect(find.text('لم تُحدَّد ساعات العمل بعد.'), findsOneWidget);
      expect(find.textContaining('بلا موقع على الخريطة'), findsOneWidget);
      expect(find.byKey(const Key('store-state-banner')), findsNothing);
      expect(find.byKey(const Key('store-suspend')), findsOneWidget);
    });

    testWidgets('a store that cannot be read offers a retry', (tester) async {
      final store = FakePartnerStore()..loadFails = PartnerStoreFailure.network;
      await _open(tester, store);
      expect(find.text('تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.'), findsOneWidget);
      store.loadFails = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('بيانات المتجر'), findsOneWidget);
    });

    testWidgets('suspending is confirmed, then the page offers only the way back', (tester) async {
      final store = FakePartnerStore();
      await _open(tester, store);
      await _tapKey(tester, 'store-suspend');
      expect(store.calls, isNot(contains('suspend')));
      await tester.tap(find.widgetWithText(FilledButton, 'إيقاف المتجر'));
      await tester.pumpAndSettle();
      expect(store.calls, contains('suspend'));
      expect(find.text('هذا المتجر موقوف ولا يظهر للأعضاء.'), findsOneWidget);
      expect(find.byKey(const Key('store-suspend')), findsNothing);
      await _tapKey(tester, 'store-reactivate');
      await tester.tap(find.widgetWithText(FilledButton, 'إعادة تفعيل المتجر'));
      await tester.pumpAndSettle();
      expect(store.calls, contains('reactivate'));
      expect(find.byKey(const Key('store-state-banner')), findsNothing);
    });

    testWidgets('a refused action is said in Arabic and nothing changes', (tester) async {
      final store = FakePartnerStore()..actionFails = PartnerStoreFailure.forbidden;
      await _open(tester, store);
      await _tapKey(tester, 'store-suspend');
      await tester.tap(find.widgetWithText(FilledButton, 'إيقاف المتجر'));
      await tester.pumpAndSettle();
      expect(find.text('ليست لديك صلاحية إدارة متاجر الشركاء.'), findsOneWidget);
      expect(find.byKey(const Key('store-suspend')), findsOneWidget);
    });

    testWidgets('a store waiting for its partner has no state to change', (tester) async {
      await _open(tester, FakePartnerStore(status: 'PENDING'));
      expect(find.text('يُفعَّل هذا المتجر مع تفعيل الشريك.'), findsOneWidget);
      expect(find.byKey(const Key('store-suspend')), findsNothing);
      expect(find.byKey(const Key('store-reactivate')), findsNothing);
    });
  });

  group('editing the store', () {
    testWidgets('a new city empties the area; the saved form comes back on the page', (tester) async {
      final store = FakePartnerStore();
      await _open(tester, store);
      await _tapKey(tester, 'store-edit');
      await tester.enterText(find.widgetWithText(TextField, 'اسم المتجر'), ' محمصة الحي ');
      await _tapKey(tester, 'store-city');
      await tester.tap(find.text('حلب').last);
      await tester.pumpAndSettle();
      await _tapKey(tester, 'store-edit-save');
      expect(find.text('اختر المنطقة.'), findsOneWidget);
      expect(store.calls, isNot(contains('save')));
      await tester.tap(find.byKey(const ValueKey('store-area-c2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الفرقان').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'هاتف المتجر (اختياري)'), '0955111222');
      await _tapKey(tester, 'store-edit-save');
      expect(store.saved!.name, ' محمصة الحي ');
      expect(store.saved!.cityId, 'c2');
      expect(store.saved!.addressId, 'a3');
      expect(find.text('تم حفظ بيانات المتجر.'), findsOneWidget);
      expect(find.text('الطعام · حلب، الفرقان'), findsOneWidget);
      expect(_within('store-phone', '0955111222'), findsOneWidget);
    });

    testWidgets('an empty name is refused on its box and nothing is sent', (tester) async {
      final store = FakePartnerStore();
      await _open(tester, store);
      await _tapKey(tester, 'store-edit');
      await tester.enterText(find.widgetWithText(TextField, 'اسم المتجر'), '  ');
      await _tapKey(tester, 'store-edit-save');
      expect(find.text('أدخل اسم المتجر.'), findsOneWidget);
      expect(find.text('راجع الحقول المعلّمة بالأحمر.'), findsOneWidget);
      expect(store.calls, isNot(contains('save')));
    });

    testWidgets('a link the server refuses is said on that link, the form stays', (tester) async {
      final store = FakePartnerStore()..actionFails = PartnerStoreFailure.invalidInstagram;
      await _open(tester, store);
      await _tapKey(tester, 'store-edit');
      await tester.enterText(find.widgetWithText(TextField, 'رابط إنستغرام (اختياري)'), 'https://example.com/x');
      await _tapKey(tester, 'store-edit-save');
      expect(find.text('رابط إنستغرام غير صالح. يجب أن يكون على instagram.com.'), findsOneWidget);
      expect(find.text('تعديل بيانات المتجر'), findsOneWidget);
      // Typing in the box takes the server's answer away.
      await tester.enterText(find.widgetWithText(TextField, 'رابط إنستغرام (اختياري)'), 'https://instagram.com/x');
      await tester.pumpAndSettle();
      expect(find.text('رابط إنستغرام غير صالح. يجب أن يكون على instagram.com.'), findsNothing);
    });

    testWidgets('lists that cannot be read offer a retry instead of an empty form', (tester) async {
      final lists = _Lists()..fail = true;
      await _open(tester, FakePartnerStore(), lists: lists);
      await _tapKey(tester, 'store-edit');
      expect(find.byKey(const Key('store-edit-save')), findsNothing);
      lists.fail = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('store-edit-save')), findsOneWidget);
    });
  });

  group('opening hours', () {
    testWidgets('a week never set starts open every day; a closed day is saved closed', (tester) async {
      final store = FakePartnerStore();
      await _open(tester, store);
      await _tapKey(tester, 'store-edit-hours');
      await _tapKey(tester, 'store-hours-open-5');
      await _tapKey(tester, 'store-hours-save');
      expect(store.hours.map((d) => d.weekday), [1, 2, 3, 4, 5, 6, 7]);
      expect(store.hours[4].closed, isTrue);
      expect(store.hours[0].opensAt, '09:00');
      expect(store.hours[0].closesAt, '21:00');
      expect(find.text('تم حفظ ساعات العمل.'), findsOneWidget);
      expect(_within('store-day-5', 'مغلق'), findsOneWidget);
      expect(_within('store-day-6', '09:00 – 21:00'), findsOneWidget);
    });

    Future<List<StoreDay>?> edit(
      WidgetTester tester, {
      required List<StoreDay> initial,
      required TimeOfDay picked,
      required Future<void> Function() act,
    }) async {
      _tall(tester);
      List<StoreDay>? sent;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAdminTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StoreHoursScreen(
              initial: initial,
              pickTime: (_, _) async => picked,
              onSave: (week) async {
                sent = week;
                return null;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await act();
      return sent;
    }

    testWidgets('equal opening and closing times are refused before sending', (tester) async {
      final sent = await edit(
        tester,
        initial: const [],
        picked: const TimeOfDay(hour: 9, minute: 0),
        act: () async {
          await _tapKey(tester, 'store-hours-closes-6');
          await _tapKey(tester, 'store-hours-save');
        },
      );
      expect(sent, isNull);
      expect(find.text('وقت الفتح والإغلاق لا يكونان متساويين.'), findsWidgets);
    });

    testWidgets('closing before opening is kept and said to run past midnight', (tester) async {
      final sent = await edit(
        tester,
        initial: const [],
        picked: const TimeOfDay(hour: 2, minute: 30),
        act: () async {
          await _tapKey(tester, 'store-hours-closes-6');
          expect(find.text('حتى بعد منتصف الليل'), findsOneWidget);
          await _tapKey(tester, 'store-hours-save');
        },
      );
      expect(sent!.firstWhere((d) => d.weekday == 6).closesAt, '02:30');
    });

    testWidgets('the first day can be applied to the whole week', (tester) async {
      final sent = await edit(
        tester,
        initial: const [],
        picked: const TimeOfDay(hour: 8, minute: 15),
        act: () async {
          await _tapKey(tester, 'store-hours-opens-6');
          await _tapKey(tester, 'store-hours-copy');
          await _tapKey(tester, 'store-hours-save');
        },
      );
      expect(sent!.map((d) => d.opensAt).toSet(), {'08:15'});
    });

    testWidgets('a refused week is said above the button and the page stays', (tester) async {
      final store = FakePartnerStore();
      await _open(tester, store);
      await _tapKey(tester, 'store-edit-hours');
      store.actionFails = PartnerStoreFailure.invalidHours;
      await _tapKey(tester, 'store-hours-save');
      expect(find.text('ساعات العمل غير صالحة. راجع أوقات كل يوم.'), findsOneWidget);
      expect(find.byKey(const Key('store-hours-save')), findsOneWidget);
    });
  });
}
