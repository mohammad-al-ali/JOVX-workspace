import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/app_update/data/native_app_update.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('jovx/app_update');
  const native = NativeAppUpdate();
  final calls = <MethodCall>[];
  Object? answer;

  setUp(() {
    calls.clear();
    answer = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (answer is Exception) throw answer! as Exception;
      return answer;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('the update goes to the system installer through the app\'s own channel, with its path', () async {
    expect(await native.openInstaller('/cache/app_update/jovx.apk'), isTrue);

    expect(calls.single.method, 'openInstaller');
    expect(calls.single.arguments, {'path': '/cache/app_update/jovx.apk'});
  });

  test('an installer that could not be started is reported, not hidden', () async {
    answer = false;
    expect(await native.openInstaller('/cache/app_update/jovx.apk'), isFalse);

    answer = null;
    expect(await native.openInstaller('/cache/app_update/jovx.apk'), isFalse);
  });

  test('a platform error reaches the caller, which treats it as a failed install', () async {
    answer = PlatformException(code: 'error');
    await expectLater(native.openInstaller('/cache/app_update/jovx.apk'), throwsA(isA<PlatformException>()));
  });

  test('the signature check asks the Android side about the same file', () async {
    expect(await native.verifyApk('/cache/app_update/jovx.apk'), isTrue);
    expect(calls.single.method, 'verifyApk');
    expect(calls.single.arguments, {'path': '/cache/app_update/jovx.apk'});

    answer = null;
    expect(await native.verifyApk('/cache/app_update/jovx.apk'), isFalse);
  });
}
