import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/features/members/member_directory_providers.dart';
import 'package:jovx_admin_flutter/features/members/members_screen.dart';
import 'support/fake_member_directory.dart';

/// The Members tab: the list and nothing above its search row. Selling is on
/// «+» and the renewal requests are reached from Home.
Future<FakeMemberDirectory> show(
  WidgetTester tester, {
  required bool canWrite,
}) async {
  final members = FakeMemberDirectory();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        memberDirectoryRepositoryProvider.overrideWithValue(members),
      ],
      child: MaterialApp(
        theme: buildAdminTheme(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: MembersScreen(canWrite: canWrite, canReview: canWrite),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return members;
}

void main() {
  testWidgets('the tab opens on the search row and the members', (tester) async {
    final members = await show(tester, canWrite: true);

    expect(find.text('أحمد محمد'), findsOneWidget);
    expect(members.searches, hasLength(1));
    expect(find.byKey(const Key('search-filter')), findsOneWidget);
    expect(find.text('إدارة العضوية'), findsNothing);
    expect(find.text('طلبات التجديد'), findsNothing);
    expect(find.text('البطاقات'), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('a reader sees the file without the staff tools', (tester) async {
    await show(tester, canWrite: false);

    await tester.tap(find.text('أحمد محمد'));
    await tester.pumpAndSettle();
    expect(find.text('إيقاف بطاقة العضو'), findsNothing);
    expect(find.text('طلبات تجديد هذا العضو'), findsNothing);
    await tester.tap(find.text('العائلة'));
    await tester.pumpAndSettle();
    expect(find.text('محمد أحمد'), findsOneWidget);
  });
}
