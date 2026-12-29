import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/notifications/services/account_language_sync.dart';

void main() {
  String? account;
  var language = 'ar';
  var offline = false;
  final sent = <String>[];

  late AccountLanguageSync sync;

  setUp(() {
    account = null;
    language = 'ar';
    offline = false;
    sent.clear();
    sync = AccountLanguageSync(
      account: () => account,
      language: () => language,
      send: (who, code) async {
        if (offline) throw Exception('offline');
        sent.add('$who $code');
      },
    );
  });

  test('a visitor sends nothing', () {
    sync.sync();
    expect(sent, isEmpty);
  });

  test('sent after sign-in and on a change of language, once each', () async {
    account = 'member:1';
    sync.sync();
    sync.sync();
    language = 'ku';
    sync.sync();
    expect(sent, ['member:1 ar', 'member:1 ku']);
  });

  test('another account on the same phone sends its own', () {
    account = 'member:1';
    sync.sync();
    account = null;
    sync.sync();
    account = 'partner';
    sync.sync();
    expect(sent, ['member:1 ar', 'partner ar']);
  });

  test('a failure waits for retry, and retry after a success sends nothing', () async {
    account = 'member:1';
    offline = true;
    sync.sync();
    await Future<void>.delayed(Duration.zero);
    offline = false;
    sync.sync();
    expect(sent, isEmpty);
    sync.retry();
    await Future<void>.delayed(Duration.zero);
    sync.retry();
    expect(sent, ['member:1 ar']);
  });
}
