import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/localization/jovx_points_store_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_points_store_repository.dart';
import '../domain/points_store_repository.dart';
import '../../get_card/domain/get_card_contact.dart';
import '../../get_card/presentation/get_card_sheet.dart' show OpenWhatsApp;
import '../../points_banner/domain/points_banner.dart';
import '../../points_banner/presentation/points_banner_slot.dart';
import 'my_reservations_screen.dart';
import 'points_store_controller.dart';
import 'points_store_widgets.dart';

/// The points store («متجر النقاط»): the balance on top, then the products
/// administration offers. A card holder reserves; a family member and a visitor
/// see the products with the reserve action unavailable. The server decides
/// everything else and every refusal is shown as it gives it.
class PointsStoreScreen extends StatefulWidget {
  const PointsStoreScreen({
    super.key,
    required this.controller,
    this.repository,
    this.store,
    this.bannerRepository,
    this.cardContact,
    this.openWhatsApp,
  });

  final JovxController controller;

  /// Data source; the real one when null.
  final PointsStoreRepository? repository;

  /// The list state; made (and owned) by the screen when null.
  final PointsStoreController? store;

  /// Data sources of the banner under the balance card; the real ones when null.
  final PointsBannerRepository? bannerRepository;
  final CardContactRepository? cardContact;
  final OpenWhatsApp? openWhatsApp;

  @override
  State<PointsStoreScreen> createState() => _PointsStoreScreenState();
}

class _PointsStoreScreenState extends State<PointsStoreScreen> {
  late final PointsStoreRepository _repository = widget.repository ?? pointsStoreRepositoryFactory();
  late final PointsStoreController _store =
      widget.store ?? PointsStoreController(repository: _repository, onReserved: widget.controller.refreshPointsBalance);
  late final bool _ownsStore = widget.store == null;
  final _scroll = ScrollController();
  bool _confirming = false;

  PointsStoreAudience get _audience => PointsStoreAudience.of(widget.controller);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
    _store.load();
    if (widget.controller.loggedIn) widget.controller.refreshPointsBalance();
  }

  @override
  void dispose() {
    _scroll.dispose();
    if (_ownsStore) _store.dispose();
    super.dispose();
  }

  void _maybeLoadMore() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 400) _store.loadMore();
  }

  Future<void> _refresh() async {
    if (widget.controller.loggedIn) widget.controller.refreshPointsBalance();
    await _store.load(refresh: true);
  }

  Future<void> _reserve(PointsStoreProduct product) async {
    if (_confirming || _store.reservingId != null) return;
    _confirming = true;
    final bool confirmed;
    try {
      confirmed = await showJovxConfirm(
        context,
        title: JovxPointsStoreStrings.confirmTitle,
        body: '${JovxPointsStoreStrings.confirmBody(product.name, product.pointsPrice, product.pickupPlace)}\n'
            '${JovxPointsStoreStrings.confirmNoRefund}',
        confirmText: JovxPointsStoreStrings.confirmAction,
        cancelText: JovxPointsStoreStrings.confirmCancel,
      );
    } finally {
      _confirming = false;
    }
    if (!confirmed || !mounted) return;
    final result = await _store.reserve(product);
    if (!mounted) return;
    final reservation = result.reservation;
    if (reservation == null) {
      showJovxSnack(context, JovxPointsStoreStrings.reserveError(result.code ?? 'REQUEST_FAILED'));
      return;
    }
    await _showReserved(reservation, earlier: result.earlier);
  }

  Future<void> _showReserved(RewardReservation reservation, {bool earlier = false}) async {
    final openList = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const Key('points-store-reserved'),
        title: const Text(JovxPointsStoreStrings.reservedTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(JovxPointsStoreStrings.reservedBody(reservation.productName)),
            // The server returned a reservation an earlier attempt made: say when.
            if (earlier)
              PointsStoreInfoLine(
                key: const Key('points-store-reserved-earlier'),
                icon: Icons.schedule_outlined,
                text: JovxPointsStoreStrings.reservedOn(pointsStoreDate(reservation.reservedAt)),
              ),
            PointsStoreInfoLine(
              icon: Icons.event_available_outlined,
              text: '${JovxPointsStoreStrings.lastDay}: ${pointsStoreDate(reservation.lastDay)}',
            ),
            PointsStoreInfoLine(
              icon: Icons.place_outlined,
              text: '${JovxPointsStoreStrings.pickupPlace}: ${reservation.pickupPlace}',
            ),
            const SizedBox(height: JovxSpacing.sm),
            const PointsStoreNote(text: JovxPointsStoreStrings.pickupNote),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(JovxPointsStoreStrings.okay),
          ),
          FilledButton(
            key: const Key('points-store-reserved-open'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(JovxPointsStoreStrings.myReservations),
          ),
        ],
      ),
    );
    if (openList == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MyReservationsScreen(repository: _repository)),
      );
    }
  }

  void _openReservations() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => MyReservationsScreen(repository: _repository)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_store, widget.controller]),
      builder: (context, _) {
        final audience = _audience;
        return Scaffold(
          appBar: JovxMemberBar(
            title: JovxPointsStoreStrings.title,
            actions: [
              if (audience == PointsStoreAudience.holder)
                IconButton(
                  key: const Key('points-store-open-reservations'),
                  tooltip: JovxPointsStoreStrings.myReservations,
                  onPressed: _openReservations,
                  icon: const Icon(Icons.inventory_2_outlined),
                ),
            ],
          ),
          body: _body(audience),
        );
      },
    );
  }

  Widget _body(PointsStoreAudience audience) {
    final store = _store;
    if (store.loading) {
      return const Padding(
        padding: EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            JovxSkeletonBar(height: 110, radius: 22),
            SizedBox(height: 14),
            JovxSkeletonBar(height: 120, radius: 20),
            SizedBox(height: 10),
            JovxSkeletonBar(height: 120, radius: 20),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (store.refreshing) const LinearProgressIndicator(),
          _header(audience),
          const SizedBox(height: JovxSpacing.md),
          if (store.loadError != null && store.products.isEmpty)
            JovxErrorState(
              key: const Key('points-store-error'),
              title: JovxPointsStoreStrings.loadFailedTitle,
              message: JovxPointsStoreStrings.loadError(store.loadError!),
              retryLabel: JovxPointsStoreStrings.retry,
              onRetry: () => store.load(),
            )
          else if (store.products.isEmpty)
            const JovxEmptyState(
              key: Key('points-store-empty'),
              icon: Icons.card_giftcard_rounded,
              title: JovxPointsStoreStrings.emptyTitle,
              subtitle: JovxPointsStoreStrings.emptyBody,
            )
          else ...[
            for (final product in store.products)
              Padding(
                padding: const EdgeInsets.only(bottom: JovxSpacing.sm),
                child: _ProductCard(
                  key: ValueKey('points-product-${product.id}'),
                  product: product,
                  canReserve: audience.canReserve,
                  reserving: store.reservingId == product.id,
                  locked: store.reservingId != null,
                  onReserve: () => _reserve(product),
                ),
              ),
            if (store.loadingMore)
              const Padding(
                padding: EdgeInsets.all(JovxSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (store.moreError != null)
              TextButton(
                key: const Key('points-store-more-retry'),
                onPressed: store.loadMore,
                child: const Text(JovxPointsStoreStrings.moreFailed),
              )
            else if (store.hasMore)
              TextButton(
                key: const Key('points-store-more'),
                onPressed: store.loadMore,
                child: const Text(JovxPointsStoreStrings.loadMore),
              ),
          ],
        ],
      ),
    );
  }

  Widget _header(PointsStoreAudience audience) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A visitor has no balance to show.
        if (audience != PointsStoreAudience.visitor) _balanceCard(audience),
        if (audience != PointsStoreAudience.visitor)
          PointsBannerSlot(
            familyMember: audience == PointsStoreAudience.family,
            repository: widget.bannerRepository,
            cardContact: widget.cardContact,
            openWhatsApp: widget.openWhatsApp,
          ),
        if (audience == PointsStoreAudience.family) ...[
          const SizedBox(height: JovxSpacing.sm),
          const PointsStoreNote(key: Key('points-store-viewer-note'), text: JovxPointsStoreStrings.familyViewerNote),
        ],
        if (audience == PointsStoreAudience.visitor)
          const PointsStoreNote(key: Key('points-store-viewer-note'), text: JovxPointsStoreStrings.visitorViewerNote),
      ],
    );
  }

  Widget _balanceCard(PointsStoreAudience audience) {
    return Container(
      key: const Key('points-store-balance'),
      padding: const EdgeInsets.all(JovxSpacing.md),
      decoration: BoxDecoration(
        color: JovxColors.evergreen,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
      ),
      child: Row(
        children: [
          const Icon(Icons.stars_rounded, color: Color(0xFFFFE8B9), size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  audience == PointsStoreAudience.family
                      ? JovxFamilyStrings.holderBalanceLabel
                      : JovxPointsStoreStrings.balanceLabel,
                  style: const TextStyle(color: JovxColors.mint, fontSize: 12),
                ),
                if (audience == PointsStoreAudience.family)
                  const Text(
                    JovxFamilyStrings.pointsGoToHolder,
                    key: Key('points-store-holder-note'),
                    style: TextStyle(color: JovxColors.mint, fontSize: 11),
                  ),
                Text(
                  JovxCurrency.formatNumber(widget.controller.pointsBalance),
                  key: const Key('points-store-balance-value'),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    super.key,
    required this.product,
    required this.canReserve,
    required this.reserving,
    required this.locked,
    required this.onReserve,
  });

  final PointsStoreProduct product;
  final bool canReserve;
  final bool reserving;

  /// Some reservation is running: no button starts another.
  final bool locked;
  final VoidCallback onReserve;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PointsStoreImage(url: product.imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: JovxColors.evergreen),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.stars_rounded, size: 18, color: JovxColors.warmAccent),
                        const SizedBox(width: 4),
                        Text(
                          JovxPointsStoreStrings.points(product.pointsPrice),
                          key: const Key('points-product-price'),
                          style: const TextStyle(fontWeight: FontWeight.w700, color: JovxColors.charcoal),
                        ),
                      ],
                    ),
                    PointsStoreInfoLine(
                      icon: Icons.place_outlined,
                      text: '${JovxPointsStoreStrings.pickupPlace}: ${product.pickupPlace}',
                    ),
                    PointsStoreInfoLine(
                      icon: Icons.schedule_outlined,
                      text: JovxPointsStoreStrings.pickupMonths(product.pickupMonths),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canReserve) ...[
            const SizedBox(height: 10),
            FilledButton(
              key: const Key('points-product-reserve'),
              onPressed: locked ? null : onReserve,
              child: reserving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text(JovxPointsStoreStrings.reserve),
            ),
          ],
        ],
      ),
    );
  }
}
