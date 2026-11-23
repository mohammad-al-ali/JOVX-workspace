import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jovx_admin_flutter/main.dart';
import 'package:jovx_admin_flutter/core/network/admin_api.dart';
import 'package:jovx_admin_flutter/core/storage/admin_session_store.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/auth/admin_login_screen.dart';
import 'package:jovx_admin_flutter/features/shell/admin_shell.dart';
void main(){
 testWidgets('admin back keeps session; explicit logout confirms and clears session',(tester) async {
  FlutterSecureStorage.setMockInitialValues({});final sessions=AdminSessionStore();await sessions.clear();
  await sessions.write(const AdminSession(accessToken:'test',refreshToken:'refresh',expiresAt:4102444800,tokenType:'bearer'));
  final repo=AdminRepository(sessions:sessions,api:AdminApi(sessions:sessions,client:MockClient((_) async=>http.Response(jsonEncode({'admin':{'role':'admin','user_id':'u'},'counts':{},'recent_transactions':[]}),200))));
  await tester.pumpWidget(MaterialApp(home:AdminRoot(repository:repo)));await tester.pumpAndSettle();
  expect(find.byType(AdminShell),findsOneWidget);await tester.binding.handlePopRoute();await tester.pumpAndSettle();
  expect(find.text('تسجيل الخروج؟'),findsNothing);expect(await sessions.read(),isNotNull);
  await tester.tap(find.byTooltip('حسابي'));await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(OutlinedButton,'تسجيل الخروج'));await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton,'تسجيل الخروج'));await tester.pumpAndSettle();
  expect(find.byType(AdminLoginScreen),findsOneWidget);expect(find.byType(AdminShell),findsNothing);expect(await sessions.read(),isNull);
 });
}
