import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:jovx_flutter_clean/features/member/data/member_repository.dart';

void main() {
  test('membership days are derived from expires_at when available', () {
    final member = MemberSnapshot(
      name: 'Test Member',
      phone: '',
      memberNumber: 'JVX-TEST',
      status: 'active',
      planNameAr: 'بلاتينية',
      expiresAt: DateTime.now().add(const Duration(days: 2, hours: 1)),
      familySlots: 5,
      daysRemaining: 365,
      savings: 0,
      points: 0,
      avatarUrl: '',
      membershipKind: 'primary',
      primaryMembershipId: '',
      recentTransactions: const [],
    );

    expect(member.daysRemaining, 3);
    expect(member.familySlots, 5);
  });

  test('card final polish uses Arabic status and membership metadata', () {
    final card = File(
      'lib/features/card/presentation/card_screen.dart',
    ).readAsStringSync();
    final member = File(
      'lib/features/member/data/member_repository.dart',
    ).readAsStringSync();
    final cache = File(
      'lib/core/storage/app_cache.dart',
    ).readAsStringSync();

    expect(card, contains('JovxMemberPresentation.stateLabel(membershipState)'));
    expect(card, contains("label: 'الأيام المتبقية'"));
    expect(card, contains('JovxFamilyStrings.membersTitle'));
    expect(card, contains('expiresAt: member.expiresAt'));
    expect(card, contains('widget.controller.refreshMember()'));
    expect(card, contains('RefreshIndicator('));
    expect(card, contains(r'آمن • $qrRemainingSeconds ث'));

    expect(member, contains('final DateTime? expiresAt;'));
    expect(member, contains('final int familySlots;'));
    expect(member, contains("(m['expires_at'] ?? '').toString()"));
    expect(cache, contains("'expires_at': member.expiresAt?.toIso8601String()"));
    expect(cache, contains("'family_slots': member.familySlots"));
  });
}

