/// The partners the signed-in account marked as favourites, kept by the
/// server: each account has its own list, the heart is on the partner as a
/// whole (all its stores) and there is no maximum.
///
/// Ids are the partners' ids on the Spring API, never legacy catalog ids.
abstract interface class PartnerFavouritesRepository {
  /// Every partner the signed-in account marked.
  Future<Set<String>> ids();

  /// Marks [partnerId] as a favourite, or removes the mark. Sending the same
  /// again changes nothing on the server, so a retry is safe.
  Future<void> set(String partnerId, {required bool favourite});
}
