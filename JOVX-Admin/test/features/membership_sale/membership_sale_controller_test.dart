import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/membership_sale/domain/membership_sale.dart';
import 'package:jovx_admin_flutter/features/membership_sale/membership_sale_providers.dart';
import 'package:jovx_admin_flutter/features/membership_sale/presentation/membership_sale_controller.dart';
import 'package:jovx_admin_flutter/features/membership_sale/presentation/membership_sale_screen.dart';
import 'package:jovx_admin_flutter/features/membership_sale/presentation/membership_sale_strings.dart';

const _plan = SalePlan(
  id: 'plan-1',
  name: 'بلاتينية',
  priceAmount: 150000,
  currency: 'SYP',
  durationMonths: 12,
);

class _FakeSales implements MembershipSaleRepository {
  List<SalePlan> plans = const [_plan];
  MembershipSaleFailure? plansFail;
  final failures = <MembershipSaleFailure>[];
  final requestIds = <String>[];
  MembershipSale? sent;

  @override
  Future<List<SalePlan>> activePlans() async {
    if (plansFail != null) throw MembershipSaleException(plansFail!);
    return plans;
  }

  @override
  Future<SoldMembership> sell(String requestId, MembershipSale sale) async {
    requestIds.add(requestId);
    sent = sale;
    if (failures.isNotEmpty) {
      throw MembershipSaleException(failures.removeAt(0));
    }
    return SoldMembership(
      memberNumber: 'JX-000042',
      expiresAt: DateTime(2027, 12, 8),
    );
  }
}

const _sale = MembershipSale(
  name: 'أحمد',
  phone: '0944123456',
  cardCode: 'JOVX-000123',
  recoveryCode: 'RC-ABCD-EFGH-2345',
  planId: 'plan-1',
);

/// Stands for the camera.
Future<String?> _scan(BuildContext context) async => 'JOVX-000123';

Future<_FakeSales> _pump(WidgetTester tester, [_FakeSales? fake]) async {
  final repository = fake ?? _FakeSales();
  tester.view.physicalSize = const Size(400, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        membershipSaleRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: MembershipSaleScreen(scanCard: _scan),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repository;
}

Future<void> _fill(
  WidgetTester tester, {
  String code = 'rc-abcd-efgh-2345',
}) async {
  await tester.enterText(find.byKey(const Key('sale-name')), 'أحمد');
  await tester.enterText(find.byKey(const Key('sale-phone')), '0944123456');
  await tester.tap(find.byKey(const Key('sale-card-code')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('sale-recovery-code')), code);
}

void main() {
  const strings = MembershipSaleStrings();

  group('looksLikeRecoveryCode', () {
    test('accepts the printed form, any case, spaces and no prefix', () {
      expect(looksLikeRecoveryCode('RC-ABCD-EFGH-2345'), isTrue);
      expect(looksLikeRecoveryCode(' rc abcd efgh 2345 '), isTrue);
      expect(looksLikeRecoveryCode('abcdefgh2345'), isTrue);
      // Twelve symbols that happen to start with RC are a whole code.
      expect(looksLikeRecoveryCode('RCAB-CDEF-GH23'), isTrue);
    });

    test('rejects other shapes', () {
      expect(looksLikeRecoveryCode(''), isFalse);
      expect(looksLikeRecoveryCode('RC-ABCD-EFGH-234'), isFalse);
      expect(looksLikeRecoveryCode('RC-ABCD-EFGH-23456'), isFalse);
      expect(looksLikeRecoveryCode('XX-ABCD-EFGH-2345'), isFalse);
      expect(looksLikeRecoveryCode('RC-ABCD-EFGH-23_5'), isFalse);
    });
  });

  group('MembershipSaleController', () {
    test('makes one UUID request id per form', () {
      final a = MembershipSaleController(_FakeSales());
      final b = MembershipSaleController(_FakeSales());
      final uuid = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(a.requestId, matches(uuid));
      expect(a.requestId, isNot(b.requestId));
    });

    test('loads the plans', () async {
      final controller = MembershipSaleController(_FakeSales());
      await controller.loadPlans();
      expect(controller.plans.single.id, 'plan-1');
      expect(controller.plansFailure, isNull);
      expect(controller.loadingPlans, isFalse);
    });

    test('reports why the plans did not load, and loads on retry', () async {
      final repo = _FakeSales()..plansFail = MembershipSaleFailure.network;
      final controller = MembershipSaleController(repo);
      await controller.loadPlans();
      expect(controller.plansFailure, MembershipSaleFailure.network);
      repo.plansFail = null;
      await controller.loadPlans();
      expect(controller.plansFailure, isNull);
      expect(controller.plans, hasLength(1));
    });

    test('a recorded sale is kept and ends the form', () async {
      final repo = _FakeSales();
      final controller = MembershipSaleController(repo, requestId: 'r-1');
      expect(await controller.submit(_sale), isTrue);
      expect(controller.sold!.memberNumber, 'JX-000042');
      expect(controller.failure, isNull);
      expect(controller.busy, isFalse);
      // A second tap cannot sell again.
      expect(await controller.submit(_sale), isFalse);
      expect(repo.requestIds, ['r-1']);
    });

    test('a retry after a failure reuses the request id', () async {
      final repo = _FakeSales()
        ..failures.addAll([
          MembershipSaleFailure.network,
          MembershipSaleFailure.cardNotAvailable,
        ]);
      final controller = MembershipSaleController(repo);
      expect(await controller.submit(_sale), isFalse);
      expect(controller.failure, MembershipSaleFailure.network);
      expect(await controller.submit(_sale), isFalse);
      expect(controller.failure, MembershipSaleFailure.cardNotAvailable);
      expect(await controller.submit(_sale), isTrue);
      expect(controller.failure, isNull);
      expect(repo.requestIds, List.filled(3, controller.requestId));
    });

    test('ignores a submit while one is running', () async {
      final repo = _FakeSales();
      final controller = MembershipSaleController(repo);
      final first = controller.submit(_sale);
      expect(controller.busy, isTrue);
      expect(await controller.submit(_sale), isFalse);
      expect(await first, isTrue);
      expect(repo.requestIds, hasLength(1));
    });
  });

  group('MembershipSaleScreen', () {
    testWidgets('sells and shows the member number and expiry', (tester) async {
      final repo = await _pump(tester);
      await _fill(tester);
      await tester.tap(find.byKey(const Key('sale-submit')));
      await tester.pumpAndSettle();

      expect(repo.sent!.name, 'أحمد');
      expect(repo.sent!.phone, '0944123456');
      expect(repo.sent!.cardCode, 'JOVX-000123');
      expect(repo.sent!.recoveryCode, 'rc-abcd-efgh-2345');
      expect(repo.sent!.planId, 'plan-1');
      expect(find.text(strings.soldTitle), findsOneWidget);
      expect(find.text('JX-000042'), findsOneWidget);
      expect(find.text('08/12/2027'), findsOneWidget);
      // The typed code is not on screen any more.
      expect(find.textContaining('abcd'), findsNothing);
    });

    testWidgets('a badly shaped recovery code is not sent', (tester) async {
      final repo = await _pump(tester);
      await _fill(tester, code: 'RC-ABCD');
      await tester.tap(find.byKey(const Key('sale-submit')));
      await tester.pumpAndSettle();
      expect(find.text(strings.recoveryCodeShape), findsOneWidget);
      expect(repo.requestIds, isEmpty);
    });

    testWidgets('empty fields are not sent', (tester) async {
      final repo = await _pump(tester);
      await tester.tap(find.byKey(const Key('sale-submit')));
      await tester.pumpAndSettle();
      expect(find.text(strings.required), findsNWidgets(2));
      expect(find.text(strings.scanRequired), findsOneWidget);
      expect(repo.requestIds, isEmpty);
    });

    testWidgets('the first plan is chosen and the recovery code may be empty', (
      tester,
    ) async {
      final repo = await _pump(tester);
      await _fill(tester, code: '');
      await tester.tap(find.byKey(const Key('sale-submit')));
      await tester.pumpAndSettle();
      expect(repo.sent!.planId, 'plan-1');
      expect(repo.sent!.recoveryCode, isEmpty);
      expect(
        find.text(strings.soldNote(sentRecoveryCode: false)),
        findsOneWidget,
      );
    });

    testWidgets('a refused sale shows its Arabic reason and can be retried', (
      tester,
    ) async {
      final repo = _FakeSales()
        ..failures.add(MembershipSaleFailure.cardNotAvailable);
      await _pump(tester, repo);
      await _fill(tester);
      await tester.tap(find.byKey(const Key('sale-submit')));
      await tester.pumpAndSettle();
      expect(
        find.text(strings.failure(MembershipSaleFailure.cardNotAvailable)),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('sale-submit')));
      await tester.pumpAndSettle();
      expect(find.text(strings.soldTitle), findsOneWidget);
      expect(repo.requestIds.toSet(), hasLength(1));
    });

    testWidgets('no active plan: the sale cannot be sent', (tester) async {
      await _pump(tester, _FakeSales()..plans = const []);
      expect(find.text(strings.noPlans), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('sale-submit')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('plans that fail to load can be retried', (tester) async {
      final repo = _FakeSales()..plansFail = MembershipSaleFailure.forbidden;
      await _pump(tester, repo);
      expect(
        find.text(strings.failure(MembershipSaleFailure.forbidden)),
        findsOneWidget,
      );
      repo.plansFail = null;
      await tester.tap(find.text(strings.retry));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sale-plan')), findsOneWidget);
    });
  });

  test('every failure has an Arabic message', () {
    for (final reason in MembershipSaleFailure.values) {
      expect(strings.failure(reason), isNotEmpty);
      expect(strings.plansFailure(reason), isNotEmpty);
    }
  });
}
