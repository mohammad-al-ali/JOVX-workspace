/// Serializes refreshes, merging a burst into one follow-up read.
/// A request arriving during a read still receives data fetched after it.
class CoalescedRefresh {
  Future<void>? _pending;
  bool _again = false;

  Future<void> run(Future<void> Function() action) {
    final pending = _pending;
    if (pending != null) {
      _again = true;
      return pending;
    }
    final task = _drain(action).whenComplete(() => _pending = null);
    _pending = task;
    return task;
  }

  Future<void> _drain(Future<void> Function() action) async {
    do {
      _again = false;
      await action();
    } while (_again);
  }
}
