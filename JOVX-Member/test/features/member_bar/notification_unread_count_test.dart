import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/notifications/data/notifications_repository.dart';
import 'package:jovx_flutter_clean/features/notifications/domain/notification_models.dart';
import 'package:jovx_flutter_clean/features/notifications/presentation/notification_unread_count.dart';

class _Controller extends JovxController {
  bool signedIn = true;

  @override
  bool get loggedIn => signedIn;

  void change({required bool signedIn}) {
    this.signedIn = signedIn;
    notifyListeners();
  }
}

JovxNotificationCount _count(int total) => JovxNotificationCount(
  total: total,
  store: 0,
  support: 0,
  rewards: 0,
  jovx: total,
);

class _Repository extends NotificationsRepository {
  _Repository();

  int requests = 0;
  int? cached;
  Object? failure;

  /// Answers wait on these when set, in the order they were asked.
  final pending = <Completer<JovxNotificationCount>>[];
  bool hold = false;
  int next = 0;

  @override
  Future<JovxNotificationCount> unreadCount() {
    requests++;
    if (hold) {
      final completer = Completer<JovxNotificationCount>();
      pending.add(completer);
      return completer.future;
    }
    final error = failure;
    if (error != null) return Future.error(error);
    return Future.value(_count(next));
  }

  @override
  Future<JovxNotificationCount?> unreadCountCached() async =>
      cached == null ? null : _count(cached!);
}

void main() {
  late _Controller controller;
  late _Repository repository;
  late ValueNotifier<int> incoming;
  late NotificationUnreadCount unread;

  setUp(() {
    controller = _Controller();
    repository = _Repository();
    incoming = ValueNotifier<int>(0);
    unread = NotificationUnreadCount(
      controller: controller,
      repository: repository,
      incoming: incoming,
    );
  });

  tearDown(() {
    unread.dispose();
    incoming.dispose();
    controller.dispose();
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

  test('shows the cached count first, then the server count', () async {
    repository
      ..cached = 3
      ..next = 7;
    final slow = NotificationUnreadCount(
      controller: controller,
      repository: repository,
      incoming: incoming,
      firstLoadDelay: const Duration(milliseconds: 40),
    )..start();
    addTearDown(slow.dispose);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(slow.value, 3);
    expect(repository.requests, 0);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(slow.value, 7);
    expect(repository.requests, 1);
  });

  test('a push refreshes the count', () async {
    repository.next = 1;
    unread.start();
    await settle();
    repository.next = 2;
    incoming.value++;
    await settle();
    expect(unread.value, 2);
    expect(repository.requests, 2);
  });

  test('refresh() asks again, as when the notifications page closes', () async {
    repository.next = 4;
    unread.start();
    await settle();
    repository.next = 0;
    await unread.refresh();
    expect(unread.value, 0);
    expect(repository.requests, 2);
  });

  test('a request on its way is followed by one more, never doubled', () async {
    repository.hold = true;
    unread.start();
    await settle();
    expect(repository.requests, 1);
    incoming.value++;
    unawaited(unread.refresh());
    await settle();
    // Still one on the wire; the news is queued behind it.
    expect(repository.requests, 1);
    repository.hold = false;
    repository.next = 9;
    repository.pending.single.complete(_count(5));
    await settle();
    expect(repository.requests, 2);
    expect(unread.value, 9);
  });

  test('sign-out resets the count and sign-in loads it again', () async {
    repository.next = 6;
    unread.start();
    await settle();
    expect(unread.value, 6);

    controller.change(signedIn: false);
    expect(unread.value, 0);
    final asked = repository.requests;
    incoming.value++;
    await settle();
    expect(repository.requests, asked, reason: 'nobody is signed in');

    repository.next = 2;
    controller.change(signedIn: true);
    await settle();
    expect(unread.value, 2);
  });

  test('an answer for an account that has left is dropped', () async {
    repository.hold = true;
    unread.start();
    await settle();
    controller.change(signedIn: false);
    repository.pending.single.complete(_count(8));
    await settle();
    expect(unread.value, 0);
  });

  test('a failure blocks nothing and keeps the count', () async {
    repository
      ..cached = 5
      ..failure = JovxApiException('X');
    unread.start();
    await settle();
    expect(unread.value, 5);
    repository.failure = StateError('offline');
    await unread.refresh();
    expect(unread.value, 5);
  });

  test('a guest asks for nothing', () async {
    controller.signedIn = false;
    unread.start();
    await settle();
    await unread.refresh();
    expect(repository.requests, 0);
    expect(unread.value, 0);
  });

  test('a late first load is cancelled by dispose', () async {
    final late = NotificationUnreadCount(
      controller: controller,
      repository: repository,
      incoming: incoming,
      firstLoadDelay: const Duration(hours: 1),
    )..start();
    late.dispose();
    await settle();
    expect(repository.requests, 0);
  });
}
