import 'package:flutter/foundation.dart';

import '../../../core/location/jovx_location.dart';
import '../domain/member_location_repository.dart';

typedef PositionReader = Future<CapturedPosition> Function();

/// Reads the phone's position, using the app's shared permission and accuracy checks.
Future<CapturedPosition> readPhonePosition() async {
  final position = await locateJovx();
  return CapturedPosition(
    latitude: position.latitude,
    longitude: position.longitude,
    accuracyMeters: position.accuracy,
    capturedAt: position.timestamp,
  );
}

/// State of the "my location" card. Failures are thrown to the caller, which words them.
class MemberLocationController extends ChangeNotifier {
  MemberLocationController({required this.repository, this.readPosition = readPhonePosition});

  final MemberLocationRepository repository;
  final PositionReader readPosition;

  SavedLocation? saved;
  bool busy = false;
  bool loading = false;

  /// The server could not say whether a position is saved.
  bool loadFailed = false;
  bool _disposed = false;
  int _writes = 0;

  /// Shows what the server holds.
  Future<void> load() async {
    if (loading) return;
    final writes = _writes;
    loading = true;
    _notify();
    try {
      final current = await repository.read();
      // A save or delete made meanwhile is newer than this answer.
      if (writes != _writes) return;
      saved = current;
      loadFailed = false;
    } catch (_) {
      if (writes == _writes) loadFailed = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Call only after the member has agreed to share the position.
  Future<void> shareCurrentPosition() => _write(() async => saved = await repository.save(await readPosition()));

  Future<void> deleteSaved() => _write(() async {
        await repository.delete();
        saved = null;
      });

  Future<void> _write(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    _notify();
    try {
      await action();
      _writes++;
      loadFailed = false;
    } finally {
      busy = false;
      _notify();
    }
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
