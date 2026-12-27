import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_load_problem.dart';
import '../data/api_sponsored_ads_admin_repository.dart';
import '../domain/sponsored_ads_admin.dart';
import 'ad_campaign_editor_screen.dart';
import 'sponsored_ad_texts.dart';
import 'sponsored_ads_admin_controller.dart';

final sponsoredAdsAdminRepositoryProvider =
    Provider<SponsoredAdsAdminRepository>(
      (ref) => ApiSponsoredAdsAdminRepository(
        ref.watch(jovxApiProvider),
        baseUrl: ApiConfig.baseUrl,
      ),
    );

/// Ads of the member app on the Spring server (design 1, owner choice
/// 2026-12-04): place switches on top, then the campaigns.
class SponsoredAdsAdminScreen extends ConsumerStatefulWidget {
  /// The current moment, for the campaign phases. Tests pass a fixed one.
  final DateTime Function()? clock;

  /// Picks an image file; tests pass a fake.
  final Future<String?> Function()? pickImage;

  /// Crops a picked file; tests pass a fake.
  final Future<String?> Function(BuildContext context, String sourcePath)?
  cropImage;

  const SponsoredAdsAdminScreen({
    super.key,
    this.clock,
    this.pickImage,
    this.cropImage,
  });

  @override
  ConsumerState<SponsoredAdsAdminScreen> createState() =>
      SponsoredAdsAdminScreenState();
}

class SponsoredAdsAdminScreenState
    extends ConsumerState<SponsoredAdsAdminScreen> {
  late final controller = SponsoredAdsAdminController(
    ref.read(sponsoredAdsAdminRepositoryProvider),
    clock: widget.clock,
  )..load();

  /// Reads again; what is shown stays until the answer arrives.
  Future<void> refresh() => controller.load();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _open([AdCampaign? campaign]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AdCampaignEditorScreen(
          repository: controller.repository,
          campaign: campaign,
          clock: controller.clock,
          pickImage: widget.pickImage,
          cropImage: widget.cropImage,
        ),
      ),
    );
    if (changed == true && mounted) await controller.load();
  }

  Future<void> _toggle(
    AdPlace place,
    bool enabled, {
    AdAudience? audience,
  }) async {
    final failure = await controller.togglePlace(
      place,
      enabled,
      audience: audience,
    );
    if (failure != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(adFailureText(failure))));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    floatingActionButton: FloatingActionButton.extended(
      key: const Key('ads-admin-new'),
      onPressed: _open,
      icon: const Icon(Icons.add),
      label: const Text('حملة جديدة'),
    ),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading && controller.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.failed && controller.isEmpty) {
          return AdminLoadProblem(
            message: 'تعذر تحميل الإعلانات. تحقق من الاتصال وحاول مجددًا.',
            onRetry: controller.load,
          );
        }
        final now = controller.clock();
        final campaigns = controller.campaigns;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            key: const Key('ads-admin-list'),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
            children: [
              _PlaceSwitches(controller: controller, onToggle: _toggle),
              for (final place in controller.places)
                if (place.place == AdPlace.pointsTop)
                  _PointsAudience(
                    place: place,
                    onChosen: controller.switching.contains(place.place)
                        ? null
                        : (audience) => _toggle(
                            place.place,
                            place.enabled,
                            audience: audience,
                          ),
                  ),
              const SizedBox(height: 10),
              _Filters(controller: controller),
              const SizedBox(height: 8),
              if (campaigns.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    'لا توجد حملات هنا.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AdminPalette.muted),
                  ),
                ),
              for (final campaign in campaigns)
                _CampaignRow(
                  campaign: campaign,
                  now: now,
                  stats: controller.stats[campaign.id],
                  onTap: () => _open(campaign),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _PlaceSwitches extends StatelessWidget {
  final SponsoredAdsAdminController controller;
  final void Function(AdPlace, bool) onToggle;
  const _PlaceSwitches({required this.controller, required this.onToggle});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final place in controller.places)
        Expanded(
          child: Card(
            key: ValueKey('ads-place-${place.place.wire}'),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: Column(
                children: [
                  Text(
                    place.place.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Switch(
                    value: place.enabled,
                    onChanged: controller.switching.contains(place.place)
                        ? null
                        : (value) => onToggle(place.place, value),
                  ),
                  Text(
                    place.enabled ? '${place.campaignsInForce} تعمل' : 'مطفأ',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AdminPalette.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}

/// Who sees the ad of the points page and the points store; its switch above
/// hides it from everyone.
class _PointsAudience extends StatelessWidget {
  final AdPlaceSwitch place;
  final ValueChanged<AdAudience>? onChosen;
  const _PointsAudience({required this.place, required this.onChosen});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'من يرى إعلان النقاط؟',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final audience in AdAudience.values)
              ChoiceChip(
                key: ValueKey('ads-audience-${audience.wire}'),
                label: Text(audience.label),
                selected: place.audience == audience,
                showCheckmark: false,
                selectedColor: AdminPalette.forest,
                labelStyle: TextStyle(
                  color: place.audience == audience
                      ? AdminPalette.surface
                      : AdminPalette.forest,
                ),
                // Stays enabled when chosen: a disabled chip would look faded.
                onSelected: onChosen == null
                    ? null
                    : (_) {
                        if (place.audience != audience) onChosen!(audience);
                      },
              ),
          ],
        ),
      ],
    ),
  );
}

class _Filters extends StatelessWidget {
  final SponsoredAdsAdminController controller;
  const _Filters({required this.controller});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final filter in AdFilter.values)
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: ChoiceChip(
              key: ValueKey('ads-filter-${filter.name}'),
              label: Text('${filter.label} (${controller.count(filter)})'),
              selected: controller.filter == filter,
              showCheckmark: false,
              selectedColor: AdminPalette.forest,
              labelStyle: TextStyle(
                color: controller.filter == filter
                    ? AdminPalette.surface
                    : AdminPalette.forest,
              ),
              onSelected: (_) => controller.show(filter),
            ),
          ),
      ],
    ),
  );
}

class _CampaignRow extends StatelessWidget {
  final AdCampaign campaign;
  final DateTime now;
  final AdStats? stats;
  final VoidCallback onTap;
  const _CampaignRow({
    required this.campaign,
    required this.now,
    required this.stats,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Card(
    key: ValueKey('ad-campaign-${campaign.id}'),
    margin: const EdgeInsets.only(bottom: 8),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            AdThumbnail(campaign.imageUrl),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          campaign.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      AdPhasePill(campaign.phaseAt(now)),
                    ],
                  ),
                  Text(
                    '${adPlacesText(campaign.places)} · ${adWhenText(campaign, now)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AdminPalette.muted,
                    ),
                  ),
                  if (stats != null)
                    Text(
                      adStatsText(stats!),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AdminPalette.muted,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
