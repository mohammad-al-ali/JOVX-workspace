import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_receipt.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notification_row.dart';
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
  _FakeRepository(this.rows, {this.unread = 2});

  /// The account's notifications, newest first: what the flat inbox serves.
  final List<JovxNotificationItem> rows;
  final int unread;

  /// A request at such an offset waits until its completer is completed.
  final gates = <int, Completer<void>>{};
  bool fail = false;
  int markAllCalls = 0;
  int loads = 0;
  final offsets = <int>[];
  final reads = <String>[];
  final tracked = <String>[];

  @override
  Future<JovxNotificationsSnapshot> load({int offset = 0, int limit = NotificationsRepository.pageSize}) async {
    loads++;
    offsets.add(offset);
    final gate = gates[offset];
    if (gate != null) await gate.future;
    if (fail) throw Exception('offline');
    return JovxNotificationsSnapshot(unread: _count(unread), rows: rows.skip(offset).take(limit).toList());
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

/// [count] notifications, newest first, one minute apart.
List<JovxNotificationItem> _many(int count, {String prefix = 'p'}) => [
      for (var i = 0; i < count; i++)
        _item(
          'jovx:$prefix$i',
          title: 'إشعار $prefix$i',
          createdAt: DateTime.now().subtract(Duration(minutes: i + 1)),
        ),
    ];

/// A signed-in account that is a family member (no network).
class _FamilyController extends ShellTestController {
  _FamilyController() : super(signedIn: true);

  @override
  bool get isFamilyAccount => true;
}

void main() {
  setUpAll(loadAppFonts);

  /// On a tall screen by default, so a whole page of rows is built at once.
  Future<void> pumpScreen(WidgetTester t, _FakeRepository repository, {Size size = const Size(390, 9000)}) async {
    mockStorage(t);
    phone(t, size: size);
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

  testWidgets('the refresh button reloads from the newest notification and pull-to-refresh still works', (t) async {
    final repository = _FakeRepository([_item('jovx:1')], unread: 0);
    await pumpScreen(t, repository, size: const Size(390, 844));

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

  group('the inbox is one flat feed', () {
    Finder rowsOnScreen() => find.byType(NotificationRow);
    final loadMore = find.byKey(const Key('notifications-load-more'));

    Future<void> tapAndLoad(WidgetTester t, Finder finder) async {
      await t.tap(finder);
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
    }

    testWidgets('an empty inbox is the empty state after exactly one request', (t) async {
      final repository = _FakeRepository(const [], unread: 0);
      await pumpScreen(t, repository);

      expect(find.text(JovxNotificationsStrings.empty), findsOneWidget);
      expect(repository.offsets, [0]);
      await close(t);
    });

    testWidgets('a notification of any age shows after one request', (t) async {
      final repository = _FakeRepository([
        _item('jovx:old', title: 'قديم جداً', createdAt: DateTime.now().subtract(const Duration(days: 80))),
      ], unread: 1);
      await pumpScreen(t, repository);

      expect(find.text('قديم جداً'), findsOneWidget);
      expect(repository.offsets, [0]);
      await close(t);
    });

    testWidgets('the second page is appended and merged without duplicates, newest first', (t) async {
      final repository = _FakeRepository(_many(45), unread: 0);
      await pumpScreen(t, repository);
      expect(rowsOnScreen(), findsNWidgets(30));
      expect(loadMore, findsOneWidget);

      // Two notices arrive meanwhile: the older ones move down by two, so the
      // next page repeats the last two rows of the first.
      repository.rows.insertAll(0, _many(2, prefix: 'n').map((item) => item.copyWith()));
      await tapAndLoad(t, loadMore);

      expect(repository.offsets, [0, 30]);
      // The repeated p28 and p29 are one row each; the two new ones wait for a
      // push or a refresh.
      expect(rowsOnScreen(), findsNWidgets(45), reason: 'each notification once');
      expect(find.text('إشعار p28'), findsOneWidget);
      expect(find.text('إشعار p29'), findsOneWidget);
      expect(find.text('إشعار n0'), findsNothing);
      expect(t.getTopLeft(find.text('إشعار p29')).dy, lessThan(t.getTopLeft(find.text('إشعار p44')).dy));
      await close(t);
    });

    testWidgets('«عرض المزيد» goes away on a short page', (t) async {
      final repository = _FakeRepository(_many(40), unread: 0);
      await pumpScreen(t, repository);
      expect(loadMore, findsOneWidget);

      await tapAndLoad(t, loadMore);

      expect(rowsOnScreen(), findsNWidgets(40));
      expect(loadMore, findsNothing);
      await close(t);
    });

    testWidgets('a short first page has no «عرض المزيد» at all', (t) async {
      await pumpScreen(t, _FakeRepository(_many(3), unread: 0));

      expect(loadMore, findsNothing);
      await close(t);
    });

    testWidgets('after a full page that is the last one, the next request ends the list', (t) async {
      final repository = _FakeRepository(_many(30), unread: 0);
      await pumpScreen(t, repository);
      expect(loadMore, findsOneWidget);

      await tapAndLoad(t, loadMore);

      expect(repository.offsets, [0, 30]);
      expect(rowsOnScreen(), findsNWidgets(30));
      expect(loadMore, findsNothing);
      await close(t);
    });

    testWidgets('an incoming push folds the newest page in and keeps the older rows', (t) async {
      final repository = _FakeRepository(_many(45), unread: 1);
      await pumpScreen(t, repository);
      await tapAndLoad(t, loadMore);
      expect(rowsOnScreen(), findsNWidgets(45));
      repository.offsets.clear();

      repository.rows.insert(0, _item('jovx:n', title: 'وصل الآن', createdAt: DateTime.now()));
      JovxNotificationPushService.instance.incomingRevision.value++;
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(repository.offsets, [0], reason: 'only the newest page is asked');
      expect(rowsOnScreen(), findsNWidgets(46));
      expect(t.getTopLeft(find.text('وصل الآن')).dy, lessThan(t.getTopLeft(find.text('إشعار p0')).dy));
      expect(find.text('إشعار p44'), findsOneWidget, reason: 'the loaded older rows stay');
      await close(t);
    });

    testWidgets('after a push, the next page still starts where the older rows end', (t) async {
      final repository = _FakeRepository(_many(70), unread: 0);
      await pumpScreen(t, repository);
      repository.rows.insert(0, _item('jovx:n', title: 'وصل الآن', createdAt: DateTime.now()));
      JovxNotificationPushService.instance.incomingRevision.value++;
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      repository.offsets.clear();

      await tapAndLoad(t, loadMore);

      expect(repository.offsets, [31], reason: '30 loaded plus the one that arrived');
      expect(rowsOnScreen(), findsNWidgets(61));
      await close(t);
    });

    testWidgets('the refresh button starts again at offset 0 and drops the older pages', (t) async {
      final repository = _FakeRepository(_many(45), unread: 0);
      await pumpScreen(t, repository);
      await tapAndLoad(t, loadMore);
      expect(rowsOnScreen(), findsNWidgets(45));
      repository.offsets.clear();

      await tapAndLoad(t, find.byKey(const Key('notifications-refresh')));

      expect(repository.offsets, [0]);
      expect(rowsOnScreen(), findsNWidgets(30));
      expect(loadMore, findsOneWidget);
      await close(t);
    });

    testWidgets('a page that a refresh replaced is discarded when it finally answers', (t) async {
      final repository = _FakeRepository(_many(45), unread: 0);
      await pumpScreen(t, repository);
      repository.gates[30] = Completer<void>();

      await t.tap(loadMore);
      await t.pump();
      await tapAndLoad(t, find.byKey(const Key('notifications-refresh')));
      repository.gates[30]!.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));

      expect(rowsOnScreen(), findsNWidgets(30));
      expect(find.text('إشعار p44'), findsNothing, reason: 'its answer came after the refresh replaced it');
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
}
