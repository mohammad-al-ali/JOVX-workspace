import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/features/points/data/points_redemption_key_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final disk = <String, String>{};
  var failWrites = false;
  Completer<void>? holdRead;
  Completer<void>? enteredRead;
  String? identity = 'A';
  PointsRedemptionKeyStore store() => PointsRedemptionKeyStore(identityReader: () => identity);
  setUp(() {
    disk.clear(); failWrites = false; holdRead = null; enteredRead = null; identity = 'A';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      final args = Map<String, dynamic>.from(call.arguments as Map);
      final key = args['key'] as String;
      if (call.method == 'read') {
        final captured = disk[key];
        final barrier = holdRead;
        if (barrier != null) {
          holdRead = null;
          enteredRead!.complete();
          await barrier.future;
        }
        return captured;
      }
      if (call.method == 'write') {
        if (failWrites) throw PlatformException(code: 'storage unavailable');
        disk[key] = args['value'] as String;
      }
      return null;
    });
  });
  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));

  test('concurrent products retain both unresolved keys after restart', () async {
    final gate = Completer<void>(); holdRead = gate; enteredRead = Completer<void>();
    final first = store().acquire(productCode: 'A', qty: 1);
    await enteredRead!.future;
    final second = store().acquire(productCode: 'B', qty: 1);
    gate.complete();
    final keys = await Future.wait([first, second]);
    expect(keys[0], isNot(keys[1]));
    expect(await store().acquire(productCode: 'A', qty: 1), keys[0]);
    expect(await store().acquire(productCode: 'B', qty: 1), keys[1]);
  });
  test('cleanup cannot erase a concurrent product or a newer same-product attempt', () async {
    final s = store(); final old = await s.acquire(productCode: 'A', qty: 1);
    final gate = Completer<void>(); holdRead = gate; enteredRead = Completer<void>();
    final cleanup = s.complete(productCode: 'A', qty: 1, identity: 'A', requestKey: old);
    await enteredRead!.future;
    final pending = store().acquire(productCode: 'B', qty: 1);
    gate.complete(); await cleanup;
    final b = await pending;
    final newer = await s.acquire(productCode: 'A', qty: 1);
    await s.complete(productCode: 'A', qty: 1, identity: 'A', requestKey: old);
    expect(await store().acquire(productCode: 'A', qty: 1), newer);
    expect(await store().acquire(productCode: 'B', qty: 1), b);
  });
  test('lost server response retries one debit after restart and account switch', () async {
    final s = store(); final key = await s.acquire(productCode: 'voucher', qty: 1);
    final serverOrders = <String, int>{};
    serverOrders.putIfAbsent(key, () => 200); // Server committed; response was lost.
    identity = 'B';
    final b = await store().acquire(productCode: 'voucher', qty: 1);
    identity = 'A';
    final retry = await store().acquire(productCode: 'voucher', qty: 1);
    serverOrders.putIfAbsent(retry, () => 200);
    expect(serverOrders.length, 1);
    identity = 'B';
    await s.complete(productCode: 'voucher', qty: 1, identity: 'A', requestKey: key);
    expect(await store().acquire(productCode: 'voucher', qty: 1), b);
  });
  test('corrupt persistent state blocks new requests and is never erased', () async {
    final s = store(); await s.acquire(productCode: 'voucher', qty: 1);
    final storageKey = disk.keys.single;
    for (final corrupt in ['{broken', '{"voucher:1":17}', '{"voucher:1":"bad"}']) {
      disk[storageKey] = corrupt;
      await expectLater(store().acquire(productCode: 'voucher', qty: 1), throwsA(isA<JovxApiException>()));
      expect(disk[storageKey], corrupt);
    }
  });
  test('failed cleanup preserves the original key and more than 50 attempts do not evict it', () async {
    final s = store(); final first = await s.acquire(productCode: 'first', qty: 1);
    failWrites = true;
    await expectLater(s.complete(productCode: 'first', qty: 1, identity: 'A', requestKey: first), throwsA(isA<JovxApiException>()));
    failWrites = false;
    for (var i = 0; i < 51; i++) { await s.acquire(productCode: 'product-$i', qty: 1); }
    expect(await store().acquire(productCode: 'first', qty: 1), first);
    expect((jsonDecode(disk.values.single) as Map).length, 52);
  });
  test('a failed first write never permits an unpersisted key to be sent', () async {
    failWrites = true;
    await expectLater(store().acquire(productCode: 'voucher', qty: 1), throwsA(isA<JovxApiException>()));
    expect(disk, isEmpty);
  });
}
