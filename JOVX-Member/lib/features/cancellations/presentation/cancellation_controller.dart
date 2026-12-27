import 'package:flutter/foundation.dart';

import '../../../core/localization/jovx_cancellation_strings.dart';
import '../../../core/network/jovx_api.dart' show JovxApiException;
import '../domain/cancellation_repository.dart';

/// The Arabic sentence for what the server (or the network) answered.
String cancellationErrorText(Object error) =>
    (error is JovxApiException ? JovxCancellationStrings.errors[error.code] : null) ??
    JovxCancellationStrings.unknownError;

/// The requests waiting for the member, and the answer being sent.
class CancellationController extends ChangeNotifier {
  CancellationController({required this.repository});

  final CancellationRepository repository;

  List<PendingCancellation> items = const [];
  String? error;
  bool busy = false;
  bool _disposed = false;

  Future<void> load() async {
    error = null;
    try {
      items = await repository.pending();
    } catch (e) {
      error = cancellationErrorText(e);
    }
    _notify();
  }

  /// True when the server recorded the answer.
  Future<bool> answer(PendingCancellation item, {required bool accept}) async {
    if (busy) return false;
    busy = true;
    error = null;
    _notify();
    var recorded = false;
    try {
      await (accept ? repository.accept(item.id) : repository.reject(item.id));
      items = [for (final other in items) if (other.id != item.id) other];
      recorded = true;
    } catch (e) {
      final message = cancellationErrorText(e);
      await load();
      error = message;
    }
    busy = false;
    _notify();
    return recorded;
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
