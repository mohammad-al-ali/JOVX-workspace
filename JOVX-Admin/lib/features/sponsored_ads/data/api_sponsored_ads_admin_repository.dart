import 'dart:io';

import 'package:dio/dio.dart';
import 'package:jovx_api_client/jovx_api_client.dart';

import '../domain/sponsored_ads_admin.dart';

/// [SponsoredAdsAdminRepository] on `/admin/ads/...`, with the partner list
/// and the public product search for choosing what an ad opens.
final class ApiSponsoredAdsAdminRepository
    implements SponsoredAdsAdminRepository {
  ApiSponsoredAdsAdminRepository(this.api, {required this.baseUrl});

  final JovxApi api;

  /// Prefixed to an image path that the server answers without a host.
  final String baseUrl;

  /// The server's largest page.
  static const pageSize = 100;

  /// A guard against a server that never returns a short page.
  static const maxPages = 20;

  AdAdministrationControllerClient get _ads => api.adAdministrationController;

  @override
  Future<List<AdPlaceSwitch>> places() => _call(() async {
    final rows = await _ads.adminAdPlacements();
    return [
      for (final row in rows)
        ?_switch(row),
    ];
  });

  @override
  Future<AdPlaceSwitch> setPlace(
    AdPlace place, {
    required bool enabled,
    AdAudience? audience,
  }) => _call(() async {
    final row = await _ads.setAdPlacement(
      code: place.wire,
      body: AdPlacementRequest(
        enabled: enabled,
        audience: audience == null
            ? null
            : AdPlacementRequestAudience.fromJson(audience.wire),
      ),
    );
    return _switch(row) ??
        AdPlaceSwitch(place: place, enabled: enabled, campaignsInForce: 0);
  });

  @override
  Future<List<AdCampaign>> campaigns() => _call(() async {
    final result = <AdCampaign>[];
    for (var page = 0; page < maxPages; page++) {
      final answer = await _ads.adminAdCampaigns(
        offset: page * pageSize,
        limit: pageSize,
      );
      result.addAll(answer.items.map(_campaign));
      if (answer.items.length < pageSize ||
          result.length >= answer.total) {
        break;
      }
    }
    return result;
  });

  @override
  Future<AdCampaign> create(
    AdCampaignDraft draft, {
    required String requestId,
  }) => _call(() async {
    final view = await _ads.createAdCampaign(
      body: CreateAdCampaignRequest(
        requestId: requestId,
        title: draft.title.trim(),
        subtitle: _optional(draft.subtitle),
        destinationType: CreateAdCampaignRequestDestinationType.fromJson(
          draft.target.wire,
        ),
        destinationId: _destination(draft),
        placements: _places(draft),
        startsAt: draft.startsAt.toUtc(),
        endsAt: draft.endsAt.toUtc(),
        priority: draft.priority,
      ),
    );
    return _campaign(view);
  });

  @override
  Future<AdCampaign> update(String campaignId, AdCampaignDraft draft) =>
      _call(() async {
        final view = await _ads.updateAdCampaign(
          campaignId: campaignId,
          body: UpdateAdCampaignRequest(
            title: draft.title.trim(),
            subtitle: _optional(draft.subtitle),
            destinationType: UpdateAdCampaignRequestDestinationType.fromJson(
              draft.target.wire,
            ),
            destinationId: _destination(draft),
            placements: _places(draft),
            startsAt: draft.startsAt.toUtc(),
            endsAt: draft.endsAt.toUtc(),
            priority: draft.priority,
          ),
        );
        return _campaign(view);
      });

  @override
  Future<AdCampaign> setState(String campaignId, AdCampaignState state) =>
      _call(() async {
        final view = await _ads.setAdCampaignStatus(
          campaignId: campaignId,
          body: AdCampaignStatusRequest(
            status: AdCampaignStatusRequestStatus.fromJson(state.wire),
          ),
        );
        return _campaign(view);
      });

  @override
  Future<AdCampaign> uploadImage(
    String campaignId,
    String filePath, {
    void Function(double progress)? onProgress,
  }) => _call(() async {
    final name = filePath.split(RegExp(r'[\\/]')).last;
    final file = File(filePath);
    final length = await file.length();
    // The generated client takes no progress callback, so count the bytes as
    // the request body reads them.
    var sent = 0;
    final stream = file.openRead().map((chunk) {
      sent += chunk.length;
      if (length > 0) onProgress?.call((sent / length).clamp(0.0, 1.0));
      return chunk;
    });
    final view = await _ads.uploadAdCampaignImage(
      campaignId: campaignId,
      body: FormData.fromMap({
        'file': MultipartFile.fromStream(
          () => stream,
          length,
          filename: name,
          contentType: DioMediaType('image', _isPng(name) ? 'png' : 'jpeg'),
        ),
      }),
    );
    return _campaign(view);
  });

  static bool _isPng(String name) => name.toLowerCase().endsWith('.png');

  @override
  Future<AdStats> stats(String campaignId) => _call(() async {
    final answer = await _ads.adCampaignStats(campaignId: campaignId);
    return AdStats(views: answer.views, clicks: answer.clicks);
  });

  @override
  Future<List<AdTargetOption>> searchPartners(String query) => _call(() async {
    final rows = await api.partnerManagementController.list1(
      q: _optional(query),
      offset: 0,
      limit: 50,
    );
    return [
      for (final row in rows)
        if ((row.partnerId ?? '').isNotEmpty && row.status != 'TERMINATED')
          AdTargetOption(
            id: row.partnerId!,
            name: _partnerName(row),
            detail: (row.ownerName ?? '').trim(),
          ),
    ];
  });

  @override
  Future<List<AdTargetOption>> searchProducts(String query) => _call(() async {
    final page = await api.catalogController.publicSearch(
      q: _optional(query),
      offset: 0,
      limit: 50,
    );
    return [
      for (final row in page.items ?? const <PublicProductView>[])
        if ((row.id ?? '').isNotEmpty)
          AdTargetOption(
            id: row.id!,
            name: (row.name ?? '').trim().isEmpty ? row.id! : row.name!.trim(),
            detail: (row.storeName ?? '').trim(),
          ),
    ];
  });

  Future<T> _call<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on DioException catch (error) {
      throw AdAdminException(failureOf(ApiFailure.from(error)));
    }
  }

  static AdAdminFailure failureOf(ApiFailure failure) => switch (failure.code) {
    'INVALID_AD_TITLE' => AdAdminFailure.invalidTitle,
    'INVALID_AD_SUBTITLE' => AdAdminFailure.invalidSubtitle,
    'INVALID_AD_DESTINATION' => AdAdminFailure.invalidDestination,
    'AD_DESTINATION_NOT_FOUND' => AdAdminFailure.destinationNotFound,
    'AD_PARTNER_TERMINATED' => AdAdminFailure.partnerTerminated,
    'INVALID_PLACEMENT' => AdAdminFailure.invalidPlacement,
    'INVALID_AD_WINDOW' => AdAdminFailure.invalidWindow,
    'AD_WINDOW_ENDED' => AdAdminFailure.windowEnded,
    'AD_WINDOW_TOO_LONG' => AdAdminFailure.windowTooLong,
    'AD_CAMPAIGN_ARCHIVED' => AdAdminFailure.archived,
    'AD_CAMPAIGN_NOT_FOUND' => AdAdminFailure.notFound,
    'IMAGE_TOO_LARGE' => AdAdminFailure.imageTooLarge,
    'IMAGE_TYPE_NOT_ALLOWED' => AdAdminFailure.imageType,
    'IMAGE_UNREADABLE' => AdAdminFailure.imageUnreadable,
    'IMAGE_UPLOAD_IN_PROGRESS' ||
    'IMAGE_PROCESSING_BUSY' => AdAdminFailure.imageBusy,
    'IMAGE_STORAGE_FAILED' ||
    'IMAGE_STORAGE_NOT_CONFIGURED' => AdAdminFailure.imageStorage,
    _ when failure.isNetwork => AdAdminFailure.network,
    _ when failure.isForbidden => AdAdminFailure.forbidden,
    _ when failure.status == 413 => AdAdminFailure.imageTooLarge,
    _ => AdAdminFailure.unknown,
  };

  static AdPlaceSwitch? _switch(AdPlacementView row) {
    final place = AdPlace.parse(row.code.toJson());
    if (place == null) return null;
    return AdPlaceSwitch(
      place: place,
      enabled: row.enabled,
      campaignsInForce: row.campaignsInForce,
      audience: AdAudience.parse(row.audience?.toJson()),
    );
  }

  AdCampaign _campaign(AdCampaignView view) => AdCampaign(
    id: view.id,
    title: view.title,
    subtitle: view.subtitle ?? '',
    imageUrl: _absolute(view.imageUrl ?? ''),
    target: AdTarget.parse(view.destinationType.toJson()),
    targetId: view.destinationId ?? '',
    places: [
      for (final code in view.placements)
        ?AdPlace.parse(code),
    ],
    startsAt: view.startsAt,
    endsAt: view.endsAt,
    priority: view.priority,
    state: AdCampaignState.parse(view.status.toJson()),
  );

  String _absolute(String url) {
    final value = url.trim();
    if (value.isEmpty ||
        value.startsWith('http://') ||
        value.startsWith('https://')) {
      return value;
    }
    return value.startsWith('/') ? '$baseUrl$value' : '$baseUrl/$value';
  }

  static String? _optional(String text) =>
      text.trim().isEmpty ? null : text.trim();

  static String? _destination(AdCampaignDraft draft) =>
      draft.target == AdTarget.none ? null : _optional(draft.targetId);

  static List<String> _places(AdCampaignDraft draft) => [
    for (final place in AdPlace.values)
      if (draft.places.contains(place)) place.wire,
  ];

  static String _partnerName(PartnerSummary row) {
    final stores = row.storeNames ?? const <String>[];
    final store = stores.isEmpty ? '' : stores.first.trim();
    final owner = (row.ownerName ?? '').trim();
    return store.isNotEmpty ? store : (owner.isNotEmpty ? owner : row.partnerId!);
  }
}
