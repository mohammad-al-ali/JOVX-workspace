/// When the member's position was last saved. The server never returns the
/// coordinates, so the app has none to show or keep.
final class SavedLocation {
  const SavedLocation({required this.savedAt, required this.accuracyMeters});

  final DateTime savedAt;
  final int accuracyMeters;
}

/// A position read from the phone, waiting to be saved. Deliberately without a
/// `toString`, so coordinates cannot end up in a log by accident.
final class CapturedPosition {
  const CapturedPosition({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final DateTime capturedAt;
}

abstract interface class MemberLocationRepository {
  /// The saved position's times, or null when the member shares none.
  Future<SavedLocation?> read();

  /// Saves [position]. Call only after the member has agreed to share it.
  Future<SavedLocation?> save(CapturedPosition position);

  /// Deletes the saved position, which withdraws the consent.
  Future<void> delete();
}
