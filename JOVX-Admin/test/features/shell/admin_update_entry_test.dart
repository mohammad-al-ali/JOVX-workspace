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
import 'package:jovx_admin_flutter/features/app_update/app_update_providers.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_screen.dart';
import 'package:jovx_admin_flutter/features/app_update/presentation/app_update_strings.dart';
import 'package:jovx_admin_flutter/features/shell/admin_account_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../app_update/app_update_fakes.dart';

const _strings = AppUpdateStrings();

void main() {
  testWidgets('the account sheet shows the installed version and leads to the update page', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'JOVX Admin',
      packageName: 'com.jovx.admin',
      version: '0.12.101',
      buildNumber: '222',
      buildSignature: '',
    );
    final sessions = AdminSessionStore();
    final repository = AdminRepository(
      sessions: sessions,
      api: AdminApi(
        sessions: sessions,
        client: MockClient((_) async => http.Response(jsonEncode({'counts': {}, 'recent_transactions': []}), 200)),
      ),
    );
    final updates = FakeUpdateRepository();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        appUpdateRepositoryProvider.overrideWithValue(updates),
        postponedUpdateStoreProvider.overrideWithValue(FakePostponedStore()),
      ],
      child: MaterialApp(
        home: AdminShell(
          repository: repository,
          identity: const AdminIdentity(role: 'admin', userId: 'u'),
          initialOverview: const {},
          onLogout: () {},
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('حسابي'));
    await tester.pumpAndSettle();
    expect(find.text(_strings.updateInstalledVersion('0.12.101+222')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('app-update-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('app-update-row')));
    await tester.pumpAndSettle();

    expect(find.byType(AdminAccountScreen), findsNothing, reason: 'the page is covered');
    expect(find.byType(AppUpdateScreen), findsOneWidget);
    expect(find.text(_strings.updatePageTitle), findsOneWidget);
    expect(find.text(_strings.updateUpToDate), findsOneWidget);
    expect(updates.checks, 1, reason: 'opening the page asks the server');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(AppUpdateScreen), findsNothing);
    expect(find.byType(AdminAccountScreen), findsOneWidget);
  });
}
