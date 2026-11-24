import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reward cards stay compact and hide QR until requested', () {
    final source = File(
      'lib/features/rewards/presentation/my_rewards_screen.dart',
    ).readAsStringSync();

    expect(source, contains("'عرض رمز الاستلام'"));
    expect(source, contains('showModalBottomSheet<void>'));
    expect(source, contains("'رمز الاستلام الآمن'"));
    expect(source, contains('QrImageView(data: token, size: 220)'));
    expect(source, isNot(contains('QrImageView(data: token, size: 180)')));
  });

  test('reward cards expose member-facing statuses', () {
    final source = File(
      'lib/features/rewards/presentation/my_rewards_screen.dart',
    ).readAsStringSync();

    expect(source, contains("('فائز'"));
    expect(source, contains("('جاهزة للاستلام'"));
    expect(source, contains("('تم الاستلام'"));
    expect(source, contains("('انتهت المهلة'"));
    expect(source, contains("'تم استلام هذه الجائزة'"));
  });

  test('claimed rewards never expose claim QR action', () {
    final source = File(
      'lib/features/rewards/presentation/my_rewards_screen.dart',
    ).readAsStringSync();

    expect(source, contains("final isClaimed = status == 'claimed';"));
    expect(source, contains("status == 'expired'"));
    expect(source, contains("status == 'forfeited'"));
    expect(source, contains('if (!isClosed && token.isNotEmpty)'));
  });
}
