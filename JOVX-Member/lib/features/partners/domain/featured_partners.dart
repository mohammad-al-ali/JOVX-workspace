import 'partner_directory.dart';

/// One card of the Home "featured partners" strip: a gold, silver or bronze
/// partner with its first store, as the server orders them.
class FeaturedPartner {
  final DirectoryStore store;

  /// How many stores the partner has (in the chosen city, or in all).
  final int storeCount;

  const FeaturedPartner({required this.store, this.storeCount = 1});
}

abstract interface class FeaturedPartnersRepository {
  /// Up to [limit] featured partners in display order (gold, then silver, then
  /// bronze, with the server's daily turns). Empty when there are none, or the
  /// server does not know the route yet.
  Future<List<FeaturedPartner>> featured({int limit});
}
