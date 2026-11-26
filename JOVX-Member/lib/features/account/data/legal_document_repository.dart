import 'package:dio/dio.dart' show DioException;
import 'package:jovx_api_client/jovx_api_client.dart' as spring;

import '../../../core/network/api_providers.dart';

abstract interface class LegalDocumentRepository {
  /// The published text of `privacy` or `terms`, or null when it cannot be read now.
  Future<String?> read(String key);
}

/// [LegalDocumentRepository] on the public Spring API; no session is needed.
final class ApiLegalDocumentRepository implements LegalDocumentRepository {
  ApiLegalDocumentRepository({spring.JovxApi? api, this.timeout = const Duration(seconds: 8)}) : _api = api;

  final spring.JovxApi? _api;

  /// How long the reader waits before the bundled copy is shown instead.
  final Duration timeout;

  @override
  Future<String?> read(String key) async {
    try {
      final spring.JovxApi client = _api ?? appContainer.read(jovxApiProvider);
      final document = await client.legalDocumentController.readLegalDocument(key: key, locale: 'ar').timeout(timeout);
      return document.body.trim().isEmpty ? null : document.body;
    } on DioException {
      return null;
    } on Exception {
      // Timed out, or an answer this build cannot read.
      return null;
    }
  }
}
