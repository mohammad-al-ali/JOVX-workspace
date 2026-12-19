import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _dir = 'lib/features/notifications/presentation';

void main() {
  test('notifications screen is one list: no summary card and no category filters', () {
    final source = File('$_dir/notifications_screen.dart').readAsStringSync();
    final strings = File('$_dir/notifications_strings.dart').readAsStringSync();

    for (final removed in [
      'أنت مطّلع على كل جديد',
      'قراءة كل الأسابيع',
      '_filterPill',
      'ChoiceChip',
      'OrderWeekSelector',
      'آخر الإشعارات',
      'عرض المزيد من هذا الأسبوع',
    ]) {
      expect(source, isNot(contains(removed)), reason: removed);
      expect(strings, isNot(contains(removed)), reason: removed);
    }
    expect(strings, contains("readAll = 'قراءة الكل'"));
    expect(strings, contains("today = 'اليوم'"));
    expect(strings, contains("yesterday = 'أمس'"));
    expect(strings, contains("thisWeek = 'هذا الأسبوع'"));
    expect(strings, contains("older = 'أقدم'"));
  });

  test('notification rows preserve unread and destination behavior', () {
    final source = File('$_dir/notifications_screen.dart').readAsStringSync();
    final row = File('$_dir/notification_row.dart').readAsStringSync();

    expect(row, contains('item.unread'));
    expect(row, isNot(contains("'مهم'")), reason: 'the important tag is gone');
    expect(source, contains('if (item.unread)'));
    expect(source, contains('await openNotificationPayload('));
    expect(source, contains("eventType: 'destination_opened'"));
  });

  test('the notifications page has no preferences screen, button or settings call', () {
    final files = Directory(_dir).listSync().whereType<File>().map((f) => f.readAsStringSync()).join('\n');
    final repository = File('lib/features/notifications/data/notifications_repository.dart').readAsStringSync();

    expect(File('$_dir/notification_preferences_sheet.dart').existsSync(), isFalse);
    for (final gone in ['تفضيلات الإشعارات', 'حفظ التفضيلات', 'ساعات الهدوء', 'savePreferences', 'JovxNotificationPreferences']) {
      expect(files, isNot(contains(gone)), reason: gone);
      expect(repository, isNot(contains(gone)), reason: gone);
    }
    expect(repository, isNot(contains('PushSettings')));
  });
}
