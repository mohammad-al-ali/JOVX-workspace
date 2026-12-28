import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/admin_repository.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_search_row.dart';
import '../../widgets/admin_widgets.dart';
import '../partner_file/presentation/partner_file_screen.dart';
import '../partner_registration/domain/partner_registration.dart';
import '../partner_registration/partner_registration_providers.dart';
import '../partner_registration/presentation/partner_create_screen.dart';
import '../partner_registration/presentation/partner_registration_strings.dart';
import '../partner_wallets/presentation/partner_wallet_screen.dart';
import '../partners_list/domain/partners_list.dart';
import '../partners_list/partners_list_providers.dart';
import '../partners_list/presentation/partners_list_controller.dart';
import '../partners_list/presentation/partners_list_strings.dart';
import 'partner_filter_sheet.dart';
import 'partner_list_card.dart';
import 'partner_tools_sheet.dart';
import 'partners_screen_strings.dart';

const _registrationStrings = PartnerRegistrationStrings();
const _listStrings = PartnersListStrings();

class PartnersScreen extends StatefulWidget {
  final AdminRepository repository;

  /// A status to start on ('pending_approval', 'active', 'suspended', 'terminated').
  final String initialStatus;

  /// The add-partner data source; defaults to the one in the app's provider scope.
  final PartnerRegistrationRepository? registration;

  /// The list's data source (Spring); defaults to the one in the provider scope.
  final PartnersListRepository? partnersList;

  /// Shows the entry to the partner product review; the server still decides.
  final bool canReviewProducts;

  /// The wallet page a partner's file links to; the Spring wallet when null.
  final PartnerPageBuilder? walletPage;

  const PartnersScreen({
    super.key,
    required this.repository,
    this.canReviewProducts = false,
    this.initialStatus = '',
    this.registration,
    this.partnersList,
    this.walletPage,
  });

  @override
  State<PartnersScreen> createState() => PartnersScreenState();
}

class PartnersScreenState extends State<PartnersScreen> {
  final search = TextEditingController();
  Timer? _searchTimer;
  late final PartnersListController list;

  @override
  void initState() {
    super.initState();
    final container = widget.partnersList == null || widget.registration == null
        ? ProviderScope.containerOf(context, listen: false)
        : null;
    list = PartnersListController(
      widget.partnersList ?? container!.read(partnersListRepositoryProvider),
      widget.registration ?? container!.read(partnerRegistrationRepositoryProvider),
    )..addListener(_changed);
    list.status = _statusOf(widget.initialStatus);
    list.load();
  }

  static PartnerStatus? _statusOf(String value) => switch (value) {
    'pending_approval' || 'pending' => PartnerStatus.pending,
    'active' => PartnerStatus.active,
    'suspended' => PartnerStatus.suspended,
    'terminated' => PartnerStatus.terminated,
    _ => null,
  };

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant PartnersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus == widget.initialStatus) return;
    unawaited(list.filterByStatus(_statusOf(widget.initialStatus)));
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    search.dispose();
    list.dispose();
    super.dispose();
  }

  Future<void> load() => list.load();

  void _debouncedSearch(String text) {
    _searchTimer?.cancel();
    list.searchPending();
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(list.search(text));
    });
  }

  void _clearSearch() {
    search.clear();
    _searchTimer?.cancel();
    unawaited(list.search(''));
  }

  Future<void> _chooseFilter() async {
    final chosen = await showPartnerFilterSheet(context, list.status);
    if (chosen != null && mounted) await list.filterByStatus(chosen.value);
  }

  void _openTools() => showPartnerTools(
    context,
    repository: widget.repository,
    canReviewProducts: widget.canReviewProducts,
    onAdd: create,
  );

  Future<void> _activate(ListedPartner partner) async {
    final failure = await list.activate(partner.id);
    if (!mounted) return;
    if (failure == null) {
      showAdminSnack(context, _listStrings.activated);
    } else {
      showAdminSnack(context, _listStrings.activationFailure(failure), error: true);
    }
  }

  PartnerRegistrationRepository get _registration =>
      widget.registration ??
      ProviderScope.containerOf(context, listen: false).read(partnerRegistrationRepositoryProvider);

  /// Opens the add-partner page, then the new partner's file when asked.
  Future<void> create() async {
    final outcome = await Navigator.push<PartnerCreateOutcome>(
      context,
      MaterialPageRoute(builder: (_) => PartnerCreateScreen(repository: _registration)),
    );
    if (outcome == null || !mounted) return;
    unawaited(load());
    final id = outcome.partnerId;
    if (id == null) return;
    if (outcome.openFile) {
      await _openFile(id, outcome.name);
    } else {
      showAdminSnack(context, _registrationStrings.created(outcome.name));
    }
  }

  Future<void> _openFile(String partnerId, String name) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerFileScreen(
          partnerId: partnerId,
          partnerName: name,
          walletPage: widget.walletPage ?? _walletPage,
        ),
      ),
    );
    if (changed == true && mounted) unawaited(load());
  }

  Widget _search() => AdminSearchRow(
    controller: search,
    hintText: PartnersScreenStrings.search,
    clearTooltip: PartnersScreenStrings.clearSearch,
    filterTooltip: PartnersScreenStrings.filterTooltip,
    onChanged: _debouncedSearch,
    onSubmitted: () {
      _searchTimer?.cancel();
      unawaited(list.search(search.text));
    },
    onClear: _clearSearch,
    filterCount: list.status == null ? 0 : 1,
    onFilter: _chooseFilter,
    toolsTooltip: PartnersScreenStrings.toolsTooltip,
    onTools: _openTools,
    toolsIcon: Icons.settings_outlined,
  );

  Widget _pagination() {
    if (list.page <= 1 && !list.hasMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 90),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filledTonal(
            tooltip: PartnersScreenStrings.previousPage,
            onPressed: list.page > 1 && !list.loading ? list.previousPage : null,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              PartnersScreenStrings.page(list.page),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton.filledTonal(
            tooltip: PartnersScreenStrings.nextPage,
            onPressed: list.hasMore && !list.loading ? list.nextPage : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = search.text.trim().isNotEmpty || list.status != null;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          _search(),
          // The filter in use, named and removable.
          if (list.status != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InputChip(
                label: Text(_listStrings.status(list.status!)),
                onDeleted: () => unawaited(list.filterByStatus(null)),
              ),
            ),
          if (list.failure != null)
            AdminLoadProblem(
              message: _listStrings.loadFailure(list.failure!),
              onRetry: list.loading ? null : load,
            ),
          if (list.loading) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 10),
          if (!list.loading && list.failure == null && list.items.isEmpty)
            EmptyState(
              filtered ? _listStrings.empty : PartnersScreenStrings.noPartners,
              icon: Icons.storefront_outlined,
            )
          else
            for (final partner in list.items)
              PartnerListCard(
                partner: partner,
                activating: list.isActivating(partner.id),
                onOpen: () => _openFile(partner.id, partner.name),
                onActivate: () => _activate(partner),
              ),
          _pagination(),
        ],
      ),
    );
  }
}

Widget _walletPage(String partnerId, String partnerName) =>
    PartnerWalletScreen(partnerId: partnerId, partnerName: partnerName);
