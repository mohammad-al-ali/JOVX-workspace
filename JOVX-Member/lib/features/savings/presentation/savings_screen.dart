import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_savings_history_strings.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../cancellations/data/api_cancellation_repository.dart';
import '../../cancellations/domain/cancellation_repository.dart';
import '../../cancellations/presentation/cancellation_controller.dart';
import '../../cancellations/presentation/cancellation_requests_section.dart';
import '../data/api_savings_history_repository.dart';
import '../data/savings_repository.dart';
import '../domain/savings_history.dart';
import '../domain/savings_models.dart';
import 'savings_history_controller.dart';
import 'widgets/savings_hero.dart';
import 'widgets/savings_history_filters.dart';
import 'widgets/savings_transaction_card.dart';
import '../../../core/localization/jovx_l10n.dart';

typedef _S = JovxSavingsHistoryStrings;

/// The savings page: the green head with the totals, then the history the
/// server searches, filters, sorts and pages (owner decisions 2026-12-08).
class SavingsScreen extends StatefulWidget {
  final JovxController? controller;

  /// The history's source; the Spring API by default, tests pass their own.
  final SavingsHistoryRepository? history;

  /// The requests waiting for an answer; the Spring API by default.
  final CancellationRepository? cancellations;

  const SavingsScreen({super.key, this.controller, this.history, this.cancellations});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  final SavingsRepository repository = SavingsRepository();
  late final SavingsHistoryController history = SavingsHistoryController(
    widget.history ?? ApiSavingsHistoryRepository(),
  )..load();
  late final CancellationController cancellations = CancellationController(
    repository: widget.cancellations ?? const ApiCancellationRepository(),
  )..load();
  final search = TextEditingController();

  SavingsSnapshot? snapshot;
  bool loading = true;
  bool refreshing = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_controllerChanged);
    load();
  }

  @override
  void dispose() {
    widget.controller?.removeListener(_controllerChanged);
    history.dispose();
    cancellations.dispose();
    search.dispose();
    super.dispose();
  }

  void _controllerChanged() {
    if (mounted) setState(() {});
  }

  Future<void> load({bool refresh = false}) async {
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }
    error = '';
    if (mounted) setState(() {});

    try {
      final controller = widget.controller;
      if (controller != null) {
        snapshot = await controller.refreshSavings(force: refresh);
        if (snapshot == null) {
          error = controller.savingsError.isNotEmpty
              ? controller.savingsError
              : jovxL10n.savingsLoadFailed;
        }
      } else {
        snapshot = await repository.load();
      }
    } on JovxApiException catch (e) {
      error = savingsErrorText(e);
    } catch (_) {
      error = jovxL10n.savingsLoadFailed;
    } finally {
      loading = false;
      refreshing = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([load(refresh: true), history.load(), cancellations.load()]);
  }

  Future<void> _openFilters() async {
    final next = await showSavingsFilterSheet(
      context,
      history.query,
      today: history.today(),
    );
    if (next != null) await history.apply(next);
  }

  void _clearSearch() {
    search.clear();
    history.search('');
    history.searchNow();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final data = snapshot;
    // The page's own button, between the title and the bar's two icons.
    final refreshButton = JovxBrandCircleButton(
      tooltip: jovxL10n.commonRefresh,
      onPressed: refreshing ? null : _refreshAll,
      child: const Icon(Icons.refresh),
    );
    final daysRemaining =
        widget.controller?.member?.daysRemaining ?? data?.daysRemaining ?? 0;
    return Scaffold(
      body: JovxBarOverGreen(
        title: jovxL10n.savingsDetailsTitle,
        actions: [refreshButton],
        child: loading && data == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  JovxBrandTopPanel(
                    child: const JovxSkeletonBar(height: 150, radius: 20),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(JovxSpacing.md),
                    child: JovxSkeletonBar(height: 132, radius: 20),
                  ),
                ],
              )
            : RefreshIndicator(
                onRefresh: _refreshAll,
                child: ListenableBuilder(
                  listenable: history,
                  builder: (context, _) => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      0,
                      0,
                      0,
                      32 + MediaQuery.paddingOf(context).bottom,
                    ),
                    children: [
                      if (data != null)
                        SavingsHero(data: data, daysRemaining: daysRemaining)
                      else
                        const JovxBrandTopPanel(child: SizedBox()),
                      const SizedBox(height: 22),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CancellationRequestsSection(
                              controller: cancellations,
                              onAnswered: _refreshAll,
                            ),
                            if (error.isNotEmpty) ...[
                              _ErrorCard(message: error, onRetry: load),
                              const SizedBox(height: 12),
                            ],
                            const _SectionHeader(),
                            const SizedBox(height: 10),
                            SavingsSearchBar(
                              controller: search,
                              onChanged: (text) {
                                history.search(text);
                                setState(() {});
                              },
                              onSubmitted: history.searchNow,
                              onClear: _clearSearch,
                              filterCount: history.query.filterCount,
                              onFilter: _openFilters,
                            ),
                            const SizedBox(height: 8),
                            SavingsResultsLine(
                              query: history.query,
                              matching: history.matching,
                              loading: history.loading,
                              onChanged: history.apply,
                            ),
                            const SizedBox(height: 10),
                            ..._historyBody(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  List<Widget> _historyBody() {
    if (history.loading && history.rows.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(JovxSpacing.lg),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (history.failed && history.rows.isEmpty) {
      return [_ErrorCard(message: _S.loadFailed, onRetry: history.load)];
    }
    if (history.rows.isEmpty) {
      return [
        _EmptyHistory(text: history.query.isDefault ? _S.empty : _S.noMatch),
      ];
    }
    return [
      if (history.loading) const LinearProgressIndicator(minHeight: 2),
      for (final row in history.rows)
        SavingsTransactionCard(
          key: ValueKey('savings-row-${row.id}'),
          row: row,
        ),
      if (history.hasMore)
        Center(
          child: history.loadingMore
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                )
              : TextButton(
                  key: const Key('savings-load-more'),
                  onPressed: history.loadMore,
                  child: Text(_S.loadMore),
                ),
        ),
    ];
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: JovxColors.mintSoft,
          borderRadius: BorderRadius.circular(JovxRadii.sm),
        ),
        child: const Icon(
          Icons.receipt_long_outlined,
          color: JovxColors.emerald,
          size: 20,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          _S.title,
          style: TextStyle(
            color: JovxColors.evergreen,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _EmptyHistory extends StatelessWidget {
  final String text;
  const _EmptyHistory({required this.text});

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(JovxSpacing.lg),
      child: Column(
        children: [
          const Icon(
            Icons.receipt_long_outlined,
            color: JovxColors.emerald,
            size: 42,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            key: const Key('savings-empty'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: JovxColors.evergreen,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) =>
      JovxErrorState(message: message, onRetry: onRetry, retryLabel: _S.retry);
}
