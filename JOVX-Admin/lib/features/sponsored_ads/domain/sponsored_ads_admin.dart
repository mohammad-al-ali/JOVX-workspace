/// The ad places of the member app.
enum AdPlace {
  homeTop('HOME_TOP', 'الرئيسية'),
  partnersList('PARTNERS_LIST', 'الشركاء'),
  storeTop('STORE_TOP', 'المتجر'),
  pointsTop('POINTS_TOP', 'النقاط');

  final String wire;
  final String label;
  const AdPlace(this.wire, this.label);

  static AdPlace? parse(String? value) {
    for (final place in values) {
      if (place.wire == value) return place;
    }
    return null;
  }
}

/// Who sees a place. Only the points place may be narrowed; the server decides.
enum AdAudience {
  all('ALL', 'الكل'),
  holder('HOLDER', 'صاحب البطاقة'),
  family('FAMILY', 'العائلة');

  final String wire;
  final String label;
  const AdAudience(this.wire, this.label);

  static AdAudience parse(String? value) => switch (value) {
    'HOLDER' => holder,
    'FAMILY' => family,
    _ => all,
  };
}

/// What a tap on the ad opens.
enum AdTarget {
  partner('PARTNER', 'شريك'),
  product('PRODUCT', 'منتج'),
  none('NONE', 'لا شيء');

  final String wire;
  final String label;
  const AdTarget(this.wire, this.label);

  static AdTarget parse(String? value) => switch (value) {
    'PARTNER' => partner,
    'PRODUCT' => product,
    _ => none,
  };
}

/// The status the administration sets.
enum AdCampaignState {
  active('ACTIVE'),
  paused('PAUSED'),
  archived('ARCHIVED');

  final String wire;
  const AdCampaignState(this.wire);

  static AdCampaignState parse(String? value) => switch (value) {
    'PAUSED' => paused,
    'ARCHIVED' => archived,
    _ => active,
  };
}

/// Where a campaign stands today, for the list and its filter.
enum AdPhase {
  running('تعمل الآن'),
  scheduled('مجدولة'),
  noImage('بلا صورة'),
  paused('موقوفة'),
  ended('منتهية'),
  archived('مؤرشفة');

  final String label;
  const AdPhase(this.label);
}

class AdPlaceSwitch {
  final AdPlace place;
  final bool enabled;

  /// Campaigns that would show here while the place is on.
  final int campaignsInForce;

  final AdAudience audience;

  const AdPlaceSwitch({
    required this.place,
    required this.enabled,
    required this.campaignsInForce,
    this.audience = AdAudience.all,
  });
}

class AdCampaign {
  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final AdTarget target;
  final String targetId;
  final List<AdPlace> places;
  final DateTime startsAt;
  final DateTime endsAt;
  final int priority;
  final AdCampaignState state;

  const AdCampaign({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.imageUrl = '',
    this.target = AdTarget.none,
    this.targetId = '',
    required this.places,
    required this.startsAt,
    required this.endsAt,
    this.priority = 50,
    this.state = AdCampaignState.active,
  });

  AdPhase phaseAt(DateTime now) {
    if (state == AdCampaignState.archived) return AdPhase.archived;
    if (!endsAt.isAfter(now)) return AdPhase.ended;
    if (state == AdCampaignState.paused) return AdPhase.paused;
    if (imageUrl.isEmpty) return AdPhase.noImage;
    if (startsAt.isAfter(now)) return AdPhase.scheduled;
    return AdPhase.running;
  }
}

/// What the campaign page sends; the server checks every rule again.
class AdCampaignDraft {
  final String title;
  final String subtitle;
  final AdTarget target;
  final String targetId;
  final Set<AdPlace> places;
  final DateTime startsAt;
  final DateTime endsAt;
  final int priority;

  const AdCampaignDraft({
    required this.title,
    this.subtitle = '',
    this.target = AdTarget.none,
    this.targetId = '',
    required this.places,
    required this.startsAt,
    required this.endsAt,
    this.priority = 50,
  });
}

class AdStats {
  final int views;
  final int clicks;
  const AdStats({required this.views, required this.clicks});
}

/// A partner or a product the ad can open.
class AdTargetOption {
  final String id;
  final String name;
  final String detail;
  const AdTargetOption({required this.id, required this.name, this.detail = ''});
}

enum AdAdminFailure {
  invalidTitle,
  invalidSubtitle,
  invalidDestination,
  destinationNotFound,
  partnerTerminated,
  invalidPlacement,
  invalidWindow,
  windowEnded,
  windowTooLong,
  archived,
  notFound,
  imageTooLarge,
  imageType,
  imageUnreadable,
  imageBusy,
  imageStorage,
  forbidden,
  network,
  unknown,
}

class AdAdminException implements Exception {
  final AdAdminFailure failure;
  const AdAdminException(this.failure);

  @override
  String toString() => 'AdAdminException($failure)';
}

abstract interface class SponsoredAdsAdminRepository {
  Future<List<AdPlaceSwitch>> places();
  /// [audience] null keeps the stored one.
  Future<AdPlaceSwitch> setPlace(
    AdPlace place, {
    required bool enabled,
    AdAudience? audience,
  });

  /// Every campaign, newest first.
  Future<List<AdCampaign>> campaigns();

  /// [requestId] makes a retried create return the same campaign.
  Future<AdCampaign> create(AdCampaignDraft draft, {required String requestId});
  Future<AdCampaign> update(String campaignId, AdCampaignDraft draft);
  Future<AdCampaign> setState(String campaignId, AdCampaignState state);

  /// PUTs the file as multipart `file`; [onProgress] gets 0..1 as bytes go out.
  Future<AdCampaign> uploadImage(
    String campaignId,
    String filePath, {
    void Function(double progress)? onProgress,
  });

  /// Views and clicks of the last 30 days.
  Future<AdStats> stats(String campaignId);

  Future<List<AdTargetOption>> searchPartners(String query);
  Future<List<AdTargetOption>> searchProducts(String query);
}
