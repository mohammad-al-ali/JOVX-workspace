import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_receipt.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_strings.dart';

void main() {
  group('the numbers a purchase notice carries', () {
    test("the buyer's receipt has what was paid, saved and earned", () {
      final receipt = NotificationReceipt.fromData(const {
        'saleId': 's1',
        'paid': '87500',
        'saved': '12500',
        'points': '125',
        'pointsFor': 'SELF',
      })!;

      expect(receipt.paid, 87500);
      expect(receipt.saved, 12500);
      expect(receipt.points, 125);
      expect(receipt.pointsFor, NotificationPointsFor.self);
    });

    test('a family purchase puts the points on the holder', () {
      final receipt = NotificationReceipt.fromData(const {'points': '125', 'pointsFor': 'HOLDER'})!;

      expect(receipt.pointsFor, NotificationPointsFor.holder);
    });

    test("the holder's notice has only the points", () {
      final receipt = NotificationReceipt.fromData(const {'saleId': 's1', 'points': '40', 'pointsFor': 'SELF'})!;

      expect(receipt.paid, isNull);
      expect(receipt.saved, isNull);
      expect(receipt.points, 40);
    });

    test('an older notice has none of the numbers', () {
      expect(NotificationReceipt.fromData(const {}), isNull);
      expect(NotificationReceipt.fromData(const {'saleId': 's1'}), isNull);
    });

    test('a value that is not a whole, non-negative number is left out', () {
      final receipt = NotificationReceipt.fromData(const {'paid': 'abc', 'saved': '-5', 'points': '30'})!;

      expect(receipt.paid, isNull);
      expect(receipt.saved, isNull);
      expect(receipt.points, 30);
      expect(NotificationReceipt.fromData(const {'paid': 'abc', 'saved': '-5'}), isNull);
    });
  });

  group('the chip texts', () {
    test('the amounts have thousands separators and the pound', () {
      expect(JovxNotificationsStrings.paid(87500), 'دفعت 87,500 ل.س');
      expect(JovxNotificationsStrings.saved(12500), 'وفّرت 12,500 ل.س');
      expect(JovxNotificationsStrings.saved(900), 'وفّرت 900 ل.س');
    });

    test('the points are the own balance, or the card holder\'s', () {
      expect(JovxNotificationsStrings.points(125, NotificationPointsFor.self), '+125 نقطة');
      expect(JovxNotificationsStrings.points(125, NotificationPointsFor.holder), '+125 نقطة لصاحب البطاقة');
      expect(JovxNotificationsStrings.points(1250, NotificationPointsFor.self), '+1,250 نقطة');
    });
  });

  group('the time under a notification', () {
    final now = DateTime(2026, 12, 19, 12);

    test('recent ones are counted back from now', () {
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(seconds: 20)), now), 'الآن');
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(minutes: 5)), now), 'منذ 5 د');
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(hours: 3)), now), 'منذ 3 س');
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(days: 2)), now), 'منذ 2 يوم');
    });

    test('an old one shows its date in the phone\'s own time', () {
      final utc = DateTime.utc(2026, 11, 1, 23, 30);
      final local = utc.toLocal();
      String two(int v) => v.toString().padLeft(2, '0');

      expect(JovxNotificationsStrings.relative(utc, now), '${two(local.day)}/${two(local.month)}/${local.year}');
    });
  });
}
