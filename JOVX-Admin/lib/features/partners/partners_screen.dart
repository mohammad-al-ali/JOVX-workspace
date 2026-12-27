import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/admin_repository.dart';
import '../../widgets/admin_load_problem.dart';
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
import 'partner_list_card.dart';
import 'partner_tools_grid.dart';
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

  void clearFilters() {
    search.clear();
    _searchTimer?.cancel();
    list.query = '';
    list.status = null;
    unawaited(list.load(resetPage: true));
  }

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

  Widget _statusChoice(PartnerStatus? value, String label) => ChoiceChip(
    label: Text(label),
    selected: list.status == value,
    onSelected: (_) => unawaited(list.filterByStatus(value)),
  );

  Widget _search() => TextField(
    controller: search,
    textInputAction: TextInputAction.search,
    onChanged: _debouncedSearch,
    onSubmitted: (text) {
      _searchTimer?.cancel();
      unawaited(list.search(text));
    },
    decoration: const InputDecoration(
      labelText: PartnersScreenStrings.search,
      hintText: PartnersScreenStrings.searchHint,
      prefixIcon: Icon(Icons.search),
    ),
  );

  /// The list's own heading, with its main action beside it.
  Widget _listHeader() => Row(
    children: [
      Expanded(
        child: Text(
          PartnersScreenStrings.listTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      FilledButton.icon(
        onPressed: list.loading || list.failure != null ? null : create,
        icon: const Icon(Icons.add_business),
        label: const Text(PartnersScreenStrings.add),
      ),
    ],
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
            icon: const Icon(Icons.chevron_right),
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
            icon: const Icon(Icons.chevron_left),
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
          PartnerToolsGrid(
            repository: widget.repository,
            canReviewProducts: widget.canReviewProducts,
          ),
          const SizedBox(height: 16),
          _listHeader(),
          const SizedBox(height: 8),
          _search(),
          const SizedBox(height: 8),
          AdminFilterStrip(
            children: [
              _statusChoice(null, PartnersScreenStrings.all),
              for (final status in const [
                PartnerStatus.pending,
                PartnerStatus.active,
                PartnerStatus.suspended,
                PartnerStatus.terminated,
              ])
                _statusChoice(status, _listStrings.status(status)),
            ],
          ),
          if (filtered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: clearFilters,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text(PartnersScreenStrings.clearFilters),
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
