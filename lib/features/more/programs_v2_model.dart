import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../core/utils/admin_utils.dart';

enum ProgramsHubHealth { loading, synced, partial, stale, unavailable }

enum ProgramsHubGroup { loyalty, marketing }

class ProgramsHubItem {
  final AdminDestinationId destination;
  final ProgramsHubGroup group;
  final bool enabled;
  final bool attention;
  final int count;
  final int sortOrder;
  final String stateLabel;

  const ProgramsHubItem({
    required this.destination,
    required this.group,
    required this.enabled,
    required this.attention,
    required this.count,
    required this.sortOrder,
    required this.stateLabel,
  });
}

/// Permission-aware, read-only summary for Programs & Marketing V2.
///
/// It uses existing overview endpoints only. All financial changes, publishing,
/// draws, and runtime switches remain owned by their original screens.
class ProgramsV2Model {
  final ProgramsHubHealth health;
  final DateTime? updatedAt;
  final List<ProgramsHubItem> items;
  final int attentionCount;
  final int activePrograms;

  const ProgramsV2Model({
    required this.health,
    required this.updatedAt,
    required this.items,
    required this.attentionCount,
    required this.activePrograms,
  });

  factory ProgramsV2Model.fromResponses({
    required Map<String, dynamic> points,
    required Map<String, dynamic> dailyRewards,
    required Map<String, dynamic> rewards,
    required Map<String, dynamic> notifications,
    required Map<String, dynamic> ads,
    required AdminCapabilities capabilities,
    required bool loading,
    required bool hasLoaded,
    required int failedScopes,
    required int requestedScopes,
    DateTime? updatedAt,
  }) {
    final health = switch ((hasLoaded, loading, failedScopes)) {
      (false, true, _) => ProgramsHubHealth.loading,
      (false, false, _) => ProgramsHubHealth.unavailable,
      (true, true, _) => ProgramsHubHealth.loading,
      (true, false, 0) => ProgramsHubHealth.synced,
      (true, false, _) when requestedScopes > 0 && failedScopes >= requestedScopes =>
        ProgramsHubHealth.stale,
      _ => ProgramsHubHealth.partial,
    };

    final pointsConfig = mapOf(points['config']);
    final pointCampaigns = mapList(points['campaigns']);
    final pointsEnabled = points.isNotEmpty && pointsConfig['enabled'] != false;
    final activePointCampaigns = pointCampaigns.where((row) => b(row['active'])).length;

    final dailyProgram = mapOf(dailyRewards['program']);
    final dailyHealth = mapOf(dailyRewards['health']);
    final dailyEnabled = dailyRewards.isNotEmpty && dailyProgram['enabled'] != false;
    final dailyReady = dailyRewards.isNotEmpty &&
        b(dailyHealth['default_campaign_ready']) &&
        b(dailyHealth['fallback_ready']);
    final dailyNeedsReview = dailyEnabled && !dailyReady;

    final cycles = mapList(rewards['cycles']);
    const liveCycleStates = {'open', 'locked', 'drawing'};
    final liveCycles = cycles
        .where((row) => liveCycleStates.contains(s(row['status'])))
        .length;

    final notificationRows = mapList(notifications['campaigns']);
    final queuedNotifications = notificationRows
        .where((row) => const {'draft', 'scheduled'}.contains(s(row['status'])))
        .length;

    final adRows = mapList(ads['campaigns']);
    final activeAds = adRows.where((row) => s(row['status']) == 'active').length;
    final unpaidAds = capabilities.allows(AdminCapability.adsPaymentManagement)
        ? adRows.where((row) {
            final billingRows = mapList(row['billing']);
            final billing = billingRows.isEmpty
                ? const <String, dynamic>{}
                : billingRows.first;
            final payment = s(
              billing['payment_status'],
              i(row['agreed_price']) > 0 ? 'unpaid' : 'waived',
            );
            return i(row['agreed_price']) > 0 && payment == 'unpaid';
          }).length
        : 0;
    final adsEnabled = ads.isNotEmpty && b(ads['runtime_enabled']);

    final items = <ProgramsHubItem>[
      if (capabilities.allows(AdminCapability.points))
        ProgramsHubItem(
          destination: AdminDestinationId.points,
          group: ProgramsHubGroup.loyalty,
          enabled: pointsEnabled,
          attention: false,
          count: activePointCampaigns,
          sortOrder: 10,
          stateLabel: pointsEnabled ? 'النظام فعال' : 'النظام متوقف',
        ),
      if (capabilities.allows(AdminCapability.dailyRewards))
        ProgramsHubItem(
          destination: AdminDestinationId.dailyRewards,
          group: ProgramsHubGroup.loyalty,
          enabled: dailyEnabled,
          attention: dailyNeedsReview,
          count: dailyNeedsReview ? 1 : 0,
          sortOrder: 11,
          stateLabel: dailyNeedsReview
              ? 'مفعّل ويحتاج مراجعة'
              : dailyEnabled
                  ? 'جاهز للعمل'
                  : 'متوقف مؤقتًا',
        ),
      if (capabilities.allows(AdminCapability.rewards))
        ProgramsHubItem(
          destination: AdminDestinationId.rewards,
          group: ProgramsHubGroup.loyalty,
          enabled: liveCycles > 0,
          attention: false,
          count: liveCycles,
          sortOrder: 12,
          stateLabel: liveCycles > 0 ? '$liveCycles سحوبات جارية' : 'لا يوجد سحب جارٍ',
        ),
      if (capabilities.allows(AdminCapability.notifications))
        ProgramsHubItem(
          destination: AdminDestinationId.notifications,
          group: ProgramsHubGroup.marketing,
          enabled: queuedNotifications > 0,
          attention: false,
          count: queuedNotifications,
          sortOrder: 20,
          stateLabel: queuedNotifications > 0
              ? '$queuedNotifications حملات جاهزة أو مجدولة'
              : 'لا توجد حملات معلقة',
        ),
      if (capabilities.allows(AdminCapability.ads))
        ProgramsHubItem(
          destination: AdminDestinationId.ads,
          group: ProgramsHubGroup.marketing,
          enabled: adsEnabled,
          attention: unpaidAds > 0,
          count: unpaidAds > 0 ? unpaidAds : activeAds,
          sortOrder: 21,
          stateLabel: unpaidAds > 0
              ? '$unpaidAds حملات بانتظار الدفع'
              : adsEnabled
                  ? '$activeAds حملات نشطة'
                  : 'المحرك متوقف',
        ),
    ]
      ..sort((left, right) {
        if (left.attention != right.attention) {
          return left.attention ? -1 : 1;
        }
        return left.sortOrder.compareTo(right.sortOrder);
      });

    final attentionCount = items
        .where((item) => item.attention)
        .fold<int>(0, (sum, item) => sum + item.count);
    final activePrograms = items.where((item) => item.enabled).length;
    return ProgramsV2Model(
      health: health,
      updatedAt: updatedAt,
      items: List<ProgramsHubItem>.unmodifiable(items),
      attentionCount: attentionCount,
      activePrograms: activePrograms,
    );
  }

  List<ProgramsHubItem> itemsFor(ProgramsHubGroup group) =>
      List<ProgramsHubItem>.unmodifiable(
        items.where((item) => item.group == group),
      );

  ProgramsHubItem? get primaryItem {
    for (final item in items) {
      if (item.attention) {
        return item;
      }
    }
    return null;
  }
}
