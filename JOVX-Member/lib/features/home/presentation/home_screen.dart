import '../../../core/location/jovx_location.dart';
import 'home_savings_card.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../daily_rewards/presentation/daily_reward_home_card.dart';
import '../../ads/domain/sponsored_ads.dart';
import '../../ads/presentation/sponsored_ad_banner.dart';
import '../../ads/presentation/sponsored_ad_destination.dart';
import '../../ads/presentation/sponsored_ads_controller.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../../points/presentation/points_screen.dart';
import '../../savings/domain/savings_models.dart';
import '../../savings/presentation/savings_screen.dart';
import '../domain/home_savings_snapshot.dart';
import 'home_v3_widgets.dart';
import 'home_nearby_partners_controller.dart';
import 'home_discounts_controller.dart';
import 'home_discounts_section.dart';
import 'home_featured_partners_controller.dart';
import 'home_featured_partners_section.dart';
import '../../partners/presentation/partners_screen.dart';
import '../../store/presentation/store_screen.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../auth/presentation/guest_gate.dart';
import '../../get_card/presentation/get_card_sheet.dart';
import '../../../core/localization/jovx_daily_reward_strings.dart';
import '../../../core/localization/jovx_l10n.dart';

class HomeScreen extends StatefulWidget {
  final JovxController controller;
  final ValueChanged<int>? onSelectTab;

  const HomeScreen({super.key, required this.controller, this.onSelectTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Stopwatch _screenWatch = Stopwatch();
  late final nearby = HomeNearbyPartnersController(
    locate: () async {
      final position = await locateJovx();
      return (latitude: position.latitude, longitude: position.longitude);
    },
    // Kept for this run only; a saved position from older versions is
    // removed.
    useLocation: (position) => widget.controller.saveLocalLocation(
      position.latitude,
      position.longitude,
      remember: false,
    ),
    hasLocation: () => widget.controller.hasLocalLocation,
    openNearest: () {
      PartnersScreen.showNearestRequest.value = true;
      widget.onSelectTab?.call(1);
    },
  )..addListener(_nearbyChanged);
  final discounts = HomeDiscountsController();
  late final featuredPartners = HomeFeaturedPartnersController(
    position: _memberPosition(),
  );
  final homeAds = SponsoredAdsController(AdSlot.homeTop);
  String _lastAvatarUrl = '';
  HomeSavingsSnapshot? homeSavingsSnapshot;

  /// The controller's snapshot behind [homeSavingsSnapshot]: a newer one is shown too.
  SavingsSnapshot? _savingsShown;
  bool savingsLoading = false;
  bool savingsResolved = false;
  bool savingsStale = false;
  String savingsError = '';
  String? _lastSavingsIdentity;
  int _savingsEpoch = 0;

  @override
  void initState() {
    super.initState();
    _screenWatch.start();
    unawaited(discounts.load());
    unawaited(featuredPartners.load());
    unawaited(homeAds.load());
    _lastAvatarUrl = widget.controller.member?.avatarUrl ?? '';
    _lastSavingsIdentity = widget.controller.sessions.memberIdentity;
    widget.controller.addListener(_onControllerChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen',
        name: 'home.first_frame',
        durationMs: _screenWatch.elapsedMilliseconds,
      );
      if (!mounted) return;
      if (!widget.controller.loggedIn) return;
      // The featured partners' hearts: one small read, once the page shows.
      unawaited(widget.controller.partnerFavourites.load());
      // Home V2 paints the shell immediately, then resolves one coherent
      // savings snapshot after first frame so network work never competes
      // with session restore or catalog SWR.
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 700), () async {
          if (!mounted || !widget.controller.loggedIn) return;
          await _loadSavingsSnapshot();
        }),
      );
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 1800), () async {
          if (mounted && widget.controller.loggedIn) {
            await widget.controller.refreshPointsBalance();
          }
        }),
      );
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      unawaited(featuredPartners.moveTo(_memberPosition()));
      _lastSavingsIdentity = widget.controller.sessions.memberIdentity;
      homeSavingsSnapshot = null;
      savingsResolved = false;
      savingsStale = false;
      savingsLoading = false;
      _savingsEpoch++;
      if (widget.controller.loggedIn) unawaited(_loadSavingsSnapshot());
    }
  }

  /// Where the member is, when the app knows (taken only for this run of the
  /// app, when the member asks for the nearby partners). The featured partners
  /// request is the only thing that receives it from here.
  FeaturedPosition? _memberPosition() {
    final latitude = widget.controller.userLatitude;
    final longitude = widget.controller.userLongitude;
    if (latitude == null || longitude == null) return null;
    return (latitude: latitude, longitude: longitude);
  }

  void _onControllerChanged() {
    // A new position (or none any more) asks the featured partners again for
    // the distances; the strip keeps what it shows until the answer.
    unawaited(featuredPartners.moveTo(_memberPosition()));
    final avatarUrl = widget.controller.member?.avatarUrl ?? '';
    var changed = avatarUrl != _lastAvatarUrl;
    _lastAvatarUrl = avatarUrl;

    final identity = widget.controller.sessions.memberIdentity;
    final identityChanged = identity != _lastSavingsIdentity;
    if (identityChanged) {
      _lastSavingsIdentity = identity;
      homeSavingsSnapshot = null;
      savingsResolved = false;
      savingsStale = false;
      savingsError = '';
      savingsLoading = false;
      _savingsEpoch++;
      changed = true;
      if (widget.controller.loggedIn) {
        unawaited(_loadSavingsSnapshot());
        unawaited(widget.controller.partnerFavourites.load());
        unawaited(widget.controller.refreshPointsBalance());
      }
    }

    final savings = widget.controller.savingsSnapshot;
    if (!identityChanged && savings != null && savingsResolved && !savingsLoading && !identical(savings, _savingsShown)) {
      _savingsShown = savings;
      unawaited(_loadSavingsSnapshot());
    }

    if (changed && mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    discounts.dispose();
    featuredPartners.dispose();
    homeAds.dispose();
    nearby.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait<void>([
      discounts.load(),
      featuredPartners.load(),
      homeAds.load(),
      widget.controller.refreshMember(),
      widget.controller.refreshPointsBalance(),
      if (widget.controller.loggedIn)
        widget.controller.partnerFavourites.load(force: true),
      widget.controller.loadCatalog(force: true).then<void>((_) {}),
    ]);
    if (!mounted) return;
    if (widget.controller.loggedIn) {
      await Future.wait<void>([_loadSavingsSnapshot(manualRefresh: true)]);
    }
    if (!mounted) return;
    setState(() {});
  }

  void _nearbyChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _showNearest(Future<Object?> Function() action) async {
    final failure = await action();
    if (failure != null && mounted) showJovxLocationError(context, failure);
  }

  Future<void> _loadSavingsSnapshot({bool manualRefresh = false}) async {
    if (!widget.controller.loggedIn || savingsLoading) return;

    final epoch = _savingsEpoch;
    final identity = widget.controller.sessions.memberIdentity;
    savingsLoading = true;
    if (mounted) setState(() {});
    try {
      final fresh = await widget.controller.refreshSavings(
        force: manualRefresh,
      );
      if (fresh == null) throw StateError('SAVINGS_UNAVAILABLE');
      final coherent = HomeSavingsSnapshot.fromSavings(
        fresh,
        catalogPartners:
            widget.controller.catalog?.partners ?? const <PartnerSummary>[],
      );
      if (!mounted ||
          epoch != _savingsEpoch ||
          identity != widget.controller.sessions.memberIdentity)
        return;
      final refreshFailed = widget.controller.savingsError.isNotEmpty;
      setState(() {
        _savingsShown = fresh;
        homeSavingsSnapshot = coherent;
        savingsResolved = true;
        savingsStale = refreshFailed;
        savingsError = '';
      });
      if (manualRefresh && refreshFailed && mounted) {
        showJovxSnack(
          context,
          jovxL10n.homeSavingsStaleKept,
        );
      }
    } catch (_) {
      if (!mounted ||
          epoch != _savingsEpoch ||
          identity != widget.controller.sessions.memberIdentity)
        return;
      setState(() {
        savingsResolved = true;
        if (homeSavingsSnapshot == null) {
          savingsError = jovxL10n.savingsHistoryUpdateFailed;
        } else {
          // Keep only the last successful in-memory snapshot. Never fall back
          // to MemberSnapshot.savings because it refreshes independently.
          savingsStale = true;
          savingsError = '';
        }
      });
      if (manualRefresh && homeSavingsSnapshot != null && mounted) {
        showJovxSnack(
          context,
          jovxL10n.homeSavingsStaleKept,
        );
      }
    } finally {
      if (epoch == _savingsEpoch) {
        savingsLoading = false;
        if (mounted) setState(() {});
      }
    }
  }

  /// A visitor's tap on a member-only tile: the shared gate sheet.
  void _openGuestGate() =>
      unawaited(showGuestGateSheet(context, controller: widget.controller));

  void _openPartner(
    PartnerSummary partner, [
    String? springPartnerId,
    PartnerTier? tier,
  ]) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerDetailsScreen(
          controller: widget.controller,
          partner: partner,
          springPartnerId: springPartnerId,
          tier: tier,
          userLatitude: widget.controller.userLatitude,
          userLongitude: widget.controller.userLongitude,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final member = controller.member;
    final catalog = controller.catalog;
    final savings = homeSavingsSnapshot;
    final savingsInitialLoading =
        controller.loggedIn && !savingsResolved && savings == null;
    final savingsBusy =
        controller.loggedIn &&
        (savingsInitialLoading || (savingsLoading && savings == null));
    final savingsUnavailable =
        controller.loggedIn &&
        savingsResolved &&
        savings == null &&
        savingsError.isNotEmpty;
    final pointsBalance = controller.pointsBalance;
    final partnerSource = catalog?.partners ?? const <PartnerSummary>[];

    // The member bar (wordmark, account, bell) is pinned over the green card;
    // the card keeps the room under it, so its height is unchanged.
    return JovxBarOverGreen(
      child: RefreshIndicator(
        onRefresh: _refresh,
        color: JovxColors.emerald,
        backgroundColor: JovxColors.softWhite,
        child: ColoredBox(
          color: JovxColors.softWhite,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: HomeSavingsCard(
                  fullBleed: true,
                  topInset: MediaQuery.paddingOf(context).top,
                  header: const SizedBox(height: jovxMemberBarHeight),
                  personalSavings: savings?.personalSavings ?? 0,
                  familySavings: savings?.totalSavings ?? 0,
                  cardPrice: member?.cardPrice,
                  pointsBalance: pointsBalance,
                  showFamilyScope: !controller.isFamilyAccount,
                  pointsOfHolder: controller.isFamilyAccount,
                  hasActivity: savings?.hasActivity ?? false,
                  loading: savingsBusy,
                  unavailable: savingsUnavailable,
                  stale: savingsStale,
                  onSavingsTap: controller.loggedIn
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SavingsScreen(controller: controller),
                          ),
                        )
                      : _openGuestGate,
                  onPointsTap: controller.loggedIn
                      ? () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                PointsScreen(controller: controller),
                          ),
                        )
                      : _openGuestGate,
                ),
              ),
              SliverSafeArea(
                top: false,
                bottom: false,
                sliver: SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate.fixed([
                      const SizedBox(height: 16),
                      SponsoredAdBanner(
                        controller: homeAds,
                        padding: const EdgeInsets.only(bottom: 16),
                        onOpen: (ad) =>
                            openSponsoredAd(context, controller, ad),
                      ),
                      // Not the holder: one button, «احصل على البطاقة», that
                      // asks the staff on WhatsApp (owner decision 2026-12-19).
                      DailyRewardHomeCard(
                        onVisitorTap: controller.loggedIn
                            ? null
                            : () => unawaited(
                                showGetCardSheet(
                                  context,
                                  family: false,
                                  feature: JovxDailyRewardStrings.title,
                                ),
                              ),
                      ),
                      HomeDiscountsSection(
                        controller: discounts,
                        appController: controller,
                        onSeeAll: () {
                          StoreScreen.requestBiggestDiscount();
                          widget.onSelectTab?.call(2);
                        },
                      ),
                      HomeFeaturedPartnersSection(
                        controller: featuredPartners,
                        favourites: controller.partnerFavourites,
                        onSignedOutHeartTap: _openGuestGate,
                        catalogPartners: partnerSource,
                        onPartnerTap: _openPartner,
                        onSeeAll: () {
                          PartnersScreen.showFeaturedRequest.value = true;
                          widget.onSelectTab?.call(1);
                        },
                      ),
                      const SizedBox(height: 22),
                      HomeV3DiscoveryStrip(
                        locating: nearby.locating,
                        onShowNearest: () => _showNearest(nearby.showNearest),
                        onSeeAll: () => _showNearest(nearby.seeAll),
                      ),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
