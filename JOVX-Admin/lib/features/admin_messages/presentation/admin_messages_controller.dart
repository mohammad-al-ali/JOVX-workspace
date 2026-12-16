import 'package:flutter/foundation.dart';

import '../domain/admin_messages.dart';

/// Sending an administration message and listing the ones already sent.
class AdminMessagesController extends ChangeNotifier {
  AdminMessagesController(this.repository);

  final AdminMessagesRepository repository;

  MessageAudience audience = MessageAudience.members;
  List<SentMessage> history = const [];
  bool loadingHistory = false;
  bool busy = false;
  AdminMessagesFailure? historyFailure;
  bool _disposed = false;
  int _revision = 0;

  void chooseAudience(MessageAudience next) {
    if (next == audience || busy) return;
    audience = next;
    _notify();
  }

  Future<void> loadHistory() async {
    final revision = ++_revision;
    loadingHistory = true;
    historyFailure = null;
    _notify();
    try {
      final rows = await repository.history();
      if (revision != _revision) return;
      history = rows;
    } on AdminMessagesException catch (error) {
      if (revision != _revision) return;
      historyFailure = error.reason;
    } catch (_) {
      if (revision != _revision) return;
      historyFailure = AdminMessagesFailure.unknown;
    } finally {
      if (revision == _revision) {
        loadingHistory = false;
        _notify();
      }
    }
  }

  /// How many a message to the chosen audience would reach, for the
  /// confirmation. Throws [AdminMessagesException].
  Future<int> audienceSize() async {
    _setBusy(true);
    try {
      return await repository.audienceSize(audience);
    } on AdminMessagesException {
      rethrow;
    } catch (_) {
      throw const AdminMessagesException(AdminMessagesFailure.unknown);
    } finally {
      _setBusy(false);
    }
  }

  /// Sends to the chosen audience and refreshes the history. Returns how many
  /// it reached. Throws [AdminMessagesException]; the same call may be repeated
  /// after a lost answer.
  Future<int> send({required String title, required String body}) async {
    if (busy) throw const AdminMessagesException(AdminMessagesFailure.unknown);
    _setBusy(true);
    final int reached;
    try {
      reached = await repository.send(
        audience: audience,
        title: title,
        body: body,
      );
    } on AdminMessagesException {
      rethrow;
    } catch (_) {
      throw const AdminMessagesException(AdminMessagesFailure.unknown);
    } finally {
      _setBusy(false);
    }
    await loadHistory();
    return reached;
  }

  void _setBusy(bool value) {
    busy = value;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
