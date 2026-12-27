import 'dart:math';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/admin_messages.dart';

/// [AdminMessagesRepository] on `/api/v1/admin/messages`.
final class ApiAdminMessagesRepository implements AdminMessagesRepository {
  ApiAdminMessagesRepository(JovxApi api, {String Function()? newRequestId})
    : _client = api.notificationController,
      _newRequestId = newRequestId ?? _randomUuid;

  final NotificationControllerClient _client;
  final String Function() _newRequestId;

  /// A message whose outcome is unknown keeps its request id, so sending it
  /// again cannot deliver it twice.
  final _pending = <String, String>{};

  @override
  Future<int> audienceSize(MessageAudience audience) => _call(() async {
    final size = await _client.audienceSize(
      audience: switch (audience) {
        MessageAudience.members => AudienceSizeAudience2.members,
        MessageAudience.partners => AudienceSizeAudience2.partners,
      },
    );
    return size.accounts ?? 0;
  });

  @override
  Future<int> send({
    required MessageAudience audience,
    required String title,
    required String body,
    String? partnerId,
  }) async {
    final text = (title: title.trim(), body: body.trim());
    final key = '${audience.wire}\u0000${partnerId ?? ''}\u0000${text.title}\u0000${text.body}';
    final requestId = _pending.putIfAbsent(key, _newRequestId);
    try {
      final result = await _call(
        () => _client.sendMessage(
          body: AudienceMessageRequest(
            requestId: requestId,
            audience: switch (audience) {
              MessageAudience.members => AudienceMessageRequestAudience.members,
              MessageAudience.partners =>
                AudienceMessageRequestAudience.partners,
            },
            partnerId: partnerId,
            title: text.title,
            body: text.body,
          ),
        ),
      );
      _pending.remove(key);
      return result.recipients ?? 0;
    } on AdminMessagesException catch (error) {
      // A refusal is final; only a lost answer is worth repeating with the same id.
      if (error.reason != AdminMessagesFailure.network &&
          error.reason != AdminMessagesFailure.unknown) {
        _pending.remove(key);
      }
      rethrow;
    }
  }

  @override
  Future<List<SentMessage>> history() => _call(() async {
    final rows = await _client.messageHistory();
    return [
      for (final row in rows)
        if ((row.id ?? '').isNotEmpty)
          SentMessage(
            id: row.id!,
            audience: MessageAudience.parse(row.audience?.toJson()),
            title: row.title ?? '',
            body: row.body ?? '',
            recipients: row.recipients ?? 0,
            sentAt: row.createdAt?.toLocal(),
          ),
    ];
  });

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw AdminMessagesException(switch (failure) {
        _ when failure.isNetwork => AdminMessagesFailure.network,
        _ when failure.isUnauthenticated => AdminMessagesFailure.sessionEnded,
        _ when failure.isForbidden => AdminMessagesFailure.forbidden,
        _ when failure.status == 400 => AdminMessagesFailure.invalid,
        _ => AdminMessagesFailure.unknown,
      });
    } on AdminMessagesException {
      rethrow;
    } on Object {
      // An answer that is not the contract's shape.
      throw const AdminMessagesException(AdminMessagesFailure.unknown);
    }
  }
}

String _randomUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
