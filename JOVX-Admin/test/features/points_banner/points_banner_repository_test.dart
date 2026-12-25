import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/points_banner/data/api_points_banner_repository.dart';
import 'package:jovx_admin_flutter/features/points_banner/domain/points_banner.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

class _Server implements HttpClientAdapter {
  _Server(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _NoTokens implements TokenStore {
  @override
  Future<AuthTokens?> read() async => null;
  @override
  Future<void> write(AuthTokens tokens) async {}
  @override
  Future<void> clear() async {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: ['application/json'],
  },
);

Map<String, Object?> _view({
  String title = 'عرض',
  String text = 'نص',
  String? image,
  bool enabled = true,
  bool visible = true,
  String? audience,
}) => {
  'title': title,
  'text': text,
  'imageUrl': ?image,
  'enabled': enabled,
  'audience': ?audience,
  'visible': visible,
  'updatedAt': '2026-12-20T10:00:00Z',
  'updatedBy': 'Sara',
};

void main() {
  late _Server server;
  late ApiPointsBannerRepository repository;

  void serve(ResponseBody Function(RequestOptions) respond) {
    server = _Server(respond);
    final dio = createJovxDio(baseUrl: 'http://test', tokens: _NoTokens())
      ..httpClientAdapter = server;
    repository = ApiPointsBannerRepository(
      JovxApi(dio),
      baseUrl: 'http://api',
    );
  }

  test('reads the banner and completes the picture address', () async {
    serve((_) => _json(200, _view(image: '/public/images/banner/1.jpg')));
    final banner = await repository.read();
    expect(server.requests.single.method, 'GET');
    expect(server.requests.single.path, '/api/v1/admin/points-banner');
    expect(banner.imageUrl, 'http://api/public/images/banner/1.jpg');
    expect(banner.visible, isTrue);
    expect(banner.updatedBy, 'Sara');
  });

  test('a banner without a picture has no address', () async {
    serve((_) => _json(200, _view()));
    expect((await repository.read()).hasImage, isFalse);
  });

  test('save sends the trimmed title, text and switch', () async {
    serve((_) => _json(200, _view(title: 'a', text: 'b')));
    await repository.save(title: ' a ', text: ' b ', enabled: true);
    final request = server.requests.single;
    expect(request.method, 'PUT');
    expect(request.data is String ? jsonDecode(request.data as String) : request.data, {
      'title': 'a',
      'text': 'b',
      'enabled': true,
    });
  });

  test('reads and sends who sees the banner', () async {
    const wire = {
      PointsBannerAudience.everyone: 'ALL',
      PointsBannerAudience.holder: 'HOLDER',
      PointsBannerAudience.family: 'FAMILY',
    };
    for (final MapEntry(key: audience, value: name) in wire.entries) {
      serve((_) => _json(200, _view(audience: name)));
      final saved = await repository.save(
        title: 'a',
        text: 'b',
        enabled: true,
        audience: audience,
      );
      expect(saved.audience, audience);
      final data = server.requests.single.data;
      expect(
        (data is String ? jsonDecode(data) : data) as Map,
        containsPair('audience', name),
      );
    }
  });

  test('an older server says nothing about the audience', () async {
    serve((_) => _json(200, _view()));
    expect((await repository.read()).audience, isNull);
  });

  test('uploads the picture as multipart file and removes it', () async {
    serve((_) => _json(200, _view()));
    final dir = Directory.systemTemp.createTempSync('banner');
    final file = File('${dir.path}/pic.png')..writeAsBytesSync([1, 2, 3]);
    await repository.uploadImage(file.path);
    final upload = server.requests.single;
    expect(upload.method, 'PUT');
    expect(upload.path, '/api/v1/admin/points-banner/image');
    final form = upload.data as FormData;
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.contentType?.mimeType, 'image/png');
    await repository.removeImage();
    expect(server.requests.last.method, 'DELETE');
    expect(server.requests.last.path, '/api/v1/admin/points-banner/image');
    // Windows may still hold the uploaded file; the system clears its temporary folder.
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException catch (_) {}
  });

  Future<PointsBannerFailure> refusal(int status, String code) async {
    serve(
      (_) => _json(status, {
        'code': code,
        'message': 'x',
        'status': status,
      }),
    );
    try {
      await repository.save(title: 'a', text: 'b', enabled: true);
    } on PointsBannerException catch (error) {
      return error.reason;
    }
    fail('expected a refusal');
  }

  test('maps the server refusals', () async {
    expect(
      await refusal(400, 'INVALID_POINTS_BANNER_TITLE'),
      PointsBannerFailure.invalidTitle,
    );
    expect(
      await refusal(400, 'INVALID_POINTS_BANNER_TEXT'),
      PointsBannerFailure.invalidText,
    );
    expect(
      await refusal(400, 'INVALID_POINTS_BANNER'),
      PointsBannerFailure.invalidBanner,
    );
    expect(
      await refusal(400, 'IMAGE_TOO_LARGE'),
      PointsBannerFailure.imageTooLarge,
    );
    expect(
      await refusal(400, 'IMAGE_TYPE_NOT_ALLOWED'),
      PointsBannerFailure.imageType,
    );
    expect(
      await refusal(409, 'IMAGE_UPLOAD_IN_PROGRESS'),
      PointsBannerFailure.imageBusy,
    );
    expect(
      await refusal(502, 'IMAGE_STORAGE_FAILED'),
      PointsBannerFailure.imageStorage,
    );
    expect(await refusal(403, 'FORBIDDEN'), PointsBannerFailure.forbidden);
    expect(await refusal(413, 'X'), PointsBannerFailure.imageTooLarge);
    expect(await refusal(500, 'BOOM'), PointsBannerFailure.unknown);
  });

  test('an unreachable server is a network refusal', () async {
    serve(
      (options) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      ),
    );
    await expectLater(
      repository.read(),
      throwsA(
        isA<PointsBannerException>().having(
          (e) => e.reason,
          'reason',
          PointsBannerFailure.network,
        ),
      ),
    );
  });
}
