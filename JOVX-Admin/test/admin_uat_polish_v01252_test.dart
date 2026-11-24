import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('v0.12.52 UAT polish source contracts are present', () {
    final review = File(
      'lib/features/members/membership_review_screen.dart',
    ).readAsStringSync();
    final notifications = File(
      'lib/features/notifications/notifications_admin_screen.dart',
    ).readAsStringSync();
    final partners = File(
      'lib/features/partners/partners_screen.dart',
    ).readAsStringSync();
    final cards = File(
      'lib/features/cards/cards_screen.dart',
    ).readAsStringSync();
    final members = File(
      'lib/features/members/members_screen.dart',
    ).readAsStringSync();

    expect(review, contains('AdminFilterStrip('));
    expect(notifications, contains('AdminFilterStrip('));
    expect(partners, contains('PIN مؤقت من 6 أرقام'));
    expect(partners, contains("counterText: ''"));
    expect(cards, contains('class _CardInventoryRef extends StatelessWidget'));
    expect(cards, contains('fit: BoxFit.scaleDown'));
    expect(cards, contains('softWrap: false'));
    expect(cards, contains('textDirection: TextDirection.ltr'));
    expect(members, contains('memberDuplicateCounts(rows)'));
    expect(members, contains('رقم عضوية مكرر؛ يحتاج مراجعة'));
  });

  test('version gates stay synchronized with v0.12.74+195', () {
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('version: 0.12.74+195'),
    );
    expect(
      File('PREINSTALL_GATE_WINDOWS.ps1').readAsStringSync(),
      contains(r'$ExpectedVersion = "0.12.74+195"'),
    );
    expect(
      File('RELEASE_GATE_WINDOWS.ps1').readAsStringSync(),
      contains(r'version:\s*0\.12\.74\+195'),
    );
  });
}
