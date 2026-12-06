import 'package:flutter/foundation.dart';

/// A position, as the phone reported it.
typedef NearbyPosition = ({double latitude, double longitude});

/// Home's "nearby partners" card: one tap takes a fresh position (the system
/// asks for the permission the first time), keeps it for this run only, and
/// opens the partners page sorted by distance.
class HomeNearbyPartnersController extends ChangeNotifier {
  /// Takes the phone's position; throws when it cannot (no permission, GPS
  /// off, no signal).
  final Future<NearbyPosition> Function() locate;

  /// Keeps the position for this run of the app (not on the device).
  final Future<void> Function(NearbyPosition position) useLocation;

  /// Whether a position is known already (for "view all").
  final bool Function() hasLocation;

  /// Opens the partners page sorted by nearest.
  final VoidCallback openNearest;

  HomeNearbyPartnersController({
    required this.locate,
    required this.useLocation,
    required this.hasLocation,
    required this.openNearest,
  });

  bool locating = false;
  bool _disposed = false;

  /// The card's tap: always a fresh position. Returns the failure, if any,
  /// for the screen to explain; null when the page opened.
  Future<Object?> showNearest() async {
    if (locating) return null;
    locating = true;
    _notify();
    try {
      final position = await locate();
      if (_disposed) return null;
      await useLocation(position);
      if (_disposed) return null;
      openNearest();
      return null;
    } catch (error) {
      return error;
    } finally {
      locating = false;
      _notify();
    }
  }

  /// "View all": straight to the page when a position is known, otherwise
  /// the same as the card's tap.
  Future<Object?> seeAll() async {
    if (hasLocation()) {
      openNearest();
      return null;
    }
    return showNearest();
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
