import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/core/theme/admin_theme.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/members/domain/member_directory.dart';
import 'package:jovx_admin_flutter/features/members/member_directory_providers.dart';
import 'package:jovx_admin_flutter/features/members/members_screen.dart';
import 'package:jovx_admin_flutter/features/members/presentation/member_file_screen.dart';
import 'package:jovx_admin_flutter/features/members/presentation/member_strings.dart';
import 'package:jovx_admin_flutter/features/members/renewal_review_screen.dart';
import 'package:jovx_admin_flutter/features/records/source_records_screen.dart';
import 'package:jovx_admin_flutter/features/renewal_requests/presentation/renewal_request_providers.dart';

import '../../support/fake_member_directory.dart';
import '../../support/fake_renewal_requests.dart';

class _LegacyRecords extends Fake implements AdminRepository {
  final asked = <String>[];
  @override
  Future<Map<String, dynamic>> memberDetails(String membershipId) async {
    asked.add(membershipId);
    return {'transactions': []};
  }
}

/// Picks a filter from the sheet behind the button beside the search box.
Future<void> filterBy(WidgetTester tester, MemberFilter filter) async {
  await tester.tap(find.byKey(const Key('search-filter')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('member-filter-${filter.name}')));
  await tester.pumpAndSettle();
}

void main() {
  late FakeMemberDirectory members;
  late FakeRenewalRequests renewals;

  setUp(() {
    members = FakeMemberDirectory();
    renewals = FakeRenewalRequests();
  });

  Future<void> show(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          memberDirectoryRepositoryProvider.overrideWithValue(members),
          renewalRequestRepositoryProvider.overrideWithValue(renewals),
        ],
        child: MaterialApp(
          theme: buildAdminTheme(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('members list', () {
    testWidgets('reads the Spring repository of the scope and shows the rows', (
      tester,
    ) async {
      members.rows = [
        memberRow(),
        memberRow(
          id: 'member-2',
          name: 'سارة علي',
          state: MembershipState.expired,
          claimed: false,
        ),
        memberRow(
          id: 'member-3',
          name: 'ليلى حسن',
          cardStatus: MemberCardStatus.suspended,
        ),
      ];
      await show(tester, const MembersScreen());
      expect(members.searches, ['']);
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(find.text('JVX-000123'), findsNWidgets(3));
      expect(find.text('الانتهاء: 05/01/2027'), findsNWidgets(3));
      expect(find.text('لم يفعّل العضو حسابه بعد'), findsOneWidget);
      // A blank search is the newest members only, and the list says so.
      expect(find.textContaining('تُعرض أحدث العضويات فقط'), findsOneWidget);

      // Each filter is applied by the server.
      await filterBy(tester, MemberFilter.expired);
      await tester.pumpAndSettle();
      expect(find.text('سارة علي'), findsOneWidget);
      expect(find.text('أحمد محمد'), findsNothing);
      await filterBy(tester, MemberFilter.cardSuspended);
      await tester.pumpAndSettle();
      expect(find.text('ليلى حسن'), findsOneWidget);
      expect(find.text('سارة علي'), findsNothing);
      await filterBy(tester, MemberFilter.active);
      await tester.pumpAndSettle();
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(find.text('ليلى حسن'), findsOneWidget);
      expect(find.text('سارة علي'), findsNothing);
      expect(members.searches, hasLength(4));
      expect(members.filters, [
        MemberFilter.all,
        MemberFilter.expired,
        MemberFilter.cardSuspended,
        MemberFilter.active,
      ]);
      // What the server does not offer is not offered.
      expect(find.text('أخرى'), findsNothing);
      expect(find.text('تحميل المزيد'), findsNothing);
    });

    testWidgets('an older search answer cannot replace a newer search', (
      tester,
    ) async {
      members
        ..delayedQuery = 'old'
        ..delayed = Completer<List<MemberRow>>();
      await show(tester, MembersScreen(members: members));
      await tester.enterText(find.byType(TextField), 'old');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.enterText(find.byType(TextField), 'أحمد');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('أحمد محمد'), findsOneWidget);
      members.delayed!.complete(const []);
      await tester.pumpAndSettle();
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(members.searches.last, 'أحمد');
    });

    testWidgets('a failed first load is not an empty list; retry restores it', (
      tester,
    ) async {
      members.failWith = MemberDirectoryFailure.network;
      await show(tester, MembersScreen(members: members));
      expect(find.text('لا توجد عضويات مطابقة للبحث والتصفية'), findsNothing);
      expect(find.textContaining('تعذر الاتصال بالخادم'), findsOneWidget);
      expect(find.text('هذا القسم قيد التجهيز'), findsNothing);
      members.failWith = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('أحمد محمد'), findsOneWidget);
    });

    testWidgets('a refused account is told so, and no match is an empty list', (
      tester,
    ) async {
      members.failWith = MemberDirectoryFailure.forbidden;
      await show(tester, MembersScreen(members: members));
      expect(find.text('ليست لديك صلاحية إدارة الأعضاء.'), findsOneWidget);
      members.failWith = null;
      await tester.enterText(find.byType(TextField), 'لا أحد');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد عضويات مطابقة للبحث والتصفية'), findsOneWidget);
    });

    testWidgets('a failed refresh keeps the rows and says they are stale', (
      tester,
    ) async {
      final key = GlobalKey<MembersScreenState>();
      await show(tester, MembersScreen(key: key, members: members));
      members.failWith = MemberDirectoryFailure.network;
      await key.currentState!.load();
      await tester.pumpAndSettle();
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(find.textContaining('المعروض آخر بيانات محمّلة'), findsOneWidget);
    });

    testWidgets('records mode opens the member records, not the file', (
      tester,
    ) async {
      final legacy = _LegacyRecords();
      await show(
        tester,
        MembersScreen(members: members, repository: legacy, recordsOnly: true),
      );
      await tester.tap(find.text('أحمد محمد'));
      await tester.pumpAndSettle();
      expect(find.byType(SourceRecordsScreen), findsOneWidget);
      expect(find.byType(MemberDetailsScreen), findsNothing);
      expect(legacy.asked, ['member-1']);
    });
  });

  group('member file', () {
    testWidgets('opens from the list with the term and the account state', (
      tester,
    ) async {
      members.rows = [memberRow(claimed: false)];
      await show(tester, MembersScreen(members: members, canWrite: true));
      await tester.tap(find.text('أحمد محمد'));
      await tester.pumpAndSettle();
      expect(find.byType(MemberDetailsScreen), findsOneWidget);
      expect(members.files, ['member-1']);
      expect(find.text('الخطة: بلاتينية'), findsOneWidget);
      expect(find.text('البداية: 05/01/2026'), findsOneWidget);
      expect(find.text('الانتهاء: 05/01/2027'), findsOneWidget);
      expect(find.text('الحساب: بانتظار تفعيل العضو'), findsOneWidget);
      // Balances are not part of the Spring member file.
      expect(find.textContaining('التوفير'), findsNothing);
      expect(find.textContaining('النقاط'), findsNothing);
    });

    testWidgets('shows the printed card and scopes the renewal requests', (
      tester,
    ) async {
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
          canReview: true,
        ),
      );
      await tester.tap(find.text('البطاقة'));
      await tester.pumpAndSettle();
      expect(find.text('JOVX-CARD-0001'), findsOneWidget);
      expect(find.text('الدفعة: دفعة 1'), findsOneWidget);
      expect(find.text('مرتبطة'), findsOneWidget);
      await tester.tap(find.text('البيانات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('طلبات تجديد هذا العضو'));
      await tester.pumpAndSettle();
      expect(find.byType(RenewalReviewScreen), findsOneWidget);
      expect(renewals.lastMemberNumber, 'JVX-000123');
    });

    testWidgets('suspends the card after a confirmation and brings it back', (
      tester,
    ) async {
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
        ),
      );
      expect(find.text('فك إيقاف العضوية'), findsNothing);
      await tester.tap(find.text('إيقاف بطاقة العضو'));
      await tester.pumpAndSettle();
      expect(find.textContaining('يمكنك إعادة تفعيلها'), findsOneWidget);
      await tester.tap(find.text('رجوع'));
      await tester.pumpAndSettle();
      expect(members.suspensions, isEmpty);

      await tester.tap(find.text('إيقاف بطاقة العضو'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'إيقاف البطاقة'));
      await tester.pumpAndSettle();
      expect(members.suspensions, ['member-1']);
      expect(find.text('تم إيقاف البطاقة.'), findsOneWidget);
      expect(find.text('البطاقة موقوفة'), findsOneWidget);
      expect(find.text('إيقاف بطاقة العضو'), findsNothing);

      await tester.tap(find.byKey(const Key('member-card-reactivate')));
      await tester.pumpAndSettle();
      expect(members.reactivations, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, MemberStrings.reactivateCard));
      await tester.pumpAndSettle();
      expect(members.reactivations, ['member-1']);
      expect(find.text(MemberStrings.reactivated), findsOneWidget);
      expect(find.byKey(const Key('member-card-reactivate')), findsNothing);
      expect(find.text('إيقاف بطاقة العضو'), findsOneWidget);
    });

    testWidgets('edits the name and phone; a taken phone keeps what was typed', (
      tester,
    ) async {
      members.changeFailsWith = MemberDirectoryFailure.phoneTaken;
      await show(
        tester,
        MemberDetailsScreen(members: members, memberId: 'member-1', canWrite: true),
      );
      await tester.tap(find.byKey(const Key('member-edit')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('member-edit-name')), ' ');
      await tester.tap(find.byKey(const Key('member-edit-save')));
      await tester.pumpAndSettle();
      expect(find.text(MemberStrings.required), findsOneWidget);

      await tester.enterText(find.byKey(const Key('member-edit-name')), 'أحمد علي');
      await tester.enterText(find.byKey(const Key('member-edit-phone')), '0939000009');
      await tester.tap(find.byKey(const Key('member-edit-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('member-edit-error')), findsOneWidget);
      expect(find.text('أحمد علي'), findsOneWidget);

      members.changeFailsWith = null;
      await tester.tap(find.byKey(const Key('member-edit-save')));
      await tester.pumpAndSettle();
      expect(members.edits.single, (name: 'أحمد علي', phone: '0939000009'));
      expect(find.byKey(const Key('member-edit-save')), findsNothing);
      expect(find.text('أحمد علي'), findsOneWidget);
      expect(find.text('0939000009'), findsOneWidget);
    });

    testWidgets('replaces the card with a scanned one; a used card is refused', (
      tester,
    ) async {
      String? scanned;
      members.changeFailsWith = MemberDirectoryFailure.cardNotAvailable;
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
          scanCard: (_) async => scanned,
        ),
      );
      Future<void> scan() async {
        await tester.scrollUntilVisible(
        find.byKey(const Key('member-card-replace')),
        100,
        scrollable: find.descendant(of: find.byType(MemberDetailsScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('member-card-replace')));
        await tester.pumpAndSettle();
      }

      await scan();
      expect(find.text(MemberStrings.replaceNote), findsNothing, reason: 'nothing was scanned');
      scanned = 'JOVX-CARD-0002';
      await scan();
      expect(find.text('JOVX-CARD-0002'), findsOneWidget);
      await tester.tap(find.byKey(const Key('member-replace-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('member-replace-error')), findsOneWidget);

      members.changeFailsWith = null;
      await tester.enterText(find.byKey(const Key('member-replace-recovery')), 'RC-AAAA-BBBB-CCCC');
      await tester.tap(find.byKey(const Key('member-replace-confirm')));
      await tester.pumpAndSettle();
      expect(members.replacements.single, (cardCode: 'JOVX-CARD-0002', recoveryCode: 'RC-AAAA-BBBB-CCCC'));
      expect(find.text(MemberStrings.replaced), findsOneWidget);
    });

    testWidgets('deletes the member after a confirmation and returns to the list', (
      tester,
    ) async {
      await show(
        tester,
        MembersScreen(members: members, canWrite: true, canDelete: true),
      );
      await tester.tap(find.text('أحمد محمد'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('member-delete')),
        100,
        scrollable: find.descendant(of: find.byType(MemberDetailsScreen), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('member-delete')));
      await tester.pumpAndSettle();
      expect(find.text(MemberStrings.deleteBody), findsOneWidget);
      expect(members.deletions, isEmpty);
      await tester.tap(find.widgetWithText(FilledButton, MemberStrings.deleteConfirm));
      await tester.pumpAndSettle();
      expect(members.deletions, ['member-1']);
      expect(find.byType(MemberDetailsScreen), findsNothing);
      expect(find.text('أحمد محمد'), findsNothing);
    });

    testWidgets('gives a new PIN after a confirmation and shows it once', (
      tester,
    ) async {
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
        ),
      );
      await tester.tap(find.byKey(const Key('member-reset-pin')));
      await tester.pumpAndSettle();
      expect(find.textContaining('رمز الاسترداد'), findsOneWidget);
      expect(members.pins, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, MemberStrings.resetPinConfirm));
      await tester.pumpAndSettle();
      final given = members.pins.single;
      expect(given.memberId, 'member-1');
      expect(given.pin, matches(RegExp(r'^\d{6}$')));
      expect(find.text(given.pin), findsOneWidget);
      await tester.tap(find.text(MemberStrings.done));
      await tester.pumpAndSettle();
      expect(find.text(given.pin), findsNothing);
    });

    testWidgets('offers no new PIN to a reader or for an account not activated', (
      tester,
    ) async {
      await show(
        tester,
        MemberDetailsScreen(members: members, memberId: 'member-1'),
      );
      expect(find.byKey(const Key('member-reset-pin')), findsNothing);

      members.rows = [memberRow(claimed: false)];
      await show(
        tester,
        MemberDetailsScreen(
          key: UniqueKey(),
          members: members,
          memberId: 'member-1',
          canWrite: true,
        ),
      );
      expect(find.byKey(const Key('member-reset-pin')), findsNothing);
    });

    testWidgets('a refused PIN shows why, and no PIN', (tester) async {
      members.pinFailsWith = MemberDirectoryFailure.forbidden;
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
        ),
      );
      await tester.tap(find.byKey(const Key('member-reset-pin')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, MemberStrings.resetPinConfirm));
      await tester.pumpAndSettle();
      expect(
        find.text(MemberStrings.pinFailure(MemberDirectoryFailure.forbidden)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('member-new-pin')), findsNothing);
    });

    testWidgets('a refused suspension shows the server reason', (tester) async {
      members.suspensionFailsWith = MemberDirectoryFailure.cardNotActive;
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
        ),
      );
      await tester.tap(find.text('إيقاف بطاقة العضو'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'إيقاف البطاقة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('لا توجد بطاقة فعالة لهذا العضو'), findsOneWidget);
    });

    testWidgets('read-only staff see no action', (tester) async {
      await show(
        tester,
        MemberDetailsScreen(members: members, memberId: 'member-1'),
      );
      expect(find.text('أحمد محمد'), findsOneWidget);
      expect(find.text('إيقاف بطاقة العضو'), findsNothing);
      expect(find.byKey(const Key('member-edit')), findsNothing);
      expect(find.byKey(const Key('member-delete')), findsNothing);
      expect(find.byKey(const Key('member-card-replace')), findsNothing);
      expect(find.text('طلبات تجديد هذا العضو'), findsNothing);
    });

    testWidgets('the family section reads the family and offers no invitation', (
      tester,
    ) async {
      await show(
        tester,
        MemberDetailsScreen(
          members: members,
          memberId: 'member-1',
          canWrite: true,
        ),
      );
      expect(members.familyReads, 0);
      await tester.tap(find.text('العائلة'));
      await tester.pumpAndSettle();
      expect(members.familyReads, 1);
      expect(find.text('محمد أحمد'), findsOneWidget);
      expect(find.text('0939000003'), findsOneWidget);
      expect(find.text('المقاعد المستخدمة: 1 من 2'), findsOneWidget);
      expect(find.text('إضافة فرد للعائلة'), findsNothing);
    });

    testWidgets('a family that cannot be read offers a retry', (tester) async {
      await show(
        tester,
        MemberDetailsScreen(members: members, memberId: 'member-1'),
      );
      members.failWith = MemberDirectoryFailure.network;
      await tester.tap(find.text('العائلة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('تعذر الاتصال بالخادم'), findsOneWidget);
      members.failWith = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('محمد أحمد'), findsOneWidget);
    });

    testWidgets('a file that cannot be read says why and retries', (
      tester,
    ) async {
      members.failWith = MemberDirectoryFailure.memberNotFound;
      await show(
        tester,
        MemberDetailsScreen(members: members, memberId: 'member-1'),
      );
      expect(find.text('العضو غير موجود. حدّث قائمة الأعضاء.'), findsOneWidget);
      members.failWith = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('أحمد محمد'), findsOneWidget);
    });
  });
}
