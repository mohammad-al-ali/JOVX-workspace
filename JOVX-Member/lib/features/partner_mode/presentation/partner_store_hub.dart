import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../partners/data/partner_directory_repository.dart';
import '../../partners/domain/partner_directory.dart';
import '../../partners/presentation/jovx_partner_card.dart';
import '../../partners/presentation/open_partner_store.dart';
import '../../partners/presentation/partner_details_screen.dart';
import '../domain/partner_store_repository.dart';
import 'partner_home_controller.dart';
import 'partner_store_controller.dart';
import 'partner_store_form_screen.dart';
import 'partner_product_form_screen.dart' show PartnerPickImage;
import 'partner_store_hours_sheet.dart';
import 'partner_store_logo.dart';
import 'partner_store_sections.dart';

/// «متجري»: one place for the partner's store. «إدارة المتجر» holds the store's settings as
/// separate cards under the store's card as customers see it in the partners page;
/// «كما يراه الزبائن» is the customers' own page for the store, the same screen they open.
class PartnerStoreHub extends StatefulWidget {
  const PartnerStoreHub({
    super.key,
    required this.appController,
    required this.controller,
    this.directory = const SpringPartnerDirectoryRepository(),
    this.resolve,
    this.locate,
    this.pickImage,
  });

  final JovxController appController;
  final PartnerStoreController controller;
  final PartnerDirectoryRepository directory;

  /// Replaces the lookup of the customers' page inputs, in tests.
  final Future<PartnerPageTarget?> Function(String storeId)? resolve;

  /// Reads the phone's position for «استخدم موقعي الحالي»; tests replace it.
  final PartnerLocate? locate;

  /// Picks the logo picture; tests replace the phone's picker.
  final PartnerPickImage? pickImage;

  @override
  State<PartnerStoreHub> createState() => _PartnerStoreHubState();
}

class _PartnerStoreHubState extends State<PartnerStoreHub> {
  PartnerPageTarget? _target;
  bool _targetLoading = false;
  bool _customerView = false;
  String? _resolvedFor;

  PartnerStoreController get _stores => widget.controller;

  @override
  void initState() {
    super.initState();
    _stores.addListener(_onStores);
    _stores.load();
  }

  @override
  void dispose() {
    _stores.removeListener(_onStores);
    super.dispose();
  }

  void _onStores() {
    final list = _stores.stores.value;
    final id = (list == null || list.isEmpty) ? null : list.first.id;
    if (id != null && id != _resolvedFor) _resolve(id);
  }

  Future<void> _resolve(String storeId) async {
    _resolvedFor = storeId;
    setState(() => _targetLoading = true);
    PartnerPageTarget? target;
    try {
      target = await (widget.resolve?.call(storeId) ??
          resolvePartnerPage(widget.appController, storeId, directory: widget.directory));
    } catch (_) {
      target = null;
    }
    if (!mounted) return;
    setState(() {
      _target = target;
      _targetLoading = false;
    });
  }

  Future<void> _refresh() async {
    _resolvedFor = null;
    await _stores.load();
  }

  Future<void> _edit(PartnerStore store) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerStoreFormScreen(controller: _stores, store: store, locate: widget.locate),
        ),
      ),
    );
    if (saved == true && mounted) {
      showJovxSnack(context, JovxPartnerStoreStrings.saved);
      _resolvedFor = null;
      _onStores();
    }
  }

  Future<void> _hours(PartnerStore store) async {
    final saved = await showPartnerStoreHoursSheet(context, controller: _stores, store: store);
    if (saved == true && mounted) showJovxSnack(context, JovxPartnerStoreStrings.hoursSaved);
  }

  String _failureText(PartnerHomeFailure failure) => switch (failure) {
    PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
    PartnerHomeFailure.forbidden => JovxPartnerStoreStrings.errors['FORBIDDEN']!,
    PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
    PartnerHomeFailure.other => JovxPartnerStoreStrings.loadFailed,
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: JovxColors.softWhite,
    appBar: JovxMemberBar(title: JovxPartnerHomeStrings.tabStore, showBack: false),
    body: ListenableBuilder(
      listenable: _stores,
      builder: (context, _) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: _Switch(customerView: _customerView, onChanged: (v) => setState(() => _customerView = v)),
          ),
          if (_customerView && _target != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: OutlinedButton.icon(
                key: const Key('hub-preview-member'),
                onPressed: _previewAsMember,
                icon: const Icon(Icons.person_outline_rounded, size: 18),
                label: Text(JovxPartnerStoreStrings.hubPreviewAsMember),
                style: OutlinedButton.styleFrom(
                  foregroundColor: JovxColors.evergreen,
                  minimumSize: const Size.fromHeight(44),
                ),
              ),
            ),
          Expanded(child: _customerView ? _customer() : _manage()),
        ],
      ),
    ),
  );

  Widget _customer() {
    final target = _target;
    if (target == null) {
      return _targetLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: JovxErrorState(message: JovxPartnerStoreStrings.hubNotPublic, onRetry: _refresh),
            );
    }
    return PartnerDetailsScreen(
      key: const Key('partner-storefront'),
      controller: widget.appController,
      partner: target.partner,
      springPartnerId: target.springPartnerId,
      tier: target.tier,
      userLatitude: widget.appController.userLatitude,
      userLongitude: widget.appController.userLongitude,
      initialTab: PartnerPageTab.store,
      embedded: true,
      viewer: PartnerPageViewer.owner,
    );
  }

  /// The page exactly as a member sees it, opened over the hub; its buttons do nothing.
  void _previewAsMember() {
    final target = _target;
    if (target == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerDetailsScreen(
            key: const Key('partner-member-preview'),
            controller: widget.appController,
            partner: target.partner,
            springPartnerId: target.springPartnerId,
            tier: target.tier,
            userLatitude: widget.appController.userLatitude,
            userLongitude: widget.appController.userLongitude,
            viewer: PartnerPageViewer.memberPreview,
          ),
        ),
      ),
    );
  }

  Widget _manage() {
    final section = _stores.stores;
    final stores = section.value;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (stores == null)
            section.failed
                ? JovxErrorState(message: _failureText(section.failure!), onRetry: _refresh)
                : const JovxSkeletonBar(height: 260, radius: 18)
          else ...[
            if (section.failed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: JovxErrorState(
                  message: _failureText(section.failure!),
                  onRetry: _refresh,
                  layout: JovxErrorLayout.banner,
                ),
              ),
            if (stores.isEmpty)
              JovxEmptyState(icon: Icons.storefront_outlined, title: JovxPartnerStoreStrings.empty)
            else ...[
              _card(),
              const SizedBox(height: 16),
              PartnerStoreSections(
                store: stores.first,
                onEdit: () => _edit(stores.first),
                onHours: () => _hours(stores.first),
                onChangeLogo: () => changeStoreLogo(context, _stores, stores.first, pickImage: widget.pickImage),
                onRemoveLogo: () => removeStoreLogo(context, _stores, stores.first),
              ),
            ],
          ],
        ],
      ),
    );
  }

  /// The store's card as the partners page draws it, with the tier's metal when it has one.
  Widget _card() {
    final target = _target;
    return Container(
      key: const Key('hub-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(JovxPartnerStoreStrings.hubCardTitle, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
            target == null && !_targetLoading
                ? JovxPartnerStoreStrings.hubNotPublic
                : JovxPartnerStoreStrings.hubCardHelp,
            style: JovxTypography.caption.copyWith(color: JovxColors.gray),
          ),
          if (target != null) ...[
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: JovxPartnerCard.widthFor(MediaQuery.sizeOf(context).width - 28),
                child: JovxPartnerCard(
                  partner: target.partner,
                  tier: target.tier,
                  discountPercent: target.partner.discount,
                  subtitle: target.partner.category,
                  onTap: () => setState(() => _customerView = true),
                ),
              ),
            ),
          ] else if (_targetLoading)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: JovxSkeletonBar(height: 180, radius: 18),
            ),
        ],
      ),
    );
  }
}

/// Two options under the bar: manage the store, or see it as customers do.
class _Switch extends StatelessWidget {
  const _Switch({required this.customerView, required this.onChanged});

  final bool customerView;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: JovxColors.mintSoft, borderRadius: BorderRadius.circular(JovxRadii.pill)),
    child: Row(
      children: [
        _Option(
          key: const Key('hub-manage'),
          label: JovxPartnerStoreStrings.hubManage,
          icon: Icons.tune_rounded,
          selected: !customerView,
          onTap: () => onChanged(false),
        ),
        _Option(
          key: const Key('hub-customer-view'),
          label: JovxPartnerStoreStrings.hubCustomerView,
          icon: Icons.visibility_outlined,
          selected: customerView,
          onTap: () => onChanged(true),
        ),
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  const _Option({super.key, required this.label, required this.icon, required this.selected, required this.onTap});

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? JovxColors.evergreen : Colors.transparent,
            borderRadius: BorderRadius.circular(JovxRadii.pill),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: selected ? Colors.white : JovxColors.evergreen),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: JovxTypography.label.copyWith(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : JovxColors.evergreen,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
