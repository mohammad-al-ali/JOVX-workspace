import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_employees_strings.dart';
import 'package:jovx_flutter_clean/core/localization/jovx_partner_home_strings.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/widgets/jovx_error_state.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_employees_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/domain/partner_store_repository.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_employees_controller.dart';
import 'package:jovx_flutter_clean/features/partner_mode/presentation/partner_employees_screen.dart';

PartnerStore _store(String id, {String status = 'ACTIVE'}) => PartnerStore(
  id: id,
  name: 'متجر $id',
  categoryId: '',
  categoryName: '',
  cityId: '',
  cityName: '',
  addressId: '',
  addressName: '',
  addressDetails: '',
  contactPhone: '',
  description: '',
  status: status,
  hours: const [],
);

class _Stores implements PartnerStoreRepository {
  _Stores(this.list);
  final List<PartnerStore> list;

  @override
  Future<List<PartnerStore>> stores() async => list;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Employees implements PartnerEmployeesRepository {
  _Employees([List<PartnerEmployee> start = const []]) : list = [...start];

  final List<PartnerEmployee> list;
  final created = <NewPartnerEmployee>[];
  final pins = <(String, String)>[];
  Object? failList;
  Object? failChange;

  void _check() {
    if (failChange case final Object error) throw error;
  }

  void _replace(String id, {bool? active, Set<String>? permissions}) {
    final i = list.indexWhere((e) => e.id == id);
    final old = list[i];
    list[i] = PartnerEmployee(
      id: id,
      name: old.name,
      phone: old.phone,
      active: active ?? old.active,
      permissions: permissions ?? old.permissions,
    );
  }

  @override
  Future<List<PartnerEmployee>> employees() async {
    if (failList case final Object error) throw error;
    return [...list];
  }

  @override
  Future<List<PartnerEmployeePermission>> permissions() async => const [
    PartnerEmployeePermission(key: 'sale.confirm', name: 'تأكيد البيع', description: 'تأكيد عملية البيع'),
    PartnerEmployeePermission(key: 'wallet.read', name: 'عرض المحفظة'),
  ];

  @override
  Future<void> create(NewPartnerEmployee e) async {
    _check();
    created.add(e);
    list.add(PartnerEmployee(id: 'new', name: e.name, phone: e.phone, active: true, permissions: {...e.permissions}));
  }

  @override
  Future<void> setPermissions(String id, Set<String> permissions) async {
    _check();
    _replace(id, permissions: {...permissions});
  }

  @override
  Future<void> setActive(String id, {required bool active}) async {
    _check();
    _replace(id, active: active);
  }

  @override
  Future<void> changePin(String id, String pin) async {
    _check();
    pins.add((id, pin));
  }
}

const _sami = PartnerEmployee(id: 'e1', name: 'سامي', phone: '+963944000001', active: true, permissions: {'sale.confirm'});

void main() {
  Future<void> open(WidgetTester tester, _Employees repo, {List<PartnerStore>? stores}) async {
    await tester.binding.setSurfaceSize(const Size(390, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = PartnerEmployeesController(repository: repo, stores: _Stores(stores ?? [_store('s1')]))..load();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(home: PartnerEmployeesScreen(controller: controller)));
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 7)); // lets the message at the top leave
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, {String pin = '٢٧٤٩٥١', String confirm = '274951'}) async {
    await tester.tap(find.byKey(const Key('employee-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('employee-name')), 'ليلى');
    await tester.enterText(find.byKey(const Key('employee-phone')), '0944000002');
    await tester.enterText(find.byKey(const Key('employee-pin')), pin);
    await tester.enterText(find.byKey(const Key('employee-pin-confirm')), confirm);
  }

  testWidgets('an employee is added with the one store and only the permissions switched on', (tester) async {
    final repo = _Employees();
    await open(tester, repo);
    expect(find.text(JovxPartnerEmployeesStrings.empty), findsOneWidget);
    await fill(tester);
    await tester.tap(find.byKey(const ValueKey('permission-wallet.read')));
    await tester.tap(find.byKey(const Key('employee-save')));
    await settle(tester);

    final sent = repo.created.single;
    expect((sent.name, sent.phone, sent.pin), ('ليلى', '0944000002', '274951'), reason: 'Arabic PIN digits are sent as Latin');
    expect(sent.storeIds, {'s1'});
    expect(sent.permissions, {'wallet.read'});
    expect(find.byKey(const ValueKey('employee-new')), findsOneWidget);
  });

  testWidgets('two different PINs are not sent', (tester) async {
    final repo = _Employees();
    await open(tester, repo);
    await fill(tester, confirm: '274952');
    await tester.tap(find.byKey(const Key('employee-save')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerEmployeesStrings.pinMismatch), findsOneWidget);
    expect(repo.created, isEmpty);
  });

  testWidgets('the server\'s refusal stays on the form', (tester) async {
    final repo = _Employees()..failChange = JovxApiException('PHONE_ALREADY_REGISTERED', status: 409);
    await open(tester, repo);
    await fill(tester);
    await tester.tap(find.byKey(const Key('employee-save')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerEmployeesStrings.errors['PHONE_ALREADY_REGISTERED']!), findsOneWidget);

    repo.failChange = JovxApiException('NETWORK_ERROR');
    await tester.tap(find.byKey(const Key('employee-save')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerEmployeesStrings.createUnknown), findsOneWidget, reason: 'the account may exist already');
  });

  testWidgets('with several active stores the partner chooses; a store that is not active is not offered', (tester) async {
    final repo = _Employees();
    await open(tester, repo, stores: [_store('s1'), _store('s2'), _store('s3', status: 'SUSPENDED')]);
    await fill(tester);
    expect(find.byKey(const ValueKey('employee-store-s3')), findsNothing);
    await tester.tap(find.byKey(const Key('employee-save')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerEmployeesStrings.storeRequired), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('employee-store-s2')));
    await tester.tap(find.byKey(const Key('employee-save')));
    await settle(tester);
    expect(repo.created.single.storeIds, {'s2'});
  });

  testWidgets('without an active store nobody can be added', (tester) async {
    await open(tester, _Employees(), stores: [_store('s1', status: 'PENDING')]);
    expect(find.byKey(const Key('employees-no-store')), findsOneWidget);
    expect(tester.widget<ButtonStyleButton>(find.byKey(const Key('employee-add'))).onPressed, isNull);
  });

  testWidgets('permissions are changed, then the save button leaves', (tester) async {
    final repo = _Employees([_sami]);
    await open(tester, repo);
    await tester.tap(find.byKey(const ValueKey('employee-e1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('employee-save-permissions')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('permission-sale.confirm')));
    await tester.tap(find.byKey(const ValueKey('permission-wallet.read')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('employee-save-permissions')));
    await settle(tester);
    expect(repo.list.single.permissions, {'wallet.read'});
    expect(find.byKey(const Key('employee-save-permissions')), findsNothing);
  });

  testWidgets('stopping asks first; then the employee can be reactivated', (tester) async {
    final repo = _Employees([_sami]);
    await open(tester, repo);
    await tester.tap(find.byKey(const ValueKey('employee-e1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('employee-toggle-active')));
    await tester.pumpAndSettle();
    expect(repo.list.single.active, isTrue);
    await tester.tap(find.text(JovxPartnerEmployeesStrings.stopConfirm));
    await settle(tester);
    expect(repo.list.single.active, isFalse);
    expect(find.text(JovxPartnerEmployeesStrings.reactivate), findsOneWidget);
  });

  testWidgets('a stop by the administration shows its reason and offers no way around it', (tester) async {
    await open(
      tester,
      _Employees([
        const PartnerEmployee(
          id: 'e1',
          name: 'سامي',
          phone: '1',
          active: false,
          permissions: {},
          stoppedByAdministration: true,
          administrationReason: 'مخالفة',
        ),
      ]),
    );
    expect(find.text(JovxPartnerEmployeesStrings.stoppedByAdministration), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('employee-e1')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerEmployeesStrings.administrationNote('مخالفة')), findsOneWidget);
    expect(find.byKey(const Key('employee-toggle-active')), findsNothing);
  });

  testWidgets('a new PIN: the refusal shows in the sheet, a good one is sent', (tester) async {
    final repo = _Employees([_sami])..failChange = JovxApiException('PIN_TOO_WEAK', status: 400);
    await open(tester, repo);
    await tester.tap(find.byKey(const ValueKey('employee-e1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('employee-change-pin')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('employee-pin')), '111111');
    await tester.enterText(find.byKey(const Key('employee-pin-confirm')), '111111');
    await tester.tap(find.byKey(const Key('employee-pin-save')));
    await tester.pumpAndSettle();
    expect(find.text(JovxPartnerEmployeesStrings.errors['PIN_TOO_WEAK']!), findsOneWidget);

    repo.failChange = null;
    await tester.enterText(find.byKey(const Key('employee-pin')), '274951');
    await tester.enterText(find.byKey(const Key('employee-pin-confirm')), '274951');
    await tester.tap(find.byKey(const Key('employee-pin-save')));
    await settle(tester);
    expect(repo.pins, [('e1', '274951')]);
  });

  testWidgets('a failed load says why and can be retried', (tester) async {
    final repo = _Employees([_sami])..failList = JovxApiException('NETWORK_ERROR');
    await open(tester, repo);
    expect(find.text(JovxPartnerHomeStrings.network), findsOneWidget);
    repo.failList = null;
    await tester.tap(find.byKey(JovxErrorState.retryKey));
    await tester.pumpAndSettle();
    expect(find.text('سامي'), findsOneWidget);
  });
}
