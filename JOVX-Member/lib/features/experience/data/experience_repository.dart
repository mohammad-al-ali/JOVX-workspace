
import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';

class PartnerStat {
  final String partnerId;
  final String partnerName;
  final int visits;
  final int grossTotal;
  final int savings;
  final DateTime? lastVisitAt;
  final int monthVisits;
  final int monthSavings;

  const PartnerStat({
    required this.partnerId,
    required this.partnerName,
    required this.visits,
    required this.grossTotal,
    required this.savings,
    required this.lastVisitAt,
    required this.monthVisits,
    required this.monthSavings,
  });

  factory PartnerStat.fromJson(Map<String, dynamic> json) {
    return PartnerStat(
      partnerId: (json['partner_id'] ?? '').toString(),
      partnerName: (json['partner_name'] ?? '').toString(),
      visits: (json['visits_count'] as num?)?.toInt() ?? 0,
      grossTotal: (json['gross_total_syp'] as num?)?.toInt() ?? 0,
      savings: (json['savings_total_syp'] as num?)?.toInt() ?? 0,
      lastVisitAt: _date(json['last_visit_at']),
      monthVisits:
          (json['month_visits_count'] as num?)?.toInt() ?? 0,
      monthSavings:
          (json['month_savings_syp'] as num?)?.toInt() ?? 0,
    );
  }
}

class MemberExperience {
  final Set<String> favorites;
  final List<PartnerStat> partnerStats;
  final int monthSavings;
  final int monthEntries;

  const MemberExperience({
    required this.favorites,
    required this.partnerStats,
    required this.monthSavings,
    required this.monthEntries,
  });

  PartnerStat? statFor(String partnerId) {
    for (final stat in partnerStats) {
      if (stat.partnerId == partnerId) return stat;
    }
    return null;
  }

  PartnerStat? get topPartner {
    if (partnerStats.isEmpty) return null;
    final rows = [...partnerStats]
      ..sort((a, b) {
        final savingsOrder = b.savings.compareTo(a.savings);
        if (savingsOrder != 0) return savingsOrder;
        return b.visits.compareTo(a.visits);
      });
    return rows.first;
  }

  List<PartnerStat> get ranking {
    final rows = [...partnerStats]
      ..sort((a, b) {
        final savingsOrder = b.savings.compareTo(a.savings);
        if (savingsOrder != 0) return savingsOrder;
        return b.visits.compareTo(a.visits);
      });
    return rows;
  }
}

class ExperienceRepository {
  final JovxApi api;
  final SessionStore sessions;

  ExperienceRepository({
    JovxApi? api,
    SessionStore? sessions,
  })  : api = api ?? JovxApi(),
        sessions = sessions ?? SessionStore();

  Future<MemberExperience> load() async {
    final session = await sessions.readMember();
    if (session == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }

    final data = await api.function(
      JovxEndpoints.memberExperience,
      method: 'GET',
      session: session,
    );

    return MemberExperience(
      favorites: (data['favorites'] as List? ?? const [])
          .whereType<Map>()
          .map((row) => (row['partner_id'] ?? '').toString())
          .where((id) => id.isNotEmpty)
          .toSet(),
      partnerStats: (data['partner_stats'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (row) => PartnerStat.fromJson(
              Map<String, dynamic>.from(row),
            ),
          )
          .where((row) => row.partnerId.isNotEmpty)
          .toList(),
      monthSavings:
          ((data['savings_insights'] as Map?)?['month_savings_syp']
                      as num?)
                  ?.toInt() ??
              0,
      monthEntries:
          ((data['savings_insights'] as Map?)?['month_entries']
                      as num?)
                  ?.toInt() ??
              0,
    );
  }

  Future<Set<String>> setFavorite(
    String partnerId,
    bool favorite,
  ) async {
    final session = await sessions.readMember();
    if (session == null) {
      throw JovxApiException('AUTH_REQUIRED');
    }

    final data = await api.function(
      JovxEndpoints.memberExperience,
      session: session,
      body: {
        'action': 'set_favorite',
        'partner_id': partnerId,
        'favorite': favorite,
      },
    );

    return (data['favorites'] as List? ?? const [])
        .whereType<Map>()
        .map((row) => (row['partner_id'] ?? '').toString())
        .where((id) => id.isNotEmpty)
        .toSet();
  }
}

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString())?.toLocal();
}
