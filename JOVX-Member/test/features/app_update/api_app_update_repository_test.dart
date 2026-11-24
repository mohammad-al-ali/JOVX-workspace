import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/features/app_update/data/api_app_update_repository.dart';
import 'package:jovx_flutter_clean/features/app_update/domain/app_update.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  ResponseBody Function(RequestOptions) respond;
  final requests = <Uri>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(options.uri);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

final _apk = Uint8List.fromList(List<int>.generate(4096, (i) => i % 251));
final _apkSha = sha256.convert(_apk).toString();

Map<String, Object?> _offer({
  String action = 'OPTIONAL',
  String? url = 'https://github.com/o/jovx-releases/releases/download/member-2001/app.apk',
  String? sha,
  int? size,
}) =>
    {
      'action': action,
      'currentBuild': 1788,
      'minSupportedBuild': 0,
      'latestVersionName': '0.17.88+2001',
      'latestBuildNumber': 2001,
      'downloadUrl': url,
      'sha256': sha ?? _apkSha,
      'sizeBytes': size ?? _apk.length,
      'notes': 'إصلاحات',
    };

void main() {
  late Directory cache;
  late _Server api;
  late _Server files;
  late List<String> opened;
  late bool installerOpens;

  ApiAppUpdateRepository repository() => ApiAppUpdateRepository(
        api: JovxApi(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = api),
        app: 'member',
        installedBuild: () async => 1788,
        cacheDirectory: () async => cache,
        openInstaller: (path) async {
          opened.add(path);
          return installerOpens;
        },
        downloader: Dio()..httpClientAdapter = files,
      );

  AppUpdate update({String? sha, int? size}) => AppUpdate(
        action: UpdateAction.optional,
        versionName: '0.17.88+2001',
        buildNumber: 2001,
        downloadUrl: 'https://github.com/o/jovx-releases/releases/download/member-2001/app.apk',
        sha256: sha ?? _apkSha,
        sizeBytes: size ?? _apk.length,
      );

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('jovx-update-test-');
    api = _Server((_) => _json(200, _offer()));
    files = _Server((_) => ResponseBody.fromBytes(_apk, 200));
    opened = [];
    installerOpens = true;
  });
  tearDown(() => cache.delete(recursive: true));

  Future<AppUpdateFailureKind> failureOf(Future<Object?> Function() call) async {
    try {
      await call();
    } on AppUpdateFailure catch (e) {
      return e.kind;
    }
    fail('expected an AppUpdateFailure');
  }

  test('check asks about the installed build and returns the server offer', () async {
    final result = await repository().check();

    expect(api.requests.single.path, '/api/v1/app-updates');
    expect(api.requests.single.queryParameters, {'app': 'member', 'platform': 'android', 'build': '1788'});
    expect(result.action, UpdateAction.optional);
    expect(result.buildNumber, 2001);
    expect(result.versionName, '0.17.88+2001');
    expect(result.sha256, _apkSha);
    expect(result.sizeBytes, _apk.length);
    expect(result.notes, 'إصلاحات');

    api.respond = (_) => _json(200, _offer(action: 'REQUIRED'));
    expect((await repository().check()).isRequired, isTrue);
  });

  test('no update, or an offer that cannot be verified, is no offer', () async {
    Future<bool> offered(Map<String, Object?> body) async {
      api.respond = (_) => _json(200, body);
      return (await repository().check()).available;
    }

    expect(await offered({'action': 'NONE', 'currentBuild': 1788, 'minSupportedBuild': 0}), isFalse);
    expect(await offered(_offer(url: 'http://example.com/app.apk')), isFalse, reason: 'not https');
    expect(await offered(_offer(sha: 'ABC')), isFalse, reason: 'not a SHA-256');
    expect(await offered(_offer(size: 0)), isFalse);
    expect(await offered(_offer(action: 'SOMETHING_NEW')), isFalse);
  });

  test('a failed check is a network failure', () async {
    api.respond = (_) => _json(503, {'code': 'SERVICE_UNAVAILABLE', 'status': 503});
    expect(await failureOf(repository().check), AppUpdateFailureKind.network);
  });

  test('download stores the verified file and reports progress', () async {
    final progress = <double>[];
    final path = await repository().download(update(), onProgress: progress.add);

    expect(await File(path).readAsBytes(), _apk);
    expect(path, contains('jovx-member-2001.apk'));
    expect(progress.last, 1.0);
    expect(files.requests.single.host, 'github.com');
    expect(files.requests.single.path, endsWith('/member-2001/app.apk'));
  });

  test('a file with the wrong digest or size is deleted and never returned', () async {
    final wrongDigest = update(sha: 'a' * 64);
    expect(await failureOf(() => repository().download(wrongDigest)), AppUpdateFailureKind.integrity);
    expect(await Directory('${cache.path}/app_update').list().isEmpty, isTrue);

    final wrongSize = update(size: _apk.length + 1);
    expect(await failureOf(() => repository().download(wrongSize)), AppUpdateFailureKind.integrity);
    expect(await Directory('${cache.path}/app_update').list().isEmpty, isTrue);
  });

  test('a download that fails is a network failure and leaves no partial file', () async {
    files.respond = (o) => throw DioException.connectionError(requestOptions: o, reason: 'offline');
    expect(await failureOf(() => repository().download(update())), AppUpdateFailureKind.network);
    expect(await Directory('${cache.path}/app_update').list().isEmpty, isTrue);
  });

  test('an already verified download is reused and older builds are removed', () async {
    final first = await repository().download(update());
    await repository().download(update());
    expect(files.requests.length, 1, reason: 'the verified file is not downloaded twice');

    final stale = File('${cache.path}/app_update/jovx-member-1999.apk')..writeAsBytesSync([1, 2, 3]);
    await File(first).writeAsBytes([9, 9, 9]); // damaged on disk
    final again = await repository().download(update());
    expect(await File(again).readAsBytes(), _apk, reason: 'a damaged file is replaced');
    expect(stale.existsSync(), isFalse);
  });

  test('install opens the system installer and reports when it cannot', () async {
    await repository().install('/cache/app.apk');
    expect(opened, ['/cache/app.apk']);

    installerOpens = false;
    expect(await failureOf(() => repository().install('/cache/app.apk')), AppUpdateFailureKind.install);
  });
}
