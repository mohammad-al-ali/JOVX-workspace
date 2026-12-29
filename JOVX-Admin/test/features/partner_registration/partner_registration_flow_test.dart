import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/partner_registration/domain/partner_registration.dart';
import 'package:jovx_admin_flutter/features/partner_registration/presentation/partner_registration_controller.dart';
import 'package:jovx_admin_flutter/features/partners/partners_screen.dart';

import '../../admin_commerce_phase3_test.dart';

class _FakeRegistration implements PartnerRegistrationRepository {
  final calls = <String>[];
  PartnerRegistrationException? createFails;
  int activationFailures = 0;
  NewPartner? sent;
  bool optionsFail = false;

  @override
  Future<RegistrationOptions> options() async {
    if (optionsFail) throw const PartnerRegistrationException(PartnerRegistrationFailure.network);
    return const RegistrationOptions(
      cities: [LookupOption('c1', 'دمشق')],
      addresses: [AddressOption('a1', 'c1', 'المزة')],
      categories: [LookupOption('k1', 'الطعام')],
    );
  }

  @override
  Future<String> register(NewPartner partner) async {
    calls.add('register');
    sent = partner;
    if (createFails != null) throw createFails!;
    if (activationFailures > 0) {
      activationFailures--;
      throw const PartnerNotActivatedException('p-1', PartnerRegistrationFailure.network);
    }
    return 'p-1';
  }

  @override
  Future<void> activate(String partnerId) async {
    calls.add('activate:$partnerId');
    if (activationFailures > 0) {
      activationFailures--;
      throw const PartnerRegistrationException(PartnerRegistrationFailure.network);
    }
  }
}

const _newPartner = NewPartner(
  name: 'B',
  categoryId: 'k1',
  phone: '0944123456',
  pin: '483920',
  discountPercent: 10,
  cityId: 'c1',
  addressId: 'a1',
);

void main() {
  group('PartnerRegistrationController', () {
    test('create and activate in one call', () async {
      final repo = _FakeRegistration();
      final controller = PartnerRegistrationController(repo);
      expect(await controller.submit(_newPartner), isA<RegistrationDone>());
      expect(repo.calls, ['register']);
    });

    test('a failed activation is retried without creating again', () async {
      final repo = _FakeRegistration()..activationFailures = 2;
      final controller = PartnerRegistrationController(repo);
      expect(await controller.submit(_newPartner), isA<RegistrationNotActivated>());
      expect(controller.awaitingActivation, isTrue);
      expect(await controller.retryActivation(), isA<RegistrationNotActivated>());
      // Even submitting the form again only activates.
      expect(await controller.submit(_newPartner), isA<RegistrationDone>());
      expect(controller.awaitingActivation, isFalse);
      expect(repo.calls, ['register', 'activate:p-1', 'activate:p-1']);
    });

    test('a refused create reports its reason and keeps nothing pending', () async {
      final repo = _FakeRegistration()..createFails = const PartnerRegistrationException(PartnerRegistrationFailure.phoneTaken);
      final controller = PartnerRegistrationController(repo);
      final outcome = await controller.submit(_newPartner);
      expect((outcome as RegistrationFailed).reason, PartnerRegistrationFailure.phoneTaken);
      expect(controller.awaitingActivation, isFalse);
    });
  });

  group('activating a pending partner from the list', () {
    Future<void> openList(WidgetTester tester, _FakeRegistration registration) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await showWorkspace(tester, PartnersScreen(repository: CommerceWorkspaceFixture(), registration: registration));
      await tester.pumpAndSettle();
    }

    testWidgets('only the pending row offers تفعيل, and it activates that partner', (tester) async {
      final registration = _FakeRegistration();
      await openList(tester, registration);
      expect(find.text('تفعيل'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('تفعيل'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('تفعيل'));
      await tester.pumpAndSettle();
      expect(registration.calls, ['activate:p2']);
      expect(find.text('تم تفعيل الشريك.'), findsOneWidget);
    });

    testWidgets('a refused activation shows its Arabic message', (tester) async {
      final registration = _FakeRegistration()..activationFailures = 1;
      await openList(tester, registration);
      await tester.scrollUntilVisible(find.text('تفعيل'), 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('تفعيل'));
      await tester.pumpAndSettle();
      expect(find.text('تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.'), findsOneWidget);
    });
  });

  group('add partner page', () {
    Future<void> openForm(WidgetTester tester, PartnerRegistrationRepository registration) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await showWorkspace(tester, PartnersScreen(repository: CommerceWorkspaceFixture(), registration: registration));
      await tester.tap(find.byKey(const Key('search-tools')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('partner-add')));
      await tester.pumpAndSettle();
    }

    // The fake's lists hold one category, one city and one area: the page picks them itself.
    Future<void> fill(WidgetTester tester) async {
      await tester.enterText(find.widgetWithText(TextField, 'اسم الشريك'), 'مخبز الأمل');
      await tester.enterText(find.widgetWithText(TextField, 'رقم هاتف الدخول'), '0944123456');
    }

    Future<void> submit(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('partner-create-submit')));
      await tester.pumpAndSettle();
    }

    testWidgets('opens as a page with its four cards, the only choices already made', (tester) async {
      await openForm(tester, _FakeRegistration());
      for (final title in ['بيانات الشريك', 'العنوان', 'الدخول إلى التطبيق', 'الخصم والتواصل']) {
        expect(find.text(title), findsOneWidget);
      }
      expect(find.text('الطعام'), findsOneWidget);
      expect(find.text('دمشق'), findsOneWidget);
      expect(find.text('المزة'), findsOneWidget);
    });

    testWidgets('creates, activates and shows the sign-in data to hand over', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await submit(tester);
      expect(registration.calls, ['register']);
      expect(registration.sent!.categoryId, 'k1');
      expect(registration.sent!.cityId, 'c1');
      expect(registration.sent!.addressId, 'a1');
      expect(find.text('تم إنشاء الشريك'), findsWidgets);
      expect(find.text('بيانات دخول الشريك'), findsOneWidget);
      expect(find.textContaining('مخبز الأمل'), findsWidgets);
      expect(find.text('0944123456'), findsOneWidget);
      expect(find.text(registration.sent!.pin), findsOneWidget);
    });

    testWidgets('«تم» goes back to the list, which reads the partners again', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      final list = CommerceWorkspaceFixture.latest!;
      final readsBefore = list.calls.length;
      await fill(tester);
      await submit(tester);
      await tester.tap(find.text('تم'));
      await tester.pumpAndSettle();
      expect(find.byType(PartnersScreen), findsOneWidget);
      expect(list.calls.length, readsBefore + 1);
      expect(find.textContaining('تم إنشاء الشريك "مخبز الأمل"'), findsOneWidget);
    });

    testWidgets('an empty form marks its boxes and sends nothing', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await submit(tester);
      expect(registration.calls, isEmpty);
      expect(find.text('أدخل اسم شريك صحيح.'), findsOneWidget);
      expect(find.text('أدخل رقم هاتف الدخول.'), findsOneWidget);
      expect(find.text('راجع الحقول المعلّمة بالأحمر.'), findsOneWidget);
    });

    testWidgets('a discount and a PIN typed in Arabic digits are sent as Latin ones', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await tester.enterText(find.widgetWithText(TextField, 'الخصم الافتراضي'), '٧٫٥');
      await tester.enterText(find.widgetWithText(TextField, 'رمز سري مؤقت من 6 أرقام'), '٢٧٤٩٥١');
      await submit(tester);
      expect(registration.sent!.discountPercent, 7.5);
      expect(registration.sent!.pin, '274951');
    });

    testWidgets('an easy PIN is refused on its box before anything is sent', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await tester.enterText(find.widgetWithText(TextField, 'رمز سري مؤقت من 6 أرقام'), '111111');
      await submit(tester);
      expect(registration.calls, isEmpty);
      expect(find.text('اختر رمزًا سريًا مؤقتًا أقوى وتجنب الأرقام المتكررة أو المتسلسلة.'), findsOneWidget);
    });

    testWidgets('the optional WhatsApp contact phone is labelled and sent as typed', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      expect(find.widgetWithText(TextField, 'رقم تواصل الشريك (واتساب) - اختياري'), findsOneWidget);
      expect(find.textContaining('وليس رقم الدخول'), findsOneWidget);
      await fill(tester);
      await tester.enterText(find.widgetWithText(TextField, 'رقم تواصل الشريك (واتساب) - اختياري'), ' 0955111222 ');
      await submit(tester);
      expect(registration.sent!.contactPhone, ' 0955111222 ');
      expect(registration.sent!.phone, '0944123456');
    });

    testWidgets('left empty, no contact phone goes with the partner', (tester) async {
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await submit(tester);
      expect(registration.sent!.contactPhone, '');
    });

    testWidgets('a failed activation offers retrying only the activation', (tester) async {
      final registration = _FakeRegistration()..activationFailures = 2;
      await openForm(tester, registration);
      await fill(tester);
      await submit(tester);
      expect(find.text('لم يكتمل تفعيل "مخبز الأمل"'), findsOneWidget);
      await tester.tap(find.text('إعادة التفعيل'));
      await tester.pumpAndSettle();
      expect(find.text('لم يكتمل تفعيل "مخبز الأمل"'), findsOneWidget);
      await tester.tap(find.text('إعادة التفعيل'));
      await tester.pumpAndSettle();
      expect(registration.calls, ['register', 'activate:p-1', 'activate:p-1']);
      expect(find.text('بيانات دخول الشريك'), findsOneWidget);
    });

    testWidgets('a taken phone is said on the phone box and the form keeps what was typed', (tester) async {
      final registration = _FakeRegistration()
        ..createFails = const PartnerRegistrationException(PartnerRegistrationFailure.phoneTaken);
      await openForm(tester, registration);
      await fill(tester);
      await submit(tester);
      expect(find.text('رقم الهاتف مسجل مسبقًا لحساب آخر.'), findsOneWidget);
      expect(find.text('بيانات دخول الشريك'), findsNothing);
      expect(find.text('مخبز الأمل'), findsOneWidget);
      // Typing in the box takes the server's answer away.
      await tester.enterText(find.widgetWithText(TextField, 'رقم هاتف الدخول'), '0944000111');
      await tester.pumpAndSettle();
      expect(find.text('رقم الهاتف مسجل مسبقًا لحساب آخر.'), findsNothing);
    });

    testWidgets('a failure with no box of its own is said above the button', (tester) async {
      final registration = _FakeRegistration()
        ..createFails = const PartnerRegistrationException(PartnerRegistrationFailure.forbidden);
      await openForm(tester, registration);
      await fill(tester);
      await submit(tester);
      expect(find.byKey(const Key('partner-create-banner')), findsOneWidget);
      expect(find.text('ليست لديك صلاحية إضافة شريك.'), findsOneWidget);
    });

    testWidgets('the area list follows the city, starting from administration\'s usual ones', (tester) async {
      final registration = _TwoCities();
      await openForm(tester, registration);
      expect(find.text('حلب'), findsOneWidget);
      expect(find.text('الفرقان'), findsOneWidget);
      await tester.tap(find.text('حلب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('دمشق').last);
      await tester.pumpAndSettle();
      // Damascus has two areas and no usual one: the box waits for a choice.
      expect(find.text('الفرقان'), findsNothing);
      await fill(tester);
      await submit(tester);
      expect(registration.calls, isEmpty);
      expect(find.text('اختر المنطقة.'), findsOneWidget);
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المزة').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الملابس').last);
      await tester.pumpAndSettle();
      await submit(tester);
      expect(registration.sent!.cityId, 'c1');
      expect(registration.sent!.addressId, 'a1');
      expect(registration.sent!.categoryId, 'k2');
    });

    testWidgets('lists that cannot be read offer a retry instead of an empty form', (tester) async {
      final registration = _FakeRegistration()..optionsFail = true;
      await openForm(tester, registration);
      expect(find.text('تعذر الاتصال بالخادم. تحقق من الاتصال وحاول مجددًا.'), findsOneWidget);
      expect(find.byKey(const Key('partner-create-submit')), findsNothing);
      registration.optionsFail = false;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('بيانات الشريك'), findsOneWidget);
    });
  });
}

/// Two cities and two categories, with Aleppo and its area as the usual ones.
class _TwoCities extends _FakeRegistration {
  @override
  Future<RegistrationOptions> options() async => const RegistrationOptions(
    cities: [LookupOption('c1', 'دمشق'), LookupOption('c2', 'حلب')],
    addresses: [
      AddressOption('a1', 'c1', 'المزة'),
      AddressOption('a2', 'c1', 'المالكي'),
      AddressOption('a3', 'c2', 'الفرقان'),
      AddressOption('a4', 'c2', 'الجميلية'),
    ],
    categories: [LookupOption('k1', 'الطعام'), LookupOption('k2', 'الملابس')],
    defaultCityId: 'c2',
    defaultAddressId: 'a3',
  );
}
