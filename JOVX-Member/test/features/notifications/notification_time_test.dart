import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_strings.dart';

void main() {
  group('the time under a notification', () {
    final now = DateTime(2026, 12, 19, 12);

    test('recent ones are counted back from now', () {
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(seconds: 20)), now), 'الآن');
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(minutes: 5)), now), 'منذ 5 د');
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(hours: 3)), now), 'منذ 3 س');
      expect(JovxNotificationsStrings.relative(now.subtract(const Duration(days: 2)), now), 'منذ يومين');
    });

    test('an old one shows its date in the phone\'s own time', () {
      final utc = DateTime.utc(2026, 11, 1, 23, 30);
      final local = utc.toLocal();
      String two(int v) => v.toString().padLeft(2, '0');

      expect(JovxNotificationsStrings.relative(utc, now), '${two(local.day)}/${two(local.month)}/${local.year}');
    });
  });
}
