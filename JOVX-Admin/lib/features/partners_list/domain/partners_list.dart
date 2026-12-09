/// A partner's state as the server reports it.
enum PartnerStatus {
  pending('PENDING'),
  active('ACTIVE'),
  suspended('SUSPENDED'),
  terminated('TERMINATED'),
  unknown('');

  const PartnerStatus(this.wire);
  final String wire;

  static PartnerStatus parse(String? value) => values.firstWhere(
    (s) => s != unknown && s.wire == value,
    orElse: () => unknown,
  );
}

/// One row of the administration partners list.
class ListedPartner {
  final String id;

  /// The store's name when it has one, else the owner's name.
  final String name;
  final String ownerName;
  final String phone;
  final PartnerStatus status;
  final num? discountPercent;
  final int storeCount;
  final String tier;

  const ListedPartner({
    required this.id,
    required this.name,
    this.ownerName = '',
    this.phone = '',
    required this.status,
    this.discountPercent,
    this.storeCount = 0,
    this.tier = '',
  });

  ListedPartner withStatus(PartnerStatus next) => ListedPartner(
    id: id,
    name: name,
    ownerName: ownerName,
    phone: phone,
    status: next,
    discountPercent: discountPercent,
    storeCount: storeCount,
    tier: tier,
  );
}

class PartnersPage {
  final List<ListedPartner> items;
  final bool hasMore;
  const PartnersPage(this.items, {this.hasMore = false});
}

enum PartnersListFailure { sessionEnded, forbidden, network, unknown }

class PartnersListException implements Exception {
  final PartnersListFailure reason;
  const PartnersListException(this.reason);
}

abstract interface class PartnersListRepository {
  /// One page, [offset] rows in, filtered on the server by search text and status.
  Future<PartnersPage> page({
    String query = '',
    PartnerStatus? status,
    int offset = 0,
    int limit = 25,
  });
}
