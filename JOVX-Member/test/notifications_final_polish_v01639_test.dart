import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notifications screen uses the premium summary and category filters', () {
    final source = File(
      'lib/features/notifications/presentation/notifications_screen.dart',
    ).readAsStringSync();

    expect(source, contains("'أنت مطّلع على كل جديد'"));
    expect(source, contains("'قراءة كل الأسابيع'"));
    expect(source, contains("_filterPill('all', 'الكل'"));
    expect(source, contains("_filterPill('offers', 'العروض'"));
    expect(source, contains("_filterPill('prizes', 'الجوائز'"));
    expect(source, contains("_filterPill('account', 'حسابي'"));
  });

  test('notification cards preserve unread, priority and destination behavior', () {
    final source = File(
      'lib/features/notifications/presentation/notifications_screen.dart',
    ).readAsStringSync();

    expect(source, contains('if (item.unread)'));
    expect(source, contains("item.priority == 'high'"));
    expect(source, contains("item.priority == 'critical'"));
    expect(source, contains('await openNotificationPayload('));
    expect(source, contains("eventType: 'destination_opened'"));
  });

  test('notification preferences keep every existing member preference', () {
    final source = File(
      'lib/features/notifications/presentation/notifications_screen.dart',
    ).readAsStringSync();

    expect(source, contains("title: 'العروض والخصومات'"));
    expect(source, contains("title: 'الشركاء الجدد'"));
    expect(source, contains("title: 'الجوائز والسحوبات'"));
    expect(source, contains("title: 'المتجر'"));
    expect(source, contains("title: 'التوفير'"));
    expect(source, contains("title: 'الطلبات'"));
    expect(source, contains("title: 'الدعم'"));
    expect(source, contains("title: 'ساعات الهدوء'"));
    expect(source, contains('repository.savePreferences(saved)'));
  });
}

