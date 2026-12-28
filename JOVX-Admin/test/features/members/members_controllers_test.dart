import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/members/domain/member_directory.dart';
import 'package:jovx_admin_flutter/features/members/presentation/member_file_controller.dart';
import 'package:jovx_admin_flutter/features/members/presentation/members_list_controller.dart';

import '../../support/fake_member_directory.dart';

void main() {
  group('MembersListController', () {
    test('loads the rows and asks the server again for a filter', () async {
      final repo = FakeMemberDirectory(
        rows: [
          memberRow(),
          memberRow(id: 'expired', state: MembershipState.expired),
          memberRow(id: 'stopped', cardStatus: MemberCardStatus.suspended),
          memberRow(id: 'no-card', cardStatus: null),
        ],
      );
      final c = MembersListController(repo);
      await c.load('  ');
      expect(repo.searches, ['']);
      expect(c.loading, isFalse);
      expect(c.failure, isNull);
      expect(c.rows, hasLength(4));

      await c.show(MemberFilter.active, query: '');
      expect(c.rows.map((r) => r.id), ['member-1', 'stopped', 'no-card']);
      await c.show(MemberFilter.expired, query: '');
      expect(c.rows.single.id, 'expired');
      await c.show(MemberFilter.cardSuspended, query: ' أحمد ');
      expect(c.rows.single.id, 'stopped');
      // Each filter is its own request, with the text in the box.
      expect(repo.searches, ['', '', '', 'أحمد']);
      expect(repo.filters, MemberFilter.values);
      // The filter in use is not asked for twice.
      await c.show(MemberFilter.cardSuspended, query: 'أحمد');
      expect(repo.searches, hasLength(4));
      c.dispose();
    });

    test('an older answer cannot replace a newer search', () async {
      final repo = FakeMemberDirectory()
        ..delayedQuery = 'old'
        ..delayed = Completer<List<MemberRow>>();
      final c = MembersListController(repo);
      final old = c.load('old');
      await c.load('أحمد');
      expect(c.rows.single.name, 'أحمد محمد');
      repo.delayed!.complete(const []);
      await old;
      expect(c.rows.single.name, 'أحمد محمد');
      expect(c.loading, isFalse);
      c.dispose();
    });

    test('typing drops what is shown and the answer on its way', () async {
      final repo = FakeMemberDirectory()
        ..delayedQuery = ''
        ..delayed = Completer<List<MemberRow>>();
      final c = MembersListController(repo);
      final first = c.load('');
      c.typing();
      expect(c.loading, isTrue);
      expect(c.rows, isEmpty);
      repo.delayed!.complete([memberRow()]);
      await first;
      expect(c.rows, isEmpty);
      expect(c.loading, isTrue);
      c.dispose();
    });

    test('a failed refresh keeps the loaded rows and names the failure', () async {
      final repo = FakeMemberDirectory();
      final c = MembersListController(repo);
      await c.load('');
      repo.failWith = MemberDirectoryFailure.network;
      await c.load('');
      expect(c.failure, MemberDirectoryFailure.network);
      expect(c.rows, hasLength(2));
      // Another search never shows the rows of the previous one.
      await c.load('سارة');
      expect(c.rows, isEmpty);
      expect(c.failure, MemberDirectoryFailure.network);
      repo.failWith = null;
      await c.load('سارة');
      expect(c.failure, isNull);
      expect(c.rows.single.name, 'سارة علي');
      c.dispose();
    });
  });

  group('MemberFileController', () {
    test('loads the file; the family is read once its section opens', () async {
      final repo = FakeMemberDirectory();
      final c = MemberFileController(repo, 'member-1');
      await c.load();
      expect(c.file!.memberNumber, 'JVX-000123');
      expect(c.canSuspendCard, isTrue);
      expect(repo.familyReads, 0);

      await c.openFamily();
      expect(c.family!.accounts.single.name, 'محمد أحمد');
      await c.openFamily();
      expect(repo.familyReads, 1);
      // A refresh of the file refreshes the opened family too.
      await c.load();
      expect(repo.familyReads, 2);
      c.dispose();
    });

    test('a failed load is named and a failed refresh keeps the file', () async {
      final repo = FakeMemberDirectory()
        ..failWith = MemberDirectoryFailure.forbidden;
      final c = MemberFileController(repo, 'member-1');
      await c.load();
      expect(c.file, isNull);
      expect(c.failure, MemberDirectoryFailure.forbidden);
      repo.failWith = null;
      await c.load();
      expect(c.failure, isNull);
      repo.failWith = MemberDirectoryFailure.network;
      await c.load();
      expect(c.file, isNotNull);
      expect(c.failure, MemberDirectoryFailure.network);
      await c.openFamily();
      expect(c.family, isNull);
      expect(c.familyFailure, MemberDirectoryFailure.network);
      c.dispose();
    });

    test('suspending the card reloads the file', () async {
      final repo = FakeMemberDirectory();
      final c = MemberFileController(repo, 'member-1');
      await c.load();
      expect(await c.suspendCard(), isTrue);
      expect(repo.suspensions, ['member-1']);
      expect(repo.files, hasLength(2));
      expect(c.file!.card!.status, MemberCardStatus.suspended);
      // Only an assigned card offers the suspension.
      expect(c.canSuspendCard, isFalse);
      expect(c.busy, isFalse);
      c.dispose();
    });

    test('a refused suspension is named and changes nothing', () async {
      final repo = FakeMemberDirectory()
        ..suspensionFailsWith = MemberDirectoryFailure.cardNotActive;
      final c = MemberFileController(repo, 'member-1');
      await c.load();
      expect(await c.suspendCard(), isFalse);
      expect(c.suspensionFailure, MemberDirectoryFailure.cardNotActive);
      expect(repo.suspensions, isEmpty);
      expect(repo.files, hasLength(1));
      expect(c.file!.card!.status, MemberCardStatus.assigned);
      c.dispose();
    });

    test('a file without a card offers no suspension', () async {
      final repo = FakeMemberDirectory()..card = null;
      final c = MemberFileController(repo, 'member-1');
      await c.load();
      expect(c.canSuspendCard, isFalse);
      c.dispose();
    });
  });
}
