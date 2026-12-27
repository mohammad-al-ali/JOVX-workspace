/// Who an administration message goes to. The server fixes the group: every
/// member with a current membership, or every active partner.
enum MessageAudience {
  members('MEMBERS'),
  partners('PARTNERS');

  const MessageAudience(this.wire);
  final String wire;

  static MessageAudience? parse(String? value) {
    for (final audience in values) {
      if (audience.wire == value) return audience;
    }
    return null;
  }
}

/// One message that was sent, as the history lists it.
class SentMessage {
  final String id;
  final MessageAudience? audience;
  final String title;
  final String body;

  /// Those the notification was raised for (not those who switched it off).
  final int recipients;
  final DateTime? sentAt;

  const SentMessage({
    required this.id,
    required this.audience,
    required this.title,
    required this.body,
    required this.recipients,
    this.sentAt,
  });
}

enum AdminMessagesFailure { sessionEnded, forbidden, invalid, network, unknown }

class AdminMessagesException implements Exception {
  final AdminMessagesFailure reason;
  const AdminMessagesException(this.reason);
}

abstract interface class AdminMessagesRepository {
  /// How many accounts a message to [audience] would be raised for now.
  Future<int> audienceSize(MessageAudience audience);

  /// Sends once: the same text to the same audience, repeated after a lost
  /// answer, is not sent twice. Returns how many it reached. With [partnerId]
  /// (partners only) it goes to that one partner.
  Future<int> send({
    required MessageAudience audience,
    required String title,
    required String body,
    String? partnerId,
  });

  /// The latest messages, newest first.
  Future<List<SentMessage>> history();
}
