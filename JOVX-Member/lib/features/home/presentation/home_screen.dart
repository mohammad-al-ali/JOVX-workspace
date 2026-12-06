import '../../../core/location/jovx_location.dart';
import 'home_savings_card.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/design/jovx_colors.dart';
import '../../catalog/data/catalog_repository.dart';
import '../../daily_rewards/presentation/daily_reward_home_card.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../../ads/domain/sponsored_ads.dart';
import '../../ads/presentation/sponsored_ad_banner.dart';
import '../../ads/presentation/sponsored_ad_destination.dart';
import '../../ads/presentation/sponsored_ads_controller.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/domain/partner_experience_utils.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../../points/presentation/points_screen.dart';
import '../../savings/presentation/savings_screen.dart';
import '../domain/home_savings_snapshot.dart';
import 'home_v3_widgets.dart';
import 'home_discounts_controller.dart';
import 'home_discounts_section.dart';
import 'home_featured_partners_controller.dart';
import 'home_featured_partners_section.dart';
import '../../partners/presentation/partners_screen.dart';
import '../../store/presentation/store_controller.dart';
import '../../../core/widgets/jovx_snack.dart';

class HomeScreen extends StatefulWidget {
  final JovxController controller;
  final ValueChanged<int>? onSelectTab;

  const HomeScreen({super.key, required this.controller, this.onSelectTab});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Stopwatch _screenWatch = Stopwatch();
  bool locating = false;
  late JovxStoreController offersStore;
  final discounts = HomeDiscountsController();
  final featuredPartners = HomeFeaturedPartnersController();
  final homeAds = SponsoredAdsController(AdSlot.homeTop);
  String _lastAvatarUrl = '';
  HomeSavingsSnapshot? homeSavingsSnapshot;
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
    offersStore = JovxStoreController.shared(app: widget.controller);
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
      unawaited(offersStore.initialize());
      if (!widget.controller.loggedIn) return;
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
            await Future.wait<void>([
              widget.controller.loadExperience(),
              widget.controller.refreshPointsBalance(),
            ]);
          }
        }),
      );
    });
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      offersStore = JovxStoreController.shared(app: widget.controller);
      unawaited(offersStore.initialize());
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _lastSavingsIdentity = widget.controller.sessions.memberIdentity;
      homeSavingsSnapshot = null;
      savingsResolved = false;
      savingsStale = false;
      savingsLoading = false;
      _savingsEpoch++;
      if (widget.controller.loggedIn) unawaited(_loadSavingsSnapshot());
    }
  }

  void _onControllerChanged() {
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
        unawaited(widget.controller.loadExperience());
        unawaited(widget.controller.refreshPointsBalance());
      }
    }

    if (changed && mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    discounts.dispose();
    featuredPartners.dispose();
    homeAds.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait<void>([
      offersStore.loadCatalog(force: true),
      discounts.load(),
      featuredPartners.load(),
      homeAds.load(),
      widget.controller.refreshMember(),
      widget.controller.refreshPointsBalance(),
      widget.controller.loadExperience(force: true),
      widget.controller.loadCatalog(force: true).then<void>((_) {}),
    ]);
    if (!mounted) return;
    if (widget.controller.loggedIn) {
      await Future.wait<void>([_loadSavingsSnapshot(manualRefresh: true)]);
    }
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _locateNearby() async {
    if (locating) return;

    locating = true;
    setState(() {});

    try {
      final choice = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('استخدام الموقع'),
          content: const Text(
            'تذكّر موقعي: نحفظ آخر موقع على هذا الجهاز لعرض الشركاء القريبين عند العودة. لا يوجد تتبع بالخلفية. يمكنك تحديثه أو إلغاء حفظه هنا.\n'
            'لهذه المرة: نستخدم الموقع حتى إغلاق التطبيق فقط.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('رجوع'),
            ),
            if (widget.controller.rememberLocalLocation)
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'forget'),
                child: const Text('إلغاء حفظ الموقع'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, 'once'),
              child: const Text('لهذه المرة'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, 'remember'),
              child: const Text('تذكّر موقعي'),
            ),
          ],
        ),
      );
      if (!mounted || choice == null) return;
      if (choice == 'forget') {
        await widget.controller.forgetLocalLocation();
        return;
      }
      final position = await locateJovx();

      if (!mounted) return;
      await widget.controller.saveLocalLocation(
        position.latitude,
        position.longitude,
        remember: choice == 'remember',
      );
    } catch (error) {
      if (mounted) showJovxLocationError(context, error);
    } finally {
      locating = false;
      if (mounted) setState(() {});
    }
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
        homeSavingsSnapshot = coherent;
        savingsResolved = true;
        savingsStale = refreshFailed;
        savingsError = '';
      });
      if (manualRefresh && refreshFailed && mounted) {
        showJovxSnack(
          context,
          'تعذر جلب بيانات أحدث. ما زالت آخر بيانات موثوقة ظاهرة.',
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
          savingsError = 'تعذر تحديث سجل التوفير حالياً.';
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
          'تعذر جلب بيانات أحدث. ما زالت آخر بيانات موثوقة ظاهرة.',
        );
      }
    } finally {
      if (epoch == _savingsEpoch) {
        savingsLoading = false;
        if (mounted) setState(() {});
      }
    }
  }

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
    final hasLocation =
        controller.userLatitude != null && controller.userLongitude != null;
    final discoveryRows = hasLocation
        ? partnerDiscoveryRows(
                source: partnerSource,
                filter: PartnerSmartFilter.nearby,
                favorites: const <String>{},
                query: '',
                category: 'الكل',
                latitude: controller.userLatitude,
                longitude: controller.userLongitude,
              )
              .where(
                (partner) =>
                    partner.name.trim().isNotEmpty &&
                    partnerDistanceKm(
                          partner,
                          latitude: controller.userLatitude,
                          longitude: controller.userLongitude,
                        ) !=
                        null,
              )
              .take(2)
              .toList(growable: false)
        : const <PartnerSummary>[];

    return RefreshIndicator(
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
                header: HomeV3Header(
                  onDark: true,
                  avatarUrl: member?.avatarUrl ?? '',
                  notificationBell: NotificationBell(
                    onDark: true,
                    controller: controller,
                    initialLoadDelay: const Duration(milliseconds: 1100),
                  ),
                  onProfileTap: () => widget.onSelectTab?.call(4),
                ),
                personalSavings: savings?.personalSavings ?? 0,
                familySavings: savings?.totalSavings ?? 0,
                cardPrice: member?.cardPrice,
                pointsBalance: pointsBalance,
                hasActivity: savings?.hasActivity ?? false,
                loading: savingsBusy,
                unavailable: savingsUnavailable,
                stale: savingsStale,
                onSavingsTap: controller.loggedIn
                    ? () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SavingsScreen(controller: controller),
                        ),
                      )
                    : null,
                onPointsTap: controller.loggedIn
                    ? () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PointsScreen(controller: controller),
                        ),
                      )
                    : null,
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
                      carousel: true,
                      padding: const EdgeInsets.only(bottom: 16),
                      onOpen: (ad) => openSponsoredAd(context, controller, ad),
                    ),
                    DailyRewardHomeCard(
                      key: ValueKey(
                        'daily-reward-${controller.sessions.memberIdentity}',
                      ),
                      controller: controller,
                    ),
                    HomeDiscountsSection(controller: discounts),
                    HomeFeaturedPartnersSection(
                      controller: featuredPartners,
                      app: controller,
                      catalogPartners: partnerSource,
                      onPartnerTap: _openPartner,
                      onSeeAll: () {
                        PartnersScreen.showAllRequest.value = true;
                        widget.onSelectTab?.call(1);
                      },
                    ),
                    const SizedBox(height: 22),
                    HomeV3DiscoveryStrip(
                      partners: discoveryRows,
                      locationReady: hasLocation,
                      loading: catalog == null && controller.catalogLoading,
                      unavailable:
                          catalog == null && controller.catalogError.isNotEmpty,
                      locating: locating,
                      latitude: controller.userLatitude,
                      longitude: controller.userLongitude,
                      onPartnerTap: _openPartner,
                      onSeeAll: () => widget.onSelectTab?.call(1),
                      onEnableLocation: _locateNearby,
                      favorites:
                          controller.experience?.favorites ?? const <String>{},
                      onFavoriteTap: (partner) async {
                        final saved = await controller.toggleFavorite(
                          partner.id,
                        );
                        if (!mounted ||
                            saved ||
                            controller.experienceError.isEmpty)
                          return;
                        showJovxSnack(context, controller.experienceError);
                      },
                    ),
                    if (hasLocation)
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: locating ? null : _locateNearby,
                          icon: const Icon(
                            Icons.edit_location_alt_outlined,
                            size: 18,
                          ),
                          label: Text(
                            controller.rememberLocalLocation
                                ? 'الموقع المحفوظ · تعديل'
                                : 'موقع هذه الجلسة · تعديل',
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
