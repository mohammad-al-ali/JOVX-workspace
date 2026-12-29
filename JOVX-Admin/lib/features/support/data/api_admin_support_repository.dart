import 'dart:math';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/support.dart';

/// [AdminSupportRepository] on the Spring API (`/api/v1/admin/support/tickets`).
final class ApiAdminSupportRepository implements AdminSupportRepository {
  ApiAdminSupportRepository({required JovxApi api, String Function()? newRequestId})
    : _client = api.adminSupportController,
      _newRequestId = newRequestId ?? _randomUuid;

  final AdminSupportControllerClient _client;
  final String Function() _newRequestId;

  /// A reply whose outcome is unknown keeps its request id, so sending it again cannot post it twice.
  final _pendingReplies = <String, String>{};

  /// The most messages the server returns at once.
  static const _page = 100;

  @override
  Future<List<SupportTicketSummary>> listTickets({SupportTicketStatus? status, int limit = 100, int offset = 0}) =>
      _call(
        () async => [
          for (final view in await _client.listMemberSupportTickets(status: status?.wire, limit: limit, offset: offset))
            _summary(view),
        ],
      );

  @override
  Future<SupportConversation> readTicket(String id) => _call(() async {
    final view = await _client.readMemberSupportTicket(id: id, limit: _page);
    return SupportConversation(
      ticket: _ticket(view.ticket),
      messages: [for (final message in view.messages) _message(message)],
      hasMore: view.hasMore,
    );
  });

  @override
  Future<SupportTicket> reply(String id, String body) async {
    final text = body.trim();
    final key = '$id\u0000$text';
    final requestId = _pendingReplies.putIfAbsent(key, _newRequestId);
    try {
      final posted = await _call(
        () => _client.answerSupportTicket(
          id: id,
          body: ReplyRequest(requestId: requestId, body: text),
        ),
      );
      _pendingReplies.remove(key);
      return _ticket(posted.ticket);
    } on SupportFailure catch (failure) {
      // A refusal is final; only a lost answer is worth repeating with the same id.
      if (failure.kind != SupportFailureKind.network && failure.kind != SupportFailureKind.unknown) {
        _pendingReplies.remove(key);
      }
      rethrow;
    }
  }

  @override
  Future<void> markRead(String id, {String? upToMessageId}) =>
      _call(() => _client.markMemberSupportTicketRead(id: id, upToMessageId: upToMessageId));

  @override
  Future<SupportTicket> close(String id) => _call(() async => _ticket(await _client.closeMemberSupportTicket(id: id)));

  @override
  Future<SupportTicket> reopen(String id) =>
      _call(() async => _ticket(await _client.reopenMemberSupportTicket(id: id)));

  /// Runs one API call; whatever goes wrong leaves as a [SupportFailure].
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      final failure = ApiFailure.from(error);
      throw SupportFailure.fromCode(failure.code, status: failure.status);
    } on SupportFailure {
      rethrow;
    } on Object {
      // An answer that is not the contract's shape.
      throw const SupportFailure(SupportFailureKind.unknown);
    }
  }

  static SupportTicketSummary _summary(AdminSupportTicketSummaryView view) => SupportTicketSummary(
    id: view.id,
    subject: view.subject,
    status: SupportTicketStatus.fromWire(view.status.toJson()),
    createdAt: view.createdAt.toLocal(),
    lastMessageAt: view.lastMessageAt.toLocal(),
    unreadCount: view.unreadCount,
    member: SupportMember(
      id: view.memberId,
      number: _text(view.memberNumber),
      name: _text(view.memberName),
      phone: _text(view.memberPhone),
      partner: view.customerType.toJson() == 'PARTNER',
    ),
  );

  static SupportTicket _ticket(AdminSupportTicketView view) => SupportTicket(
    id: view.id,
    subject: view.subject,
    status: SupportTicketStatus.fromWire(view.status.toJson()),
    createdAt: view.createdAt.toLocal(),
    lastMessageAt: view.lastMessageAt.toLocal(),
    closedAt: view.closedAt?.toLocal(),
    member: SupportMember(
      id: view.memberId,
      number: _text(view.memberNumber),
      name: _text(view.memberName),
      phone: _text(view.memberPhone),
      partner: view.customerType.toJson() == 'PARTNER',
    ),
  );

  static SupportMessage _message(SupportMessageView view) => SupportMessage(
    id: view.id,
    // Anything not plainly the member's is shown on the support side.
    fromSupport: view.senderType.toJson() != 'MEMBER',
    body: view.body,
    createdAt: view.createdAt.toLocal(),
  );

  static String? _text(String? value) => value == null || value.trim().isEmpty ? null : value;
}

/// A random (version 4) UUID.
String _randomUuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}
