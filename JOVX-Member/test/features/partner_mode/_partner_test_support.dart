import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';

/// Refresh tokens in the shape the Spring API issues (`r1.` + 43 base64url characters).
String springRefresh(String tag) => 'r1.${tag.padRight(43, 'A')}';

/// A partner slot that lives in memory.
class PartnerSessions extends SessionStore {
  StoredSession? stored;
  int generation = 0;
  int clears = 0;

  @override
  StoredSession? get currentPartner => stored;
  @override
  int get partnerGeneration => generation;
  @override
  Future<StoredSession?> readPartner() async => stored;
  @override
  Future<void> writePartner(StoredSession session, {int? expectedGeneration}) async {
    if (expectedGeneration != null && expectedGeneration != generation) return;
    stored = session;
  }

  @override
  Future<void> clearPartner() async {
    stored = null;
    generation++;
    clears++;
  }
}

class FakeServer implements HttpClientAdapter {
  FakeServer(this.respond);
  ResponseBody Function(RequestOptions) respond;
  final calls = <String>[];
  final bodies = <Object?>[];
  final authorization = <String?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add('${options.method} ${options.path}');
    bodies.add(options.data is String ? jsonDecode(options.data as String) : options.data);
    authorization.add(options.headers['Authorization'] as String?);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(int status, Object body, {Map<String, List<String>>? headers}) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        ...?headers,
      },
    );
