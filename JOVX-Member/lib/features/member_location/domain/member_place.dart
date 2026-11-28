/// Area names for a position, as the phone's geocoder words them. Either part
/// may be missing.
final class PlaceNames {
  const PlaceNames({this.governorate = '', this.district = ''});

  final String governorate;
  final String district;

  /// "governorate · district", skipping what is unknown or repeated.
  String get label => {governorate.trim(), district.trim()}.where((part) => part.isNotEmpty).join(' · ');
}

/// What this phone remembers about the position it saved, to draw it for the
/// member. The server never returns coordinates, so this exists only here.
/// Deliberately without a `toString`, so coordinates cannot end up in a log.
final class MemberPlace {
  const MemberPlace({
    required this.latitude,
    required this.longitude,
    required this.names,
    required this.savedAt,
  });

  final double latitude;
  final double longitude;
  final PlaceNames names;

  /// The server's save time of the position these details belong to.
  final DateTime savedAt;

  /// Whether these details describe the position the server holds now; another
  /// phone may have saved a newer one.
  bool describes(DateTime serverSavedAt) => savedAt.difference(serverSavedAt).abs() < const Duration(seconds: 1);
}

/// Keeps the signed-in member's [MemberPlace] on the phone.
abstract interface class MemberPlaceStore {
  Future<MemberPlace?> read();

  Future<void> write(MemberPlace place);

  Future<void> clear();
}

abstract interface class PlaceNameResolver {
  Future<PlaceNames> resolve(double latitude, double longitude);
}
