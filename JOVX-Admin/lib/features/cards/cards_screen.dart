import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_load_problem.dart';
import '../../widgets/admin_widgets.dart';
import 'card_scanner_screen.dart';
import 'card_stock_providers.dart';
import 'domain/card_stock.dart';
import 'presentation/card_entry_dialog.dart';
import 'presentation/card_stock_row.dart';
import 'presentation/card_strings.dart';
import 'presentation/cards_controller.dart';

/// The printed-card stock on `GET /admin/member-cards`: search and status on
/// the server, and the registration of one card (scanned or typed).
class CardsScreen extends StatefulWidget {
  const CardsScreen({super.key, this.cards, this.canWrite = true});

  /// Tests pass their own; otherwise the Spring repository from the scope.
  final CardStockRepository? cards;
  final bool canWrite;
  @override
  State<CardsScreen> createState() => CardsScreenState();
}

class CardsScreenState extends State<CardsScreen> {
  final search = TextEditingController();
  late final CardsController controller = CardsController(
    widget.cards ??
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(cardStockRepositoryProvider),
  )..addListener(_changed);
  bool _entering = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Kept for parents that refresh the embedded list.
  Future<void> load() async {
    if (mounted) await controller.load(search.text);
  }

  Future<void> scan() => _enter(scanFirst: true);

  Future<void> manual() => _enter(scanFirst: false);

  /// Opens the entry form (with the scanned code, or empty for typing) and
  /// registers what the staff member confirms.
  Future<void> _enter({required bool scanFirst}) async {
    if (_entering || !widget.canWrite) return;
    setState(() => _entering = true);
    try {
      var code = '';
      if (scanFirst) {
        final value = await Navigator.push<String>(
          context,
          MaterialPageRoute(builder: (_) => const CardScannerScreen()),
        );
        code = value?.trim() ?? '';
        // The scanner was closed without a code.
        if (!mounted || code.isEmpty) return;
      }
      final entry = await showDialog<CardEntry>(
        context: context,
        builder: (_) => CardEntryDialog(
          code: code,
          batchLabel: controller.lastBatchLabel,
        ),
      );
      if (mounted && entry != null) await _register(entry);
    } finally {
      if (mounted) setState(() => _entering = false);
    }
  }

  Future<void> _register(CardEntry entry) async {
    final outcome = await controller.register(
      batchLabel: entry.batchLabel,
      code: entry.code,
      query: search.text,
    );
    if (!mounted) return;
    final refused = controller.registrationFailure;
    if (outcome != null) {
      showAdminSnack(
        context,
        CardStrings.registered(outcome),
        error: outcome == CardRegistration.invalid,
      );
    } else if (refused != null) {
      showAdminSnack(
        context,
        CardStrings.registrationFailure(refused),
        error: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final failure = c.failure;
    final error = failure == null ? '' : CardStrings.loadFailure(failure);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => load(),
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: CardStrings.searchLabel,
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: CardStrings.clearSearch,
                          onPressed: () {
                            search.clear();
                            load();
                          },
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: AdminSpace.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final status in const [
                      null,
                      CardStatus.inStock,
                      CardStatus.assigned,
                      CardStatus.suspended,
                    ])
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: ChoiceChip(
                          label: Text(
                            status == null
                                ? CardStrings.all
                                : CardStrings.counted(
                                    CardStrings.status(status),
                                    c.counts[status],
                                  ),
                          ),
                          selected: c.filter == status,
                          onSelected: (_) => c.show(status, search.text),
                        ),
                      ),
                  ],
                ),
              ),
              if (widget.canWrite) ...[
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _entering || c.saving ? null : scan,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text(CardStrings.addByScan),
                    ),
                    OutlinedButton.icon(
                      onPressed: _entering || c.saving ? null : manual,
                      icon: const Icon(Icons.keyboard_alt_outlined),
                      label: const Text(CardStrings.addByHand),
                    ),
                  ],
                ),
                if (c.saving) const LinearProgressIndicator(),
                const SizedBox(height: AdminSpace.xs),
                Text(
                  CardStrings.stockNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        if (c.loading && c.cards.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        if (error.isNotEmpty && c.cards.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: Text(error)),
                TextButton(
                  onPressed: c.loading ? null : load,
                  child: const Text(CardStrings.retry),
                ),
              ],
            ),
          ),
        Expanded(
          child: c.loading && c.cards.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: load,
                  child: c.cards.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            if (error.isNotEmpty)
                              AdminLoadProblem(message: error, onRetry: load)
                            else
                              const EmptyState(CardStrings.empty),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                          itemCount: c.cards.length + (c.moreOnServer ? 1 : 0),
                          itemBuilder: (context, index) =>
                              index == c.cards.length
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  child: Text(
                                    CardStrings.newestOnly,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                )
                              : CardStockRow(
                                  key: ValueKey(c.cards[index].id),
                                  card: c.cards[index],
                                ),
                        ),
                ),
        ),
      ],
    );
  }
}
