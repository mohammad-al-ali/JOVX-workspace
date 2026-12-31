import 'dart:async';

import 'package:jovx_admin_flutter/features/members/domain/member_directory.dart';

/// In-memory members: the search matches the name, like the server would.
class FakeMemberDirectory implements MemberDirectoryRepository {
  FakeMemberDirectory({List<MemberRow>? rows})
    : rows = rows ?? [memberRow(), memberRow(id: 'member-2', name: 'سارة علي', memberNumber: 'JVX-000124', phone: '0939000002', state: MembershipState.expired)];

  List<MemberRow> rows;
  final searches = <String>[];
  final filters = <MemberFilter>[];
  final files = <String>[];
  final suspensions = <String>[];
  int familyReads = 0;

  /// Thrown by every call while set.
  MemberDirectoryFailure? failWith;

  /// Thrown by the edit, the reactivation and the deletion only.
  MemberDirectoryFailure? changeFailsWith;
  final reactivations = <String>[], deletions = <String>[];
  final edits = <({String name, String phone})>[];

  /// Thrown by [suspendCard] only.
  MemberDirectoryFailure? suspensionFailsWith;

  /// The answer to a search for this text waits for [delayed].
  String? delayedQuery;
  Completer<List<MemberRow>>? delayed;

  MemberCard? card = const MemberCard(code: 'JOVX-CARD-0001', status: MemberCardStatus.assigned, batchLabel: 'دفعة 1');
  MemberFamily familyAnswer = MemberFamily(slots: 2, used: 1, accounts: [
    FamilyAccount(id: 'family-1', name: 'محمد أحمد', phone: '0939000003', createdAt: DateTime.utc(2026, 12, 1)),
  ]);

  static bool _keeps(MemberFilter filter, MemberRow row) => switch (filter) {
    MemberFilter.all => true,
    MemberFilter.active => row.state == MembershipState.active,
    MemberFilter.expired => row.state == MembershipState.expired,
    MemberFilter.cardSuspended => row.cardStatus == MemberCardStatus.suspended,
  };

  void _guard() {
    final reason = failWith;
    if (reason != null) throw MemberDirectoryException(reason);
  }

  @override
  Future<List<MemberRow>> search(
    String query, {
    MemberFilter filter = MemberFilter.all,
  }) async {
    filters.add(filter);
    searches.add(query);
    _guard();
    if (query == delayedQuery && delayed != null) return delayed!.future;
    return [
      for (final row in rows)
        if ((query.isEmpty || row.name.contains(query)) && _keeps(filter, row)) row,
    ];
  }

  @override
  Future<MemberFile> file(String memberId) async {
    files.add(memberId);
    _guard();
    final row = rows.firstWhere((r) => r.id == memberId, orElse: () => throw const MemberDirectoryException(MemberDirectoryFailure.memberNotFound));
    return MemberFile(
      id: row.id,
      memberNumber: row.memberNumber,
      name: row.name,
      phone: row.phone,
      planName: row.planName,
      state: row.state,
      claimed: row.claimed,
      startsAt: DateTime.utc(2026, 1, 5, 12),
      expiresAt: row.expiresAt,
      card: card,
    );
  }

  @override
  Future<MemberFamily> family(String memberId) async {
    familyReads++;
    _guard();
    return familyAnswer;
  }

  /// Members whose PIN was reset, with the PIN given.
  final pins = <({String memberId, String pin})>[];

  /// Thrown by [resetPin] only.
  MemberDirectoryFailure? pinFailsWith;

  @override
  Future<void> resetPin(String memberId, String pin) async {
    _guard();
    final reason = pinFailsWith;
    if (reason != null) throw MemberDirectoryException(reason);
    pins.add((memberId: memberId, pin: pin));
  }

  void _change() {
    _guard();
    final reason = changeFailsWith;
    if (reason != null) throw MemberDirectoryException(reason);
  }

  @override
  Future<void> reactivateCard(String memberId) async {
    _change();
    reactivations.add(memberId);
    final current = card;
    if (current != null) {
      card = MemberCard(code: current.code, status: MemberCardStatus.assigned, batchLabel: current.batchLabel);
    }
  }

  final replacements = <({String cardCode, String recoveryCode})>[];

  @override
  Future<void> replaceCard(String memberId, {required String cardCode, String recoveryCode = ''}) async {
    _change();
    replacements.add((cardCode: cardCode, recoveryCode: recoveryCode));
    card = MemberCard(code: cardCode, status: MemberCardStatus.assigned);
  }

  @override
  Future<void> updateIdentity(String memberId, {required String name, required String phone}) async {
    _change();
    edits.add((name: name, phone: phone));
    rows = [
      for (final row in rows)
        row.id == memberId ? memberRow(id: row.id, name: name, phone: phone, memberNumber: row.memberNumber) : row,
    ];
  }

  @override
  Future<void> delete(String memberId) async {
    _change();
    deletions.add(memberId);
    rows = [for (final row in rows) if (row.id != memberId) row];
  }

  @override
  Future<void> suspendCard(String memberId) async {
    _guard();
    final reason = suspensionFailsWith;
    if (reason != null) throw MemberDirectoryException(reason);
    suspensions.add(memberId);
    final current = card;
    if (current != null) {
      card = MemberCard(code: current.code, status: MemberCardStatus.suspended, batchLabel: current.batchLabel, suspendedAt: DateTime.utc(2026, 12, 25));
    }
  }
}

MemberRow memberRow({
  String id = 'member-1',
  String name = 'أحمد محمد',
  String memberNumber = 'JVX-000123',
  String phone = '0939000001',
  MembershipState state = MembershipState.active,
  bool claimed = true,
  MemberCardStatus? cardStatus = MemberCardStatus.assigned,
}) => MemberRow(
  id: id,
  memberNumber: memberNumber,
  name: name,
  phone: phone,
  planName: 'بلاتينية',
  state: state,
  claimed: claimed,
  expiresAt: DateTime.utc(2027, 1, 5, 12),
  cardStatus: cardStatus,
);
