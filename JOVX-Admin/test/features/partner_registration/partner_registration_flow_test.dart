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

  @override
  Future<RegistrationOptions> options() async => const RegistrationOptions(
    cities: [LookupOption('c1', 'دمشق')],
    addresses: [AddressOption('a1', 'c1', 'المزة')],
    categories: [LookupOption('k1', 'الطعام')],
  );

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

  group('add partner dialog', () {
    Future<void> openForm(WidgetTester tester, _FakeRegistration registration) async {
      await showWorkspace(tester, PartnersScreen(repository: CommerceWorkspaceFixture(), registration: registration));
      await tester.tap(find.text('إضافة شريك'));
      await tester.pumpAndSettle();
    }

    Future<void> pick(WidgetTester tester, String field, String option) async {
      await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, field).first, warnIfMissed: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    Future<void> fill(WidgetTester tester) async {
      await tester.enterText(find.widgetWithText(TextField, 'اسم الشريك'), 'مخبز الأمل');
      await tester.enterText(find.widgetWithText(TextField, 'رقم هاتف الدخول'), '0944123456');
      await pick(tester, 'اختر التصنيف', 'الطعام');
      await tester.tap(find.text('بيانات الدخول والتفاصيل'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المدينة').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('دمشق').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('المنطقة').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('المزة').last);
      await tester.pumpAndSettle();
    }

    testWidgets('creates, activates and tells the admin', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await tester.tap(find.text('إنشاء الشريك'));
      await tester.pumpAndSettle();
      expect(registration.calls, ['register']);
      expect(registration.sent!.categoryId, 'k1');
      expect(registration.sent!.cityId, 'c1');
      expect(registration.sent!.addressId, 'a1');
      expect(find.text('بيانات دخول الشريك'), findsOneWidget);
      expect(find.textContaining('مخبز الأمل'), findsWidgets);
    });

    testWidgets('a discount and a PIN typed in Arabic digits are sent as Latin ones', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await tester.enterText(find.widgetWithText(TextField, 'أدخل نسبة الخصم'), '٧٫٥');
      await tester.enterText(find.widgetWithText(TextField, '000000'), '٢٧٤٩٥١');
      await tester.tap(find.text('إنشاء الشريك'));
      await tester.pumpAndSettle();
      expect(registration.sent!.discountPercent, 7.5);
      expect(registration.sent!.pin, '274951');
    });

    testWidgets('the optional WhatsApp contact phone is labelled and sent as typed', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      expect(find.widgetWithText(TextField, 'رقم تواصل الشريك (واتساب) - اختياري'), findsOneWidget);
      expect(find.textContaining('وليس رقم الدخول'), findsOneWidget);
      await fill(tester);
      await tester.enterText(find.widgetWithText(TextField, 'رقم تواصل الشريك (واتساب) - اختياري'), ' 0955111222 ');
      await tester.tap(find.text('إنشاء الشريك'));
      await tester.pumpAndSettle();
      expect(registration.sent!.contactPhone, ' 0955111222 ');
      expect(registration.sent!.phone, '0944123456');
    });

    testWidgets('left empty, no contact phone goes with the partner', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final registration = _FakeRegistration();
      await openForm(tester, registration);
      await fill(tester);
      await tester.tap(find.text('إنشاء الشريك'));
      await tester.pumpAndSettle();
      expect(registration.sent!.contactPhone, '');
    });

    testWidgets('a failed activation offers retrying only the activation', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final registration = _FakeRegistration()..activationFailures = 2;
      await openForm(tester, registration);
      await fill(tester);
      await tester.tap(find.text('إنشاء الشريك'));
      await tester.pumpAndSettle();
      expect(find.text('لم يكتمل تفعيل "مخبز الأمل"'), findsOneWidget);
      await tester.tap(find.text('إعادة التفعيل'));
      await tester.pumpAndSettle();
      expect(find.text('لم يكتمل تفعيل "مخبز الأمل"'), findsOneWidget);
      await tester.tap(find.text('إعادة التفعيل'));
      await tester.pumpAndSettle();
      expect(registration.calls, ['register', 'activate:p-1', 'activate:p-1']);
      expect(find.text('بيانات دخول الشريك'), findsOneWidget);
    });

    testWidgets('a taken phone shows its Arabic message and nothing is kept pending', (tester) async {
      tester.view.physicalSize = const Size(900, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final registration = _FakeRegistration()
        ..createFails = const PartnerRegistrationException(PartnerRegistrationFailure.phoneTaken);
      await openForm(tester, registration);
      await fill(tester);
      await tester.tap(find.text('إنشاء الشريك'));
      await tester.pumpAndSettle();
      expect(find.text('رقم الهاتف مسجل مسبقًا لحساب آخر.'), findsOneWidget);
      expect(find.text('بيانات دخول الشريك'), findsNothing);
    });
  });
}
