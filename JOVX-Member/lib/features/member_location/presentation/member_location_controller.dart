import 'package:flutter/foundation.dart';

import '../../../core/location/jovx_location.dart';
import '../data/device_member_place.dart';
import '../domain/member_place.dart';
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

/// State of the "my location" page. Failures are thrown to the caller, which words them.
class MemberLocationController extends ChangeNotifier {
  MemberLocationController({
    required this.repository,
    this.readPosition = readPhonePosition,
    MemberPlaceStore? places,
    this.names = const DevicePlaceNameResolver(),
  }) : places = places ?? SecureMemberPlaceStore();

  final MemberLocationRepository repository;
  final PositionReader readPosition;
  final MemberPlaceStore places;
  final PlaceNameResolver names;

  /// How long saving waits for area names before showing the map without them.
  static const _namesTimeout = Duration(seconds: 6);

  SavedLocation? saved;

  /// The phone's details of [saved]; null when this phone does not have them.
  MemberPlace? place;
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
      final details = await _detailsOf(current);
      if (writes != _writes) return;
      saved = current;
      place = details;
      loadFailed = false;
    } catch (_) {
      if (writes == _writes) loadFailed = true;
    } finally {
      loading = false;
      _notify();
    }
  }

  /// Call only after the member has agreed to share the position.
  Future<void> shareCurrentPosition() => _write(() async {
        final position = await readPosition();
        saved = await repository.save(position);
        place = await _remember(position, saved);
      });

  Future<void> deleteSaved() => _write(() async {
        await repository.delete();
        saved = null;
        place = null;
        await _forget();
      });

  /// The phone's record for [current], dropping one the server no longer backs.
  Future<MemberPlace?> _detailsOf(SavedLocation? current) async {
    if (current == null) {
      await _forget();
      return null;
    }
    try {
      final stored = await places.read();
      return stored != null && stored.describes(current.savedAt) ? stored : null;
    } catch (_) {
      // Only the map and the names are lost.
      return null;
    }
  }

  Future<MemberPlace?> _remember(CapturedPosition position, SavedLocation? result) async {
    if (result == null) return null;
    var areas = const PlaceNames();
    try {
      areas = await names.resolve(position.latitude, position.longitude).timeout(_namesTimeout);
    } catch (_) {
      // No geocoder or no network: the map is still shown.
    }
    final details = MemberPlace(
      latitude: position.latitude,
      longitude: position.longitude,
      names: areas,
      savedAt: result.savedAt,
    );
    try {
      await places.write(details);
    } catch (_) {
      // Shown now, gone after a restart.
    }
    return details;
  }

  Future<void> _forget() async {
    try {
      await places.clear();
    } catch (_) {
      // The record names its owner and is ignored unless it matches the server.
    }
  }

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
