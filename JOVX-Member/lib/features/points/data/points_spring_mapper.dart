import 'package:jovx_api_client/jovx_api_client.dart' as spring;

/// Rows of the ledger shown per page; the repository asks for one more to know
/// whether another page exists.
const pointsHistoryPageSize = 50;

/// Reshapes the Spring balance and one ledger page into the map
/// [PointsSnapshot.fromJson] reads.
///
/// What the Spring server offers today is stated here, not guessed by the
/// screen: points are earned on partner sales only, there is no store earning
/// and no redemption, and no points-to-currency value (so none is shown).
Map<String, dynamic> pointsSnapshotJson({
  spring.Balance? balance,
  required List<spring.HistoryEntry> page,
  required int offset,
}) {
  final total = balance?.balance ?? 0;
  final frozen = balance?.frozen ?? false;
  final rows = page.take(pointsHistoryPageSize);
  final hasMore = page.length > pointsHistoryPageSize;
  return {
    'balance': total,
    'available_balance': frozen ? 0 : total,
    'frozen_balance': frozen ? total : 0,
    'membership_active': !frozen,
    'wallet_status': frozen ? 'frozen' : 'active',
    'redemption_enabled': false,
    'economy': const {
      'enabled': true,
      'partner_purchase_enabled': true,
      'store_purchase_enabled': false,
      'redemption_enabled': false,
      'daily_login_enabled': false,
    },
    'rows': [for (final entry in rows) _row(entry)],
    'has_more': hasMore,
    if (hasMore) 'next_cursor': {'offset': offset + pointsHistoryPageSize},
  };
}

Map<String, dynamic> _row(spring.HistoryEntry entry) {
  final delta = entry.delta ?? 0;
  return {
    'id': entry.id,
    'direction': delta >= 0 ? 'credit' : 'debit',
    'points': delta.abs(),
    'source_type': _sourceType(entry.kind),
    'source_ref': entry.referenceId,
    'created_at': entry.createdAt?.toIso8601String(),
  };
}

/// The ledger kinds the server writes (a sale and its cancellation) are both
/// partner purchases; the direction tells them apart.
String _sourceType(String? kind) {
  switch (kind) {
    case 'SALE':
    case 'SALE_CANCELLED':
      return 'PARTNER_PURCHASE';
    default:
      return kind ?? '';
  }
}
