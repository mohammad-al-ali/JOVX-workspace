import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/admin_snack.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_filter_sheet.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_search_row.dart';
import '../data/api_sponsored_ads_admin_repository.dart';
import '../domain/sponsored_ads_admin.dart';
import 'ad_campaign_card.dart';
import 'ad_campaign_editor_screen.dart';
import 'ad_list_strings.dart';
import 'ad_places_card.dart';
import 'sponsored_ad_texts.dart';
import 'sponsored_ads_admin_controller.dart';

final sponsoredAdsAdminRepositoryProvider =
    Provider<SponsoredAdsAdminRepository>(
      (ref) => ApiSponsoredAdsAdminRepository(
        ref.watch(jovxApiProvider),
        baseUrl: ApiConfig.baseUrl,
      ),
    );

/// Ads of the member app on the Spring server: search, phase filter and new
/// campaign in one row, then the places, then the campaigns.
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
  final search = TextEditingController();

  /// Reads again; what is shown stays until the answer arrives.
  Future<void> refresh() => controller.load();

  @override
  void dispose() {
    search.dispose();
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
      showAdminSnack(context, adFailureText(failure), error: true);
    }
  }

  Future<void> _chooseAudience(AdPlaceSwitch place) async {
    final chosen = await showAdminFilterSheet<AdAudience>(
      context,
      title: AdListStrings.whoSees,
      options: [
        for (final audience in AdAudience.values)
          (
            value: audience,
            label: audience.label,
            key: ValueKey('ads-audience-${audience.wire}'),
          ),
      ],
      current: place.audience,
    );
    if (chosen == null || chosen.value == place.audience || !mounted) return;
    await _toggle(place.place, place.enabled, audience: chosen.value);
  }

  Future<void> _chooseFilter() async {
    final chosen = await showAdminFilterSheet<AdFilter>(
      context,
      title: AdListStrings.filterTitle,
      options: [
        for (final filter in AdFilter.values)
          (
            value: filter,
            label: '${filter.label} (${controller.count(filter)})',
            key: ValueKey('ads-filter-${filter.name}'),
          ),
      ],
      current: controller.filter,
    );
    if (chosen != null && mounted) controller.show(chosen.value);
  }

  void _clearSearch() {
    search.clear();
    controller.setSearch('');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading && controller.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.failed && controller.isEmpty) {
          return AdminLoadProblem(
            message: AdListStrings.loadFailed,
            onRetry: controller.load,
          );
        }
        final now = controller.clock();
        final campaigns = controller.campaigns;
        final filtered = controller.filter != AdFilter.all;
        return RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            key: const Key('ads-admin-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AdminSpace.md),
            children: [
              AdminSearchRow(
                controller: search,
                hintText: AdListStrings.search,
                clearTooltip: AdListStrings.clearSearch,
                filterTooltip: AdListStrings.filterTooltip,
                filterCount: filtered ? 1 : 0,
                onChanged: controller.setSearch,
                onClear: _clearSearch,
                onFilter: _chooseFilter,
              ),
              if (filtered)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: InputChip(
                    label: Text(controller.filter.label),
                    onDeleted: () => controller.show(AdFilter.all),
                  ),
                ),
              const SizedBox(height: AdminSpace.sm),
              AdPlacesCard(
                places: controller.places,
                switching: controller.switching,
                onToggle: _toggle,
                onAudience: _chooseAudience,
              ),
              const SizedBox(height: AdminSpace.sm),
              if (campaigns.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    controller.search.isEmpty
                        ? AdListStrings.empty
                        : AdListStrings.noMatch,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AdminPalette.muted),
                  ),
                ),
              for (final campaign in campaigns)
                AdCampaignCard(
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
