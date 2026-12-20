import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/localization/jovx_partner_wallet_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_brand_stats.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../domain/partner_topup_whatsapp.dart';
import '../domain/partner_wallet_repository.dart';
import 'partner_home_controller.dart';
import 'partner_wallet_controller.dart';
import 'partner_wallet_request_sheet.dart';

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerHomeStrings.forbidden,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerWalletStrings.loadFailed,
};

String _date(DateTime? at) {
  if (at == null) return '';
  final d = at.toUtc().add(const Duration(hours: 3));
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}/${two(d.month)}/${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

/// The wallet tab: balance on the green head, the two requests the account may send,
/// then the requests and the ledger the server returned.
class PartnerWalletScreen extends StatelessWidget {
  const PartnerWalletScreen({super.key, required this.controller, this.openWhatsApp});

  final PartnerWalletController controller;

  /// Opens a link outside the app. Defaults to the system's WhatsApp.
  final Future<bool> Function(Uri link)? openWhatsApp;

  Future<void> _open(BuildContext context, PartnerWallet w, PartnerWalletRequestKind kind) async {
    final sent = await showPartnerWalletRequestSheet(context, controller: controller, wallet: w, kind: kind);
    if (sent == null || !context.mounted) return;
    if (kind == PartnerWalletRequestKind.refund) {
      showJovxSnack(context, JovxPartnerWalletStrings.refundSent);
      return;
    }
    // The request is with the administration; payment and agreement continue on WhatsApp.
    final fresh = controller.wallet.value ?? w;
    final link = PartnerTopupWhatsApp.link(fresh.topupWhatsappPhone, partnerName: fresh.partnerName, points: sent);
    var opened = false;
    if (link != null) {
      try {
        opened = await (openWhatsApp ?? (uri) => launchUrl(uri, mode: LaunchMode.externalApplication))(link);
      } catch (_) {}
    }
    if (!context.mounted) return;
    showJovxSnack(
      context,
      link == null
          ? JovxPartnerWalletStrings.topupSentNoWhatsapp
          : opened
          ? JovxPartnerWalletStrings.topupSent
          : JovxPartnerWalletStrings.topupSentWhatsappFailed,
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final section = controller.wallet;
      final w = section.value;
      return JovxBarOverGreen(
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
            children: [
              JovxBrandTopPanel(child: _Head(wallet: w, loading: section.loading, onOpen: (k) => _open(context, w!, k))),
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: w == null
                    ? (section.failed
                          ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.load)
                          : const JovxSkeletonBar(height: 160, radius: 18))
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (section.failed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: JovxErrorState(
                                message: _failureText(section.failure!),
                                onRetry: controller.load,
                                layout: JovxErrorLayout.banner,
                              ),
                            ),
                          if (w.frozen)
                            const _Notice(JovxPartnerWalletStrings.frozen, key: Key('wallet-frozen'))
                          else if (w.low)
                            _Notice(
                              JovxPartnerWalletStrings.low(JovxCurrency.format(w.lowBalanceThreshold)),
                              key: const Key('wallet-low'),
                            ),
                          const _Title(JovxPartnerWalletStrings.requestsTitle),
                          const SizedBox(height: 10),
                          _Requests(requests: w.requests),
                          const SizedBox(height: 22),
                          const _Title(JovxPartnerWalletStrings.ledgerTitle),
                          const SizedBox(height: 10),
                          _Ledger(entries: w.ledger),
                        ],
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Head extends StatelessWidget {
  const _Head({required this.wallet, required this.loading, required this.onOpen});
  final PartnerWallet? wallet;
  final bool loading;
  final void Function(PartnerWalletRequestKind) onOpen;

  @override
  Widget build(BuildContext context) {
    final w = wallet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const JovxBrandLabel(JovxPartnerWalletStrings.balanceLabel),
        const SizedBox(height: 6),
        if (w != null)
          JovxBrandAmount(
            key: const Key('wallet-balance'),
            value: JovxCurrency.format(w.balance),
            unit: JovxPartnerWalletStrings.pointsUnit,
            size: 44,
          )
        else
          const JovxSkeletonBar(height: 48, radius: 12),
        const SizedBox(height: 4),
        Text(
          JovxPartnerWalletStrings.pointValue,
          style: JovxTypography.caption.copyWith(color: JovxColors.brandCream.withValues(alpha: .75)),
        ),
        if (w != null && w.held > 0)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              JovxPartnerWalletStrings.held(JovxCurrency.format(w.held)),
              key: const Key('wallet-held'),
              style: JovxTypography.label.copyWith(color: JovxColors.brandGold),
            ),
          ),
        if (w != null && !w.frozen && (w.canRequestTopup || w.canRequestRefund)) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              if (w.canRequestTopup)
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('wallet-topup'),
                    onPressed: () => onOpen(PartnerWalletRequestKind.topup),
                    icon: const Icon(Icons.add_card_rounded, size: 20),
                    label: const Text(JovxPartnerWalletStrings.requestTopup),
                    style: FilledButton.styleFrom(
                      backgroundColor: JovxColors.brandGold,
                      foregroundColor: JovxColors.evergreen,
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
              if (w.canRequestTopup && w.canRequestRefund) const SizedBox(width: 10),
              if (w.canRequestRefund)
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('wallet-refund'),
                    onPressed: w.balance > 0 ? () => onOpen(PartnerWalletRequestKind.refund) : null,
                    icon: const Icon(Icons.payments_outlined, size: 20),
                    label: const Text(JovxPartnerWalletStrings.requestRefund),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: JovxColors.brandCream,
                      disabledForegroundColor: JovxColors.brandCream.withValues(alpha: .4),
                      side: BorderSide(color: JovxColors.brandCream.withValues(alpha: .6)),
                      minimumSize: const Size.fromHeight(46),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 20));
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: JovxColors.warmSoft, borderRadius: BorderRadius.circular(JovxRadii.md)),
    child: Row(
      children: [
        const Icon(Icons.info_outline_rounded, color: JovxColors.evergreen),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: JovxTypography.body)),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: JovxColors.lightGray),
      boxShadow: JovxShadows.soft,
    ),
    child: Column(
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
          c,
        ],
      ],
    ),
  );
}

class _Requests extends StatelessWidget {
  const _Requests({required this.requests});
  final List<PartnerWalletRequest> requests;

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return const JovxEmptyState(icon: Icons.inbox_outlined, title: JovxPartnerWalletStrings.requestsEmpty);
    }
    return _Card(
      children: [
        for (final q in requests)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  q.kind == PartnerWalletRequestKind.topup ? Icons.south_west_rounded : Icons.north_east_rounded,
                  color: JovxColors.emerald,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${q.kind == PartnerWalletRequestKind.topup ? JovxPartnerWalletStrings.requestTopup : JovxPartnerWalletStrings.requestRefund} '
                        '${JovxCurrency.format(q.amount)} · ${methodLabel(q.method)}',
                        style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          _date(q.createdAt),
                          if (q.reference.isNotEmpty) q.reference,
                          if (q.decisionReason.isNotEmpty) JovxPartnerWalletStrings.reason(q.decisionReason),
                          if (q.payoutMethod != null && q.status == PartnerWalletRequestStatus.approved)
                            JovxPartnerWalletStrings.payout(methodLabel(q.payoutMethod!)),
                        ].where((e) => e.isNotEmpty).join(' · '),
                        style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                      ),
                    ],
                  ),
                ),
                JovxStatusPill(
                  label: JovxPartnerWalletStrings.statuses[q.status.name]!,
                  kind: switch (q.status) {
                    PartnerWalletRequestStatus.approved => JovxStatusKind.success,
                    PartnerWalletRequestStatus.rejected => JovxStatusKind.danger,
                    PartnerWalletRequestStatus.pending => JovxStatusKind.gold,
                  },
                  fontSize: 11,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Ledger extends StatelessWidget {
  const _Ledger({required this.entries});
  final List<PartnerLedgerEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const JovxEmptyState(icon: Icons.receipt_long_outlined, title: JovxPartnerWalletStrings.ledgerEmpty);
    }
    return _Card(
      children: [
        for (final m in entries)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(JovxPartnerWalletStrings.kinds[m.kind.name]!, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                      Text(_date(m.createdAt), style: JovxTypography.caption.copyWith(color: JovxColors.gray)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${m.delta > 0 ? '+' : ''}${JovxCurrency.format(m.delta)}',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(fontWeight: FontWeight.w800, color: m.delta > 0 ? JovxColors.success : JovxColors.error),
                    ),
                    Text(
                      JovxCurrency.format(m.balanceAfter),
                      style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
