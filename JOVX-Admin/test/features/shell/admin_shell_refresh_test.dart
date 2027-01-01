import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/storage/admin_session_store.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/notifications/admin_push_service.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_providers.dart';
import 'package:jovx_admin_flutter/features/points_store/presentation/points_store_strings.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';

import '../points_store/points_store_fakes.dart';

void main() {
  testWidgets('the open tab is read again when an alert arrives and when the app is back', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final sessions = AdminSessionStore();
    final store = FakePointsStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [pointsStoreRepositoryProvider.overrideWithValue(store)],
        child: MaterialApp(
          home: AdminShell(
            repository: AdminRepository(
              sessions: sessions,
              api: AdminApi(
                sessions: sessions,
                client: MockClient((_) async => http.Response(jsonEncode({'counts': {}, 'recent_transactions': []}), 200)),
              ),
            ),
            identity: const AdminIdentity(role: 'admin', userId: 'u', authorities: {'rewards.manage'}),
            initialOverview: const {},
            onLogout: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(PointsStoreStrings.tab));
    await tester.pumpAndSettle();
    await tester.tap(find.text(PointsStoreStrings.sectionReservations));
    await tester.pumpAndSettle();
    int reads() => store.calls.where((call) => call.startsWith('reservations')).length;
    final before = reads();

    AdminPushService.instance.incomingRevision.value++;
    await tester.pumpAndSettle();
    expect(reads(), before + 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(reads(), before + 2);
  });
}
