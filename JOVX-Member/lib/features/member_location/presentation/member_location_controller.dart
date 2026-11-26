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
  bool _disposed = false;
  int _writes = 0;

  /// Shows what the server holds. A failure leaves the card inviting the member to save.
  Future<void> load() async {
    final writes = _writes;
    try {
      final current = await repository.read();
      // A save or delete made meanwhile is newer than this answer.
      if (writes != _writes) return;
      saved = current;
      _notify();
    } on Exception {
      // Nothing to show; saving still works and reports its own failure.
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
    _writes++;
    _notify();
    try {
      await action();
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
