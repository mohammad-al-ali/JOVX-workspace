import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../notifications/refresh_after_push.dart';
import '../domain/partner_wallets.dart';
import '../partner_wallets_providers.dart';
import 'partner_wallet_screen.dart';
import 'partner_wallet_strings.dart';
import 'wallet_request_card.dart';
import 'wallet_request_review.dart';
import 'wallet_requests_controller.dart';

/// The top-up or refund requests that wait for the administration, on
/// `GET /admin/wallets/requests?status=PENDING` and its approve / reject.
class WalletRequestsScreen extends ConsumerStatefulWidget {
  const WalletRequestsScreen({super.key, required this.kind});

  final WalletRequestKind kind;

  @override
  ConsumerState<WalletRequestsScreen> createState() =>
      _WalletRequestsScreenState();
}

class _WalletRequestsScreenState extends ConsumerState<WalletRequestsScreen>
    with RefreshAfterPush {
  late final WalletRequestsController controller;

  @override
  void initState() {
    super.initState();
    controller = WalletRequestsController(
      ref.read(partnerWalletRepositoryProvider),
      widget.kind,
    )..load();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  void refreshAfterPush() {
    // An approval on its way answers for the list itself.
    if (!controller.busy) controller.load();
  }

  Future<void> _openWallet(WalletRequest request) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PartnerWalletScreen(
          partnerId: request.partnerId,
          partnerName: request.partnerName,
        ),
      ),
    );
    if (mounted) await controller.load();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      final idle = !c.loading && !c.busy;
      return Scaffold(
        appBar: AppBar(
          title: Text(PartnerWalletStrings.requestsTitle(widget.kind)),
        ),
        body: _body(c, idle),
      );
    },
  );

  Widget _body(WalletRequestsController c, bool idle) {
    final failure = c.failure;
    if (!c.loaded) {
      return failure == null
          ? const Center(child: CircularProgressIndicator())
          : AdminLoadProblem(
              message: PartnerWalletStrings.failure(failure),
              onRetry: c.loading ? null : c.load,
            );
    }
    return RefreshIndicator(
      onRefresh: c.load,
      child: ListView(
        padding: const EdgeInsets.all(AdminSpace.md),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (c.loading) const LinearProgressIndicator(),
          if (failure != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AdminSpace.xs),
              child: Text(
                PartnerWalletStrings.stale(
                  PartnerWalletStrings.failure(failure),
                ),
                style: const TextStyle(color: AdminPalette.warning),
              ),
            ),
          Text(
            PartnerWalletStrings.requestsIntro(widget.kind),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AdminSpace.xs),
          if (c.requests.isEmpty)
            EmptyState(PartnerWalletStrings.requestsEmpty(widget.kind)),
          for (final request in c.requests)
            WalletRequestCard(
              request: request,
              deciding: c.decidingId == request.id,
              onApprove: idle
                  ? () => reviewWalletRequest(
                      context,
                      c,
                      request,
                      approve: true,
                    )
                  : null,
              onReject: idle
                  ? () => reviewWalletRequest(
                      context,
                      c,
                      request,
                      approve: false,
                    )
                  : null,
              onOpenWallet: idle && request.partnerId.isNotEmpty
                  ? () => _openWallet(request)
                  : null,
            ),
        ],
      ),
    );
  }
}
