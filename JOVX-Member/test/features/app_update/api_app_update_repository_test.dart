import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_api_client/jovx_api_client.dart';
import 'package:jovx_flutter_clean/features/app_update/data/api_app_update_repository.dart';
import 'package:jovx_flutter_clean/features/app_update/domain/app_update.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  ResponseBody Function(RequestOptions) respond;
  final requests = <Uri>[];

  /// The `Range` header of each request, null where none was sent.
  final ranges = <String?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(options.uri);
    ranges.add(options.headers['range'] as String?);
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

const _prefix = 'https://github.com/o/jovx-releases/releases/download/';
const _url = '${_prefix}member-2001/app.apk';

final _apk = Uint8List.fromList(List<int>.generate(4096, (i) => i % 251));
final _apkSha = sha256.convert(_apk).toString();

/// A download host that continues a file: answers a `Range` request with the rest of the APK.
/// [sendAtMost] bytes are sent per connection before it drops, when given.
ResponseBody _resumable(RequestOptions options, {int? sendAtMost}) {
  final range = options.headers['range'] as String?;
  final start = range == null ? 0 : int.parse(range.substring('bytes='.length, range.length - 1));
  final rest = _apk.sublist(start);
  Stream<Uint8List> body() async* {
    if (sendAtMost == null || sendAtMost >= rest.length) {
      yield rest;
      return;
    }
    yield rest.sublist(0, sendAtMost);
    throw const SocketException('connection dropped');
  }

  return ResponseBody(
    body(),
    range == null ? 200 : 206,
    headers: {
      if (range != null) 'content-range': ['bytes $start-${_apk.length - 1}/${_apk.length}'],
    },
  );
}

Map<String, Object?> _offer({
  String action = 'OPTIONAL',
  String? url = _url,
  String? sha,
  int? size,
  int build = 2001,
}) =>
    {
      'action': action,
      'currentBuild': 1788,
      'minSupportedBuild': 0,
      'latestVersionName': '0.17.88+$build',
      'latestBuildNumber': build,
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
  late Future<bool> Function(String path) verifyApk;
  late Future<int> Function() installedBuild;
  Dio? downloader;
  late String prefix;
  late Duration verifyTimeout;
  late int attemptsWithoutProgress;

  ApiAppUpdateRepository repository() => ApiAppUpdateRepository(
        api: JovxApi(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = api),
        app: 'member',
        allowedUrlPrefix: prefix,
        installedBuild: () => installedBuild(),
        cacheDirectory: () async => cache,
        verifyApk: (path) => verifyApk(path),
        openInstaller: (path) async {
          opened.add(path);
          return installerOpens;
        },
        downloader: (downloader ?? Dio())..httpClientAdapter = files,
        verifyTimeout: verifyTimeout,
        attemptsWithoutProgress: attemptsWithoutProgress,
        retryDelay: Duration.zero,
      );

  AppUpdate update({String? sha, int? size}) => AppUpdate(
        action: UpdateAction.optional,
        versionName: '0.17.88+2001',
        buildNumber: 2001,
        downloadUrl: _url,
        sha256: sha ?? _apkSha,
        sizeBytes: size ?? _apk.length,
      );

  Directory updates() => Directory('${cache.path}/app_update');
  File partial() => File('${updates().path}/jovx-member-2001.apk.part');
  Future<bool> nothingStored() async => !updates().existsSync() || await updates().list().isEmpty;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('jovx-update-test-');
    api = _Server((_) => _json(200, _offer()));
    files = _Server((_) => ResponseBody.fromBytes(_apk, 200));
    opened = [];
    installerOpens = true;
    verifyApk = (_) async => true;
    installedBuild = () async => 1788;
    downloader = null;
    prefix = _prefix;
    verifyTimeout = const Duration(seconds: 60);
    attemptsWithoutProgress = 3;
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

  Future<bool> offered(Map<String, Object?> body) async {
    api.respond = (_) => _json(200, body);
    return (await repository().check()).available;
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
    expect(await offered({'action': 'NONE', 'currentBuild': 1788, 'minSupportedBuild': 0}), isFalse);
    expect(await offered(_offer(url: 'http://example.com/app.apk')), isFalse, reason: 'not https');
    expect(await offered(_offer(sha: 'ABC')), isFalse, reason: 'not a SHA-256');
    expect(await offered(_offer(size: 0)), isFalse);
    expect(await offered(_offer(action: 'SOMETHING_NEW')), isFalse);
  });

  test('an offer that is not newer than the installed build is no offer', () async {
    expect(await offered(_offer(build: 1788)), isFalse, reason: 'the same build');
    expect(await offered(_offer(build: 1700, action: 'REQUIRED')), isFalse, reason: 'an older build');
    expect(await offered(_offer(build: 1789)), isTrue);
  });

  test('an offer outside the pinned download location is no offer', () async {
    expect(await offered(_offer(url: 'https://evil.example/o/jovx-releases/releases/download/app.apk')), isFalse);
    expect(await offered(_offer(url: 'https://github.com/other/repo/releases/download/x/app.apk')), isFalse);
    expect(await offered(_offer(url: '$_prefix../../../../other/repo/app.apk')), isFalse, reason: 'climbs out');
    expect(await offered(_offer(url: '$_prefix%2E%2e/app.apk')), isFalse, reason: 'climbs out, encoded');
    expect(await offered(_offer()..remove('downloadUrl')), isFalse, reason: 'no link at all');
    expect(await offered(_offer()), isTrue);
  });

  test('the link is matched part by part against the pinned location', () async {
    const file = 'member-2001/app.apk';
    expect(await offered(_offer(url: 'https://github.com.evil.example/o/jovx-releases/releases/download/$file')),
        isFalse, reason: 'look-alike host');
    expect(await offered(_offer(url: 'https://github.com/o/jovx-releases-evil/releases/download/$file')), isFalse,
        reason: 'look-alike repository');
    expect(await offered(_offer(url: 'https://github.com/o/jovx-releases/releases/download-evil/$file')), isFalse);
    expect(await offered(_offer(url: 'https://github.com@evil.example/o/jovx-releases/releases/download/$file')),
        isFalse, reason: 'user info hides the real host');
    expect(await offered(_offer(url: 'https://user:pw@github.com/o/jovx-releases/releases/download/$file')), isFalse,
        reason: 'user info');
    expect(await offered(_offer(url: 'https://github.com:8443/o/jovx-releases/releases/download/$file')), isFalse,
        reason: 'another port');
    expect(await offered(_offer(url: '$_url?to=elsewhere')), isFalse, reason: 'query');
    expect(await offered(_offer(url: '$_url#part')), isFalse, reason: 'fragment');
    expect(await offered(_offer(url: 'https://github.com/O/jovx-releases/releases/download/$file')), isFalse,
        reason: 'the path is case sensitive');
    expect(await offered(_offer(url: 'HTTPS://GitHub.COM/o/jovx-releases/releases/download/$file')), isTrue,
        reason: 'scheme and host are not case sensitive');
  });

  test('a pinned location that is not a full https prefix trusts nothing', () async {
    for (final unusable in [
      '',
      'https://github.com',
      'https://github.com/',
      'https://github.com/o/jovx-releases/releases/download',
      'http://github.com/o/jovx-releases/releases/download/',
      'https://user@github.com/o/jovx-releases/releases/download/',
      'https://github.com/o/jovx-releases/releases/download/?x=1',
      'not a url',
    ]) {
      prefix = unusable;
      expect(await offered(_offer()), isFalse, reason: 'prefix "$unusable"');
    }
    prefix = 'https://GITHUB.com/o/jovx-releases/releases/download/';
    expect(await offered(_offer()), isTrue, reason: 'the host of the prefix is not case sensitive either');
  });

  test('an ignored offer says why in debug output, without the link', () async {
    final printed = <String>[];
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) => printed.add(message ?? '');
    addTearDown(() => debugPrint = original);

    await offered(_offer(url: 'https://evil.example/secret/path/app.apk?token=abc'));
    await offered(_offer(sha: 'ABC'));
    await offered(_offer(build: 1788));
    await offered({'action': 'NONE', 'currentBuild': 1788, 'minSupportedBuild': 0});
    await offered(_offer());

    expect(printed.length, 3, reason: 'nothing for "no update" or for a good offer');
    expect(printed, everyElement(startsWith('[JOVX UPDATE] offer ignored: ')));
    expect(printed[0], contains('evil.example'));
    expect(printed[0], isNot(contains('secret')));
    expect(printed[0], isNot(contains('token')));
    expect(printed[1], contains('digest'));
    expect(printed[2], contains('1788'));
  });

  test('a failed check is a network failure', () async {
    api.respond = (_) => _json(503, {'code': 'SERVICE_UNAVAILABLE', 'status': 503});
    expect(await failureOf(repository().check), AppUpdateFailureKind.network);
  });

  test('an installed build that cannot be read is a failed check and asks nothing', () async {
    installedBuild = () async => int.parse('not-a-number');
    expect(await failureOf(repository().check), AppUpdateFailureKind.network);
    expect(api.requests, isEmpty);
  });

  test('earlier downloads are removed when there is nothing to install', () async {
    final path = await repository().download(update());
    expect(File(path).existsSync(), isTrue);

    await repository().check();
    expect(File(path).existsSync(), isTrue, reason: 'an offer keeps its download');

    api.respond = (_) => _json(200, {'action': 'NONE', 'currentBuild': 2001, 'minSupportedBuild': 0});
    await repository().check();
    expect(updates().existsSync(), isFalse);
  });

  test('download stores the verified file and reports progress', () async {
    final progress = <double>[];
    final path = await repository().download(update(), onProgress: progress.add);

    expect(await File(path).readAsBytes(), _apk);
    expect(path, endsWith('jovx-member-2001.apk'));
    expect(progress.last, 1.0);
    expect(files.requests.single.host, 'github.com');
    expect(files.requests.single.path, endsWith('/member-2001/app.apk'));
    expect(updates().listSync().length, 1, reason: 'no .part file is left next to it');
  });

  test('a file with the wrong digest or size is deleted and never returned', () async {
    final wrongDigest = update(sha: 'a' * 64);
    expect(await failureOf(() => repository().download(wrongDigest)), AppUpdateFailureKind.integrity);
    expect(await nothingStored(), isTrue);

    final wrongSize = update(size: _apk.length + 1);
    expect(await failureOf(() => repository().download(wrongSize)), AppUpdateFailureKind.integrity);
    expect(await nothingStored(), isTrue);
  });

  test('a download larger than announced is cancelled and rejected as too large', () async {
    var sent = 0;
    Stream<Uint8List> endless() async* {
      while (true) {
        sent++;
        yield _apk;
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
    }

    files.respond = (_) => ResponseBody(endless(), 200);
    expect(await failureOf(() => repository().download(update())), AppUpdateFailureKind.tooLarge);
    expect(await nothingStored(), isTrue);
    expect(sent, lessThan(50), reason: 'the stream is cut, not read to the end');
  });

  test('a download with no connection tries again, then says so and leaves no partial file', () async {
    files.respond = (o) => throw DioException.connectionError(requestOptions: o, reason: 'offline');
    expect(await failureOf(() => repository().download(update())), AppUpdateFailureKind.offline);
    expect(files.requests.length, 3, reason: 'three connections in a row brought nothing');
    expect(await nothingStored(), isTrue);
  });

  test('a dropped connection is picked up where it stopped, without the member doing anything', () async {
    files.respond = (o) => _resumable(o, sendAtMost: 1000);
    final progress = <double>[];

    final path = await repository().download(update(), onProgress: progress.add);

    expect(await File(path).readAsBytes(), _apk);
    expect(files.ranges, [null, 'bytes=1000-', 'bytes=2000-', 'bytes=3000-', 'bytes=4000-']);
    expect(progress, orderedEquals([...progress]..sort()), reason: 'the bar never goes back');
    expect(progress.last, 1.0);
    expect(updates().listSync().length, 1, reason: 'no .part file is left next to it');
  });

  test('a failed download keeps its bytes, and the next one continues after them', () async {
    attemptsWithoutProgress = 1;
    var online = true;
    files.respond = (o) {
      if (!online) throw DioException.connectionError(requestOptions: o, reason: 'offline');
      online = false;
      return _resumable(o, sendAtMost: 1500);
    };

    expect(await failureOf(() => repository().download(update())), AppUpdateFailureKind.offline);
    expect(partial().lengthSync(), 1500);

    // A new repository: the app was closed in between.
    files.respond = _resumable;
    final progress = <double>[];
    final path = await repository().download(update(), onProgress: progress.add);

    expect(files.ranges.last, 'bytes=1500-');
    expect(progress.first, greaterThan(0.36), reason: 'the bar starts after what was already here');
    expect(await File(path).readAsBytes(), _apk);
  });

  test('a host that does not continue files gets the whole file again', () async {
    await updates().create(recursive: true);
    partial().writeAsBytesSync(_apk.sublist(0, 700));

    final path = await repository().download(update());

    expect(files.ranges.single, 'bytes=700-');
    expect(await File(path).readAsBytes(), _apk, reason: 'a 200 answer is the file from its first byte');
  });

  test('a partial file the host cannot continue is dropped and the download starts over', () async {
    await updates().create(recursive: true);
    partial().writeAsBytesSync(_apk.sublist(0, 700));
    files.respond = (o) => o.headers['range'] == null
        ? _resumable(o)
        : throw DioException.badResponse(
            statusCode: 416,
            requestOptions: o,
            response: Response(requestOptions: o, statusCode: 416),
          );

    final path = await repository().download(update());

    expect(files.ranges, ['bytes=700-', null]);
    expect(await File(path).readAsBytes(), _apk);
  });

  test('bytes that are not the start of the file end as a damaged file, and nothing is kept', () async {
    await updates().create(recursive: true);
    partial().writeAsBytesSync(List<int>.filled(700, 7));
    files.respond = _resumable;

    expect(await failureOf(() => repository().download(update())), AppUpdateFailureKind.integrity);
    expect(await nothingStored(), isTrue);

    expect(await File(await repository().download(update())).readAsBytes(), _apk);
  });

  test('a download that keeps stalling is a timeout, and what arrived is kept', () async {
    files.respond = (_) {
      final stalled = StreamController<Uint8List>();
      addTearDown(stalled.close);
      stalled.add(Uint8List.fromList(_apk.sublist(0, 100)));
      return ResponseBody(stalled.stream, 200);
    };
    downloader = Dio(BaseOptions(receiveTimeout: const Duration(milliseconds: 100)));

    expect(await failureOf(() => repository().download(update())), AppUpdateFailureKind.timeout);
    expect(files.requests.length, 4, reason: 'the first connection brought bytes, the next three brought none');
    expect(partial().lengthSync(), 100);
  });

  test('a download stopped by the member is cancelled, not failed, and continues when asked again', () async {
    final stalled = StreamController<Uint8List>();
    addTearDown(stalled.close);
    stalled.add(Uint8List.fromList(_apk.sublist(0, 100)));
    files.respond = (_) => ResponseBody(stalled.stream, 200);
    final repo = repository();
    final progress = Completer<void>();

    final result = failureOf(() => repo.download(update(), onProgress: (_) {
          if (!progress.isCompleted) progress.complete();
        }));
    await progress.future;
    expect(partial().existsSync(), isTrue);
    repo.cancelDownload();

    expect(await result, AppUpdateFailureKind.cancelled);
    expect(files.requests.length, 1, reason: 'a stopped download does not connect again by itself');
    expect(partial().lengthSync(), 100);

    files.respond = _resumable;
    final path = await repo.download(update());
    expect(files.ranges.last, 'bytes=100-');
    expect(await File(path).readAsBytes(), _apk);
  });

  test('a download stopped while it waits to connect again ends at once', () async {
    files.respond = (o) => throw DioException.connectionError(requestOptions: o, reason: 'offline');
    final repo = ApiAppUpdateRepository(
      api: JovxApi(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = api),
      app: 'member',
      allowedUrlPrefix: prefix,
      installedBuild: () => installedBuild(),
      cacheDirectory: () async => cache,
      verifyApk: (path) => verifyApk(path),
      openInstaller: (_) async => true,
      downloader: Dio()..httpClientAdapter = files,
      retryDelay: const Duration(minutes: 5),
    );

    final result = failureOf(() => repo.download(update()));
    while (files.requests.isEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
    repo.cancelDownload();

    expect(await result.timeout(const Duration(seconds: 5)), AppUpdateFailureKind.cancelled);
  });

  test('cancel with no download running does nothing, and the next download works', () async {
    final repo = repository()..cancelDownload();
    expect(await repo.download(update()), endsWith('jovx-member-2001.apk'));
  });

  test('a failure says why when the error tells', () {
    final options = RequestOptions(path: _url);
    AppUpdateFailureKind kind(Object error) => ApiAppUpdateRepository.downloadFailureKind(error);
    expect(kind(DioException.connectionTimeout(requestOptions: options, timeout: Duration.zero)),
        AppUpdateFailureKind.timeout);
    expect(kind(DioException.receiveTimeout(requestOptions: options, timeout: Duration.zero)),
        AppUpdateFailureKind.timeout);
    expect(kind(DioException.connectionError(requestOptions: options, reason: 'x')), AppUpdateFailureKind.offline);
    expect(kind(const SocketException('x')), AppUpdateFailureKind.offline);
    expect(kind(const FileSystemException('x', 'p', OSError('No space left on device', 28))),
        AppUpdateFailureKind.storage);
    expect(kind(DioException(requestOptions: options, error: const FileSystemException('x', 'p', OSError('', 112)))),
        AppUpdateFailureKind.storage);
    expect(kind(const FileSystemException('x', 'p', OSError('denied', 13))), AppUpdateFailureKind.network);
    expect(
      kind(DioException.badResponse(
          statusCode: 404, requestOptions: options, response: Response(requestOptions: options, statusCode: 404))),
      AppUpdateFailureKind.network,
    );
  });

  test('an already verified download is reused and older builds are removed', () async {
    final first = await repository().download(update());
    await repository().download(update());
    expect(files.requests.length, 1, reason: 'the verified file is not downloaded twice');

    final stale = File('${cache.path}/app_update/jovx-member-1999.apk')..writeAsBytesSync([1, 2, 3]);
    final stalePartial = File('${cache.path}/app_update/jovx-member-1999.apk.part')..writeAsBytesSync([1, 2]);
    final leftover = File('$first.part')..writeAsBytesSync([4, 5, 6]);
    await File(first).writeAsBytes([9, 9, 9]); // damaged on disk
    final again = await repository().download(update());
    expect(await File(again).readAsBytes(), _apk, reason: 'a damaged file is replaced');
    expect(stale.existsSync(), isFalse);
    expect(stalePartial.existsSync(), isFalse, reason: 'an unfinished download of another build is of no use');
    expect(leftover.existsSync(), isFalse);
  });

  test('install opens the system installer and reports when it cannot', () async {
    await repository().install('/cache/app.apk');
    expect(opened, ['/cache/app.apk']);

    installerOpens = false;
    expect(await failureOf(() => repository().install('/cache/app.apk')), AppUpdateFailureKind.install);
  });

  test('a file that is not this app signed with its key is deleted and never opened', () async {
    final path = await repository().download(update());

    verifyApk = (_) async => false;
    expect(await failureOf(() => repository().install(path)), AppUpdateFailureKind.integrity);
    expect(opened, isEmpty);
    expect(File(path).existsSync(), isFalse);

    final again = await repository().download(update());
    verifyApk = (_) async => throw StateError('no native side');
    expect(await failureOf(() => repository().install(again)), AppUpdateFailureKind.integrity);
    expect(opened, isEmpty);
    expect(File(again).existsSync(), isFalse);
  });

  test('a signature check that never answers is a failed check', () async {
    final path = await repository().download(update());
    final never = Completer<bool>();
    verifyApk = (_) => never.future;
    verifyTimeout = const Duration(milliseconds: 50);

    expect(await failureOf(() => repository().install(path)), AppUpdateFailureKind.integrity);
    expect(opened, isEmpty);
    expect(File(path).existsSync(), isFalse);
  });

  test('a file given to the installer is not removed by a later check', () async {
    final shared = repository();
    final path = await shared.download(update());
    await shared.install(path);

    api.respond = (_) => _json(200, {'action': 'NONE', 'currentBuild': 2001, 'minSupportedBuild': 0});
    expect((await shared.check()).available, isFalse);
    expect(File(path).existsSync(), isTrue, reason: 'the system installer may still be reading it');
  });
}
