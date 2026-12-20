import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_admin_flutter/main.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/storage/admin_session_store.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/auth/admin_auth_providers.dart';
import 'package:jovx_admin_flutter/features/auth/admin_login_screen.dart';
import 'package:jovx_admin_flutter/features/auth/data/admin_auth_repository.dart';
import 'package:jovx_admin_flutter/features/device_unlock/domain/device_unlock.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';

class _Auth implements AdminAuthRepository {
  @override
  Future<Set<String>> authorities() async => const {};
  bool signedIn = true;
  @override
  Future<AdminIdentity?> restore() async => signedIn
      ? const AdminIdentity(role: 'admin', userId: 'u')
      : null;
  @override
  Future<AdminIdentity> signIn({required String username, required String pin}) =>
      throw UnimplementedError();
  @override
  Future<void> signOut() async => signedIn = false;
}

/// The phone's own security, passing at once: the restored session opens.
class _PassingDevice implements DeviceUnlock {
  @override
  Future<DeviceUnlockResult> unlock(String reason) async => DeviceUnlockResult.passed;
}

void main() {
  testWidgets('admin back keeps session; explicit logout confirms and clears session', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final sessions = AdminSessionStore();
    await sessions.clear();
    final repo = AdminRepository(
      sessions: sessions,
      api: AdminApi(
        sessions: sessions,
        client: MockClient((_) async => http.Response(jsonEncode({'counts': {}, 'recent_transactions': []}), 200)),
      ),
    );
    final auth = _Auth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [adminAuthRepositoryProvider.overrideWithValue(auth)],
        child: MaterialApp(home: AdminRoot(repository: repo, deviceUnlock: _PassingDevice())),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AdminShell), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('تسجيل الخروج؟'), findsNothing);
    expect(auth.signedIn, isTrue);
    await tester.tap(find.byTooltip('حسابي'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'تسجيل الخروج'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الخروج'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(find.byType(AdminShell), findsNothing);
    expect(auth.signedIn, isFalse);
  });
}
