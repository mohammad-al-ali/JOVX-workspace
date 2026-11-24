import 'dart:async';
import 'package:flutter/widgets.dart';
import 'partner_push_signal.dart';

/// Polls only visible foreground screens; never queues overlapping requests.
class PartnerAutoRefresh with WidgetsBindingObserver {
  final Future<void> Function() refresh;
  final bool Function() active;
  Timer? _timer;
  bool _running = false;
  bool _disposed = false;
  PartnerAutoRefresh({required this.refresh, required this.active}) {
    WidgetsBinding.instance.addObserver(this);
    PartnerPushSignal.revision.addListener(_signal);
    _schedule();
  }
  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _signal());
  }
  void _signal() { unawaited(update()); }
  Future<void> update() async {
    final state = WidgetsBinding.instance.lifecycleState;
    if (_disposed || _running || !active() ||
        (state != null && state != AppLifecycleState.resumed)) return;
    _running = true;
    try { await refresh(); } catch (_) {
      // Screen retains its last snapshot and exposes its normal retry state.
    } finally { _running = false; }
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) { _schedule(); _signal(); }
    else { _timer?.cancel(); }
  }
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    PartnerPushSignal.revision.removeListener(_signal);
    WidgetsBinding.instance.removeObserver(this);
  }
}
