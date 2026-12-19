import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_receipt.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_screen.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notifications_strings.dart';
import 'package:jovx_flutter_clean/features/notifications/services/notification_push_service.dart';

import '../member_bar/member_bar_harness.dart';

JovxNotificationItem _item(
  String id, {
  String kind = 'general',
  String category = 'general',
  String title = 'عنوان',
  String body = 'نص الإشعار',
  bool unread = true,
  DateTime? createdAt,
  NotificationReceipt? receipt,
}) =>
    JovxNotificationItem(
      id: id,
      source: 'jovx',
      kind: kind,
      category: category,
      title: title,
      body: body,
      imageUrl: '',
      createdAt: createdAt ?? DateTime.now().subtract(const Duration(minutes: 5)),
      readAt: null,
      unread: unread,
      route: '',
      actionType: '',
      actionValue: '',
      priority: 'high',
      campaignId: '',
      ticketId: '',
      subject: '',
      productCode: '',
      productName: '',
      receipt: receipt,
    );

JovxNotificationCount _count(int total) =>
    JovxNotificationCount(total: total, store: 0, support: 0, rewards: 0, jovx: total);

class _FakeRepository extends NotificationsRepository {
  _FakeRepository(this.rows, {this.unread = 2, this.weeks});

  final List<JovxNotificationItem> rows;
  final int unread;

  /// Rows by week offset; when null, [rows] are the newest week and nothing is older.
  Map<int, List<JovxNotificationItem>>? weeks;

  /// A call for such a week waits until its completer is completed.
  final gates = <int, Completer<void>>{};
  bool fail = false;
  int markAllCalls = 0;
  int loads = 0;
  final offsets = <int>[];
  final reads = <String>[];
  final tracked = <String>[];

  @override
  Future<JovxNotificationsSnapshot> load({int weekOffset = 0, String? beforeDate, String? beforeId}) async {
    loads++;
    offsets.add(weekOffset);
    final gate = gates[weekOffset];
    if (gate != null) await gate.future;
    if (fail) throw Exception('offline');
    final list = weeks != null ? (weeks![weekOffset] ?? const <JovxNotificationItem>[]) : (weekOffset == 0 ? rows : const <JovxNotificationItem>[]);
    return JovxNotificationsSnapshot(unread: _count(unread), rows: List.of(list));
  }

  @override
  Future<JovxNotificationCount> markAllRead() async {
    markAllCalls++;
    return _count(0);
  }

  @override
  Future<JovxNotificationCount?> markRead(String notificationId) async {
    reads.add(notificationId);
    return _count(0);
  }

  @override
  Future<void> track({
    required String notificationId,
    required String eventType,
    Map<String, dynamic> metadata = const {},
  }) async {
    tracked.add('$notificationId:$eventType');
  }
}

/// A signed-in account that is a family member (no network).
class _FamilyController extends ShellTestController {
  _FamilyController() : super(signedIn: true);

  @override
  bool get isFamilyAccount => true;
}

void main() {
  setUpAll(loadAppFonts);

  Future<void> pumpScreen(WidgetTester t, _FakeRepository repository) async {
    mockStorage(t);
    phone(t);
    final controller = ShellTestController(signedIn: true);
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: NotificationsScreen(controller: controller, repository: repository),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 20));
  }

  testWidgets('a purchase receipt shows the amount paid and the savings and points chips', (t) async {
    await pumpScreen(
      t,
      _FakeRepository([
        _item(
          'jovx:1',
          kind: 'sale_receipt',
          category: 'savings',
          title: 'فاتورة جديدة',
          body: 'نص الخادم',
          receipt: const NotificationReceipt(paid: 87500, saved: 12500, points: 125),
        ),
      ]),
    );

    expect(find.text('فاتورة جديدة'), findsOneWidget);
    expect(find.text('دفعت 87,500 ل.س'), findsOneWidget);
    expect(find.text('نص الخادم'), findsNothing);
    expect(find.text('وفّرت 12,500 ل.س'), findsOneWidget);
    expect(find.text('+125 نقطة'), findsOneWidget);
    await close(t);
  });

  testWidgets('a family purchase tells the points went to the card holder', (t) async {
    await pumpScreen(
      t,
      _FakeRepository([
        _item(
          'jovx:1',
          kind: 'sale_receipt',
          receipt: const NotificationReceipt(paid: 5000, saved: 500, points: 125, pointsFor: NotificationPointsFor.holder),
        ),
      ]),
    );

    expect(find.text('+125 نقطة لصاحب البطاقة'), findsOneWidget);
    expect(find.text('+125 نقطة'), findsNothing);
    await close(t);
  });

  testWidgets("the holder's notice shows only the points chip and the server's text", (t) async {
    await pumpScreen(
      t,
      _FakeRepository([
        _item('jovx:1', kind: 'sale_receipt', body: 'اشترى أحد أفراد عائلتك', receipt: const NotificationReceipt(points: 40)),
      ]),
    );

    expect(find.text('اشترى أحد أفراد عائلتك'), findsOneWidget);
    expect(find.byKey(const Key('notification-chip-points')), findsOneWidget);
    expect(find.byKey(const Key('notification-chip-saved')), findsNothing);
    await close(t);
  });

  testWidgets('a chip whose value is 0 is not shown', (t) async {
    await pumpScreen(
      t,
      _FakeRepository([
        _item('jovx:1', kind: 'sale_receipt', receipt: const NotificationReceipt(paid: 5000, saved: 0, points: 0)),
      ]),
    );

    expect(find.byKey(const Key('notification-chip-saved')), findsNothing);
    expect(find.byKey(const Key('notification-chip-points')), findsNothing);
    await close(t);
  });

  testWidgets('a legacy receipt is a plain row with the server text and no chips', (t) async {
    await pumpScreen(t, _FakeRepository([_item('jovx:1', kind: 'sale_receipt', body: 'تمت عملية شراء')]));

    expect(find.text('تمت عملية شراء'), findsOneWidget);
    expect(find.byKey(const Key('notification-chip-saved')), findsNothing);
    expect(find.byKey(const Key('notification-chip-points')), findsNothing);
    await close(t);
  });

  testWidgets('the list has day headers and none of the removed controls', (t) async {
    await pumpScreen(
      t,
      _FakeRepository([
        _item('jovx:1', title: 'اليوم الأول'),
        _item('jovx:2', title: 'قديم', createdAt: DateTime.now().subtract(const Duration(days: 30))),
      ]),
    );

    expect(find.text(JovxNotificationsStrings.today), findsOneWidget);
    expect(find.text(JovxNotificationsStrings.older), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    for (final removed in ['الكل', 'العروض', 'الجوائز', 'حسابي', 'آخر الإشعارات', 'مهم', 'جوائز', 'متجر', 'دعم']) {
      expect(find.text(removed), findsNothing, reason: removed);
    }
    expect(find.textContaining('إشعار جديد'), findsNothing);
    expect(find.textContaining('عرض المزيد من هذا الأسبوع'), findsNothing);
    await close(t);
  });

  testWidgets('«قراءة الكل» marks everything read and goes away', (t) async {
    final repository = _FakeRepository([_item('jovx:1'), _item('jovx:2')]);
    await pumpScreen(t, repository);

    expect(find.byKey(const Key('notification-unread-dot')), findsNWidgets(2));
    await t.tap(find.text(JovxNotificationsStrings.readAll));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));

    expect(repository.markAllCalls, 1);
    expect(find.text(JovxNotificationsStrings.readAll), findsNothing);
    expect(find.byKey(const Key('notification-unread-dot')), findsNothing);
    await close(t);
  });

  testWidgets('«قراءة الكل» is not offered when nothing is unread, and there is no preferences button', (t) async {
    await pumpScreen(t, _FakeRepository([_item('jovx:1', unread: false)], unread: 0));

    expect(find.text(JovxNotificationsStrings.readAll), findsNothing);
    expect(find.byKey(const Key('notifications-preferences')), findsNothing);
    expect(find.byIcon(Icons.tune_rounded), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    await close(t);
  });

  testWidgets('with no notifications: one sentence, and no retry button', (t) async {
    await pumpScreen(t, _FakeRepository(const [], unread: 0));

    expect(find.text(JovxNotificationsStrings.empty), findsOneWidget);
    expect(find.byKey(const Key('notifications-retry')), findsNothing);
    await close(t);
  });

  testWidgets('a failed load shows one sentence and a retry that loads again', (t) async {
    final repository = _FakeRepository([_item('jovx:1')], unread: 0)..fail = true;
    await pumpScreen(t, repository);

    expect(find.text(JovxNotificationsStrings.loadFailed), findsOneWidget);
    repository.fail = false;
    await t.tap(find.byKey(const Key('notifications-retry')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));

    expect(find.text('عنوان'), findsOneWidget);
    expect(find.byKey(const Key('notifications-retry')), findsNothing);
    await close(t);
  });

  testWidgets('the end of the list offers older notifications once, and stops when there are none', (t) async {
    final repository = _FakeRepository([_item('jovx:1')], unread: 0);
    await pumpScreen(t, repository);

    expect(find.byKey(const Key('notifications-load-more')), findsOneWidget);
    final before = repository.loads;
    await t.tap(find.byKey(const Key('notifications-load-more')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));

    expect(repository.loads, greaterThan(before));
    expect(find.text('عنوان'), findsOneWidget, reason: 'the notifications already shown stay');
    expect(find.byKey(const Key('notifications-load-more')), findsNothing);
    await close(t);
  });

  testWidgets('the refresh button reloads from the newest week and pull-to-refresh still works', (t) async {
    final repository = _FakeRepository([_item('jovx:1')], unread: 0);
    await pumpScreen(t, repository);

    expect(find.byTooltip(JovxNotificationsStrings.refreshTooltip), findsOneWidget);
    final before = repository.loads;
    repository.rows.add(_item('jovx:2', title: 'جديد'));
    await t.tap(find.byKey(const Key('notifications-refresh')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));

    expect(repository.loads, greaterThan(before));
    expect(find.text('جديد'), findsOneWidget);

    final afterButton = repository.loads;
    await t.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(repository.loads, greaterThan(afterButton));
    await close(t);
  });

  testWidgets('a family member has no preferences button either', (t) async {
    mockStorage(t);
    phone(t);
    final controller = _FamilyController();
    addTearDown(controller.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: JovxPremiumTheme.light,
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: NotificationsScreen(controller: controller, repository: _FakeRepository([_item('jovx:1')])),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const Key('notifications-preferences')), findsNothing);
    expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
    expect(find.byKey(const Key('notifications-refresh')), findsOneWidget);
    await close(t);
  });

  group('looking back through the weeks', () {
    testWidgets('a newest notification 6 weeks old still shows, found one call after the other', (t) async {
      final repository = _FakeRepository(const [], unread: 1, weeks: {
        6: [_item('jovx:old', title: 'قديم جداً', createdAt: DateTime.now().subtract(const Duration(days: 45)))],
      });
      await pumpScreen(t, repository);

      expect(find.text('قديم جداً'), findsOneWidget);
      expect(find.text(JovxNotificationsStrings.empty), findsNothing);
      expect(repository.offsets, [0, 1, 2, 3, 4, 5, 6], reason: 'it stops at the first week with rows');
      await close(t);
    });

    testWidgets('a truly empty inbox ends after the 14 weeks the server keeps', (t) async {
      final repository = _FakeRepository(const [], unread: 0);
      await pumpScreen(t, repository);

      expect(find.text(JovxNotificationsStrings.empty), findsOneWidget);
      expect(repository.offsets, List.generate(14, (i) => i));
      await close(t);
    });

    testWidgets('«عرض المزيد» walks the empty weeks too', (t) async {
      final repository = _FakeRepository(const [], unread: 0, weeks: {
        0: [_item('jovx:new', title: 'جديد')],
        7: [_item('jovx:old', title: 'قديم', createdAt: DateTime.now().subtract(const Duration(days: 49)))],
      });
      await pumpScreen(t, repository);
      repository.offsets.clear();

      await t.tap(find.byKey(const Key('notifications-load-more')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(repository.offsets, [1, 2, 3, 4, 5, 6, 7]);
      expect(find.text('جديد'), findsOneWidget);
      expect(find.text('قديم'), findsOneWidget);
      await close(t);
    });
  });

  group('refreshing keeps the older weeks', () {
    testWidgets('an incoming push folds the newest week in and keeps the older rows', (t) async {
      final repository = _FakeRepository(const [], unread: 1, weeks: {
        0: [_item('jovx:a', title: 'الأول')],
        1: [_item('jovx:b', title: 'الأقدم', createdAt: DateTime.now().subtract(const Duration(days: 9)))],
      });
      await pumpScreen(t, repository);
      await t.tap(find.byKey(const Key('notifications-load-more')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('الأقدم'), findsOneWidget);
      repository.offsets.clear();

      repository.weeks![0] = [
        _item('jovx:n', title: 'وصل الآن', createdAt: DateTime.now()),
        _item('jovx:a', title: 'الأول'),
      ];
      JovxNotificationPushService.instance.incomingRevision.value++;
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(repository.offsets, [0], reason: 'only the newest week is asked');
      expect(find.text('وصل الآن'), findsOneWidget);
      expect(find.text('الأول'), findsOneWidget);
      expect(find.text('الأقدم'), findsOneWidget, reason: 'the loaded older week stays');
      expect(t.getTopLeft(find.text('وصل الآن')).dy, lessThan(t.getTopLeft(find.text('الأول')).dy));
      await close(t);
    });

    testWidgets('the refresh button still starts again from the newest week', (t) async {
      final repository = _FakeRepository(const [], unread: 1, weeks: {
        0: [_item('jovx:a', title: 'الأول')],
        1: [_item('jovx:b', title: 'الأقدم', createdAt: DateTime.now().subtract(const Duration(days: 9)))],
      });
      await pumpScreen(t, repository);
      await t.tap(find.byKey(const Key('notifications-load-more')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      await t.tap(find.byKey(const Key('notifications-refresh')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(find.text('الأقدم'), findsNothing);
      expect(find.text('الأول'), findsOneWidget);
      await close(t);
    });

    testWidgets('opening a row marks it read and tracks it, without reloading the list', (t) async {
      final repository = _FakeRepository([_item('jovx:1', title: 'اضغطني'), _item('jovx:2', title: 'آخر')]);
      await pumpScreen(t, repository);
      final before = repository.loads;
      expect(find.byKey(const Key('notification-unread-dot')), findsNWidgets(2));

      await t.tap(find.text('اضغطني'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(repository.reads, ['jovx:1']);
      expect(repository.tracked, ['jovx:1:opened', 'jovx:1:clicked'],
          reason: 'this row goes nowhere, so no «destination opened»');
      expect(repository.loads, before, reason: 'the list is not reloaded');
      expect(find.byKey(const Key('notification-unread-dot')), findsOneWidget);
      await close(t);
    });
  });

  testWidgets('a load that a newer one replaced is discarded', (t) async {
    final repository = _FakeRepository(const [], unread: 0, weeks: {
      0: [_item('jovx:a', title: 'الحالي')],
      1: [_item('jovx:old', title: 'متأخر', createdAt: DateTime.now().subtract(const Duration(days: 9)))],
    });
    await pumpScreen(t, repository);
    repository.gates[1] = Completer<void>();

    await t.tap(find.byKey(const Key('notifications-load-more')));
    await t.pump();
    await t.tap(find.byKey(const Key('notifications-refresh')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    repository.gates[1]!.complete();
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));

    expect(find.text('الحالي'), findsOneWidget);
    expect(find.text('متأخر'), findsNothing, reason: 'its answer came after the refresh replaced it');
    await close(t);
  });
}
