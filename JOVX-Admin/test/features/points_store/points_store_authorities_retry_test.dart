import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/access/admin_capabilities.dart';
import 'package:jovx_admin_flutter/core/focus/admin_focus.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/auth/admin_auth_providers.dart';
import 'package:jovx_admin_flutter/features/auth/data/admin_auth_repository.dart';
import 'package:jovx_admin_flutter/features/commerce/commerce_hub_screen.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_providers.dart';

import 'points_store_fakes.dart';

class _NoLegacy implements AdminRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('legacy repository used: ${invocation.memberName}');
}

class _Auth implements AdminAuthRepository {
  int reads = 0;
  Set<String>? answer;
  Completer<void>? hold;

  @override
  Future<Set<String>> authorities() async {
    reads++;
    await hold?.future;
    final value = answer;
    if (value == null) throw StateError('offline');
    return value;
  }

  @override
  Future<AdminIdentity?> restore() async => null;
  @override
  Future<AdminIdentity> signIn({required String username, required String pin}) =>
      throw UnimplementedError();
  @override
  Future<void> signOut() async {}
}

/// Holds the capabilities like the shell does and follows the retry.
Future<void> pumpUnknown(
  WidgetTester tester,
  FakePointsStore store,
  _Auth auth,
) async {
  tester.view.physicalSize = const Size(420, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  var capabilities = AdminCapabilities.forRole('admin');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pointsStoreRepositoryProvider.overrideWithValue(store),
        adminAuthRepositoryProvider.overrideWithValue(auth),
      ],
      child: MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => AdminFocusScope(
                focus: AdminFocus.pointsStore,
                child: CommerceHubScreen(
                  repository: _NoLegacy(),
                  capabilities: capabilities,
                  onOpenDestination: (_) async {},
                  onAuthoritiesRead: (authorities) => setState(
                    () => capabilities = AdminCapabilities.forRole(
                      'admin',
                      authorities: authorities,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('unknown authorities: no section, no request, a retry button', (tester) async {
    final store = FakePointsStore(products: [sampleProduct('a')]);
    await pumpUnknown(tester, store, _Auth());
    expect(find.text('تعذر قراءة صلاحياتك.'), findsOneWidget);
    expect(find.byKey(const Key('points-store-authorities-retry')), findsOneWidget);
    expect(find.byKey(const Key('points-store-section-products')), findsNothing);
    expect(find.byKey(const Key('reward-handover-scan')), findsNothing);
    expect(store.calls, isEmpty);
  });

  for (final (name, granted, sections, absent) in [
    ('manage only', {'rewards.manage'}, ['products', 'reservations', 'log'], ['handover']),
    ('hand-over only', {'rewards.handover'}, <String>[], ['products', 'log']),
    ('both', {'rewards.manage', 'rewards.handover'}, ['products', 'reservations', 'handover', 'log'], <String>[]),
  ]) {
    testWidgets('a successful retry shows the sections of $name', (tester) async {
      final store = FakePointsStore();
      final auth = _Auth()..answer = granted;
      await pumpUnknown(tester, store, auth);
      await tester.tap(find.byKey(const Key('points-store-authorities-retry')));
      await tester.pumpAndSettle();
      expect(auth.reads, 1);
      expect(find.text('تعذر قراءة صلاحياتك.'), findsNothing);
      for (final id in sections) {
        expect(find.byKey(Key('points-store-section-$id')), findsOneWidget);
      }
      for (final id in absent) {
        expect(find.byKey(Key('points-store-section-$id')), findsNothing);
      }
      if (granted.length == 1 && granted.contains('rewards.handover')) {
        expect(find.byKey(const Key('reward-handover-scan')), findsOneWidget);
        expect(store.calls, isEmpty);
      }
    });
  }

  testWidgets('a failed retry keeps the message and the button', (tester) async {
    final auth = _Auth();
    await pumpUnknown(tester, FakePointsStore(), auth);
    await tester.tap(find.byKey(const Key('points-store-authorities-retry')));
    await tester.pumpAndSettle();
    expect(auth.reads, 1);
    expect(find.text('تعذر قراءة صلاحياتك.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('points-store-authorities-retry'))).onPressed,
      isNotNull,
    );
  });

  testWidgets('a double tap sends one request and shows progress', (tester) async {
    final auth = _Auth()
      ..answer = {'rewards.manage'}
      ..hold = Completer<void>();
    await pumpUnknown(tester, FakePointsStore(), auth);
    final retry = find.byKey(const Key('points-store-authorities-retry'));
    await tester.tap(retry);
    await tester.pump();
    expect(tester.widget<FilledButton>(retry).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(retry, warnIfMissed: false);
    await tester.pump();
    auth.hold!.complete();
    await tester.pumpAndSettle();
    expect(auth.reads, 1);
    expect(find.byKey(const Key('points-store-section-products')), findsOneWidget);
  });
}
