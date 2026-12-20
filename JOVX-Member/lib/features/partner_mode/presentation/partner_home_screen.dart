import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import '../../../core/widgets/jovx_brand_stats.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import 'partner_home_controller.dart';

String _failureText(PartnerHomeFailure failure) => switch (failure) {
  PartnerHomeFailure.signedOut => JovxPartnerHomeStrings.sessionEnded,
  PartnerHomeFailure.forbidden => JovxPartnerHomeStrings.forbidden,
  PartnerHomeFailure.network => JovxPartnerHomeStrings.network,
  PartnerHomeFailure.other => JovxPartnerHomeStrings.loadFailed,
};

/// The partner's home: the wallet balance on the green head, then the sales summary
/// for today / 7 / 30 days, the best sellers and the latest sales. Everything is read
/// from the server; the phone only formats it.
class PartnerHomeScreen extends StatelessWidget {
  const PartnerHomeScreen({super.key, required this.controller});

  final PartnerHomeController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => JovxBarOverGreen(
      child: RefreshIndicator(
        onRefresh: controller.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
          children: [
            JovxBrandTopPanel(child: _WalletHead(controller: controller)),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _SectionTitle(JovxPartnerHomeStrings.summaryTitle),
                  const SizedBox(height: 10),
                  _PeriodPills(selected: controller.days, onSelected: controller.selectDays),
                  const SizedBox(height: 12),
                  _SummaryGrid(controller: controller),
                  const SizedBox(height: 22),
                  const _SectionTitle(JovxPartnerHomeStrings.topProductsTitle),
                  const SizedBox(height: 10),
                  _TopProducts(controller: controller),
                  const SizedBox(height: 22),
                  const _SectionTitle(JovxPartnerHomeStrings.recentTitle),
                  const SizedBox(height: 10),
                  _RecentSales(controller: controller),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: JovxTypography.h2.copyWith(color: JovxColors.evergreen, fontSize: 20));
}

/// The green head: who the partner is and the wallet's points balance.
class _WalletHead extends StatelessWidget {
  const _WalletHead({required this.controller});
  final PartnerHomeController controller;

  @override
  Widget build(BuildContext context) {
    final header = controller.header.value;
    final wallet = controller.wallet;
    final balance = wallet.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (header != null) ...[
          Text(
            header.partnerName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: JovxTypography.h2.copyWith(color: JovxColors.brandCream, fontSize: 20),
          ),
          if (header.storeName.isNotEmpty && header.storeName != header.partnerName)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                header.storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: JovxTypography.body.copyWith(color: JovxColors.brandCream.withValues(alpha: .8), fontSize: 13),
              ),
            ),
          const SizedBox(height: 16),
        ] else
          const SizedBox(height: 4),
        const JovxBrandLabel(JovxPartnerHomeStrings.walletLabel),
        const SizedBox(height: 6),
        if (balance != null)
          JovxBrandAmount(value: JovxCurrency.format(balance.balance), unit: JovxPartnerHomeStrings.pointsUnit)
        else if (wallet.loading)
          const JovxSkeletonBar(height: 44, radius: 12)
        else if (wallet.failed)
          _HeadNotice(text: _failureText(wallet.failure!), onRetry: controller.loadWallet)
        else
          const _HeadNotice(text: JovxPartnerHomeStrings.walletUnavailable),
        if (balance != null && balance.low) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: JovxColors.brandGold, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: JovxColors.evergreen, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    JovxPartnerHomeStrings.walletLow,
                    style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HeadNotice extends StatelessWidget {
  const _HeadNotice({required this.text, this.onRetry});
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(text, style: JovxTypography.body.copyWith(color: JovxColors.brandCream, fontSize: 14)),
      ),
      if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة', style: TextStyle(color: JovxColors.brandGold))),
    ],
  );
}

class _PeriodPills extends StatelessWidget {
  const _PeriodPills({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  static const _labels = {
    1: JovxPartnerHomeStrings.today,
    7: JovxPartnerHomeStrings.sevenDays,
    30: JovxPartnerHomeStrings.thirtyDays,
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: JovxColors.softGray, borderRadius: BorderRadius.circular(JovxRadii.pill)),
    child: Row(
      children: [
        for (final entry in _labels.entries)
          Expanded(
            child: Semantics(
              button: true,
              selected: selected == entry.key,
              child: GestureDetector(
                key: ValueKey('partner-period-${entry.key}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == entry.key ? JovxColors.evergreen : Colors.transparent,
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                  ),
                  child: Text(
                    entry.value,
                    style: JovxTypography.label.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected == entry.key ? Colors.white : JovxColors.gray,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.controller});
  final PartnerHomeController controller;

  @override
  Widget build(BuildContext context) {
    final section = controller.summary;
    final s = section.value;
    if (s == null) {
      if (section.failed) {
        return JovxErrorState(message: _failureText(section.failure!), onRetry: controller.loadSummary);
      }
      return const _GridSkeleton();
    }
    String money(int v) => '${JovxCurrency.format(v)} ${JovxPartnerHomeStrings.currencyUnit}';
    final cards = [
      _Metric(Icons.receipt_long_rounded, JovxPartnerHomeStrings.salesCount, JovxCurrency.format(s.sales), emphasis: true),
      _Metric(Icons.people_alt_rounded, JovxPartnerHomeStrings.customers, JovxCurrency.format(s.customers)),
      _Metric(Icons.payments_rounded, JovxPartnerHomeStrings.net, money(s.net)),
      _Metric(Icons.stars_rounded, JovxPartnerHomeStrings.points, JovxCurrency.format(s.points)),
      _Metric(Icons.savings_rounded, JovxPartnerHomeStrings.discount, money(s.discount)),
      _Metric(Icons.summarize_rounded, JovxPartnerHomeStrings.gross, money(s.gross)),
    ];
    return Opacity(
      opacity: section.loading ? .55 : 1,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = (box.maxWidth - 10) / 2;
          return Wrap(spacing: 10, runSpacing: 10, children: [for (final c in cards) SizedBox(width: width, child: c)]);
        },
      ),
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = (box.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [for (var i = 0; i < 6; i++) SizedBox(width: width, child: const JovxSkeletonBar(height: 92, radius: 18))],
      );
    },
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.label, this.value, {this.emphasis = false});
  final IconData icon;
  final String label;
  final String value;
  final bool emphasis;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: emphasis ? JovxColors.warmSoft : Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: emphasis ? const Color(0xFFEBD9A8) : JovxColors.lightGray),
      boxShadow: JovxShadows.soft,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: JovxColors.emerald),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: JovxTypography.numericDisplay.copyWith(color: JovxColors.evergreen, fontSize: 22),
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: JovxTypography.caption.copyWith(color: JovxColors.gray, fontSize: 12)),
      ],
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: JovxColors.lightGray),
      boxShadow: JovxShadows.soft,
    ),
    child: child,
  );
}

class _TopProducts extends StatelessWidget {
  const _TopProducts({required this.controller});
  final PartnerHomeController controller;

  @override
  Widget build(BuildContext context) {
    final section = controller.summary;
    final s = section.value;
    if (s == null) {
      return section.failed
          ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.loadSummary)
          : const JovxSkeletonBar(height: 120, radius: 18);
    }
    if (s.topProducts.isEmpty) {
      return const JovxEmptyState(icon: Icons.inventory_2_outlined, title: JovxPartnerHomeStrings.topProductsEmpty);
    }
    return _Card(
      child: Column(
        children: [
          for (final (i, p) in s.topProducts.indexed) ...[
            if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: i == 0 ? JovxColors.brandGold : JovxColors.mintSoft, shape: BoxShape.circle),
                    child: Text(
                      JovxCurrency.format(i + 1),
                      style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                        Text(
                          JovxPartnerHomeStrings.pieces(JovxCurrency.format(p.quantity)),
                          style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${JovxCurrency.format(p.net)} ${JovxPartnerHomeStrings.currencyUnit}',
                    style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentSales extends StatelessWidget {
  const _RecentSales({required this.controller});
  final PartnerHomeController controller;

  /// Damascus is UTC+3 all year; the server's "today" is Damascus too.
  static String _time(DateTime? at) {
    if (at == null) return '';
    final d = at.toUtc().add(const Duration(hours: 3));
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final section = controller.recent;
    final sales = section.value;
    if (sales == null) {
      return section.failed
          ? JovxErrorState(message: _failureText(section.failure!), onRetry: controller.loadRecent)
          : const JovxSkeletonBar(height: 120, radius: 18);
    }
    if (sales.isEmpty) {
      return const JovxEmptyState(icon: Icons.receipt_long_outlined, title: JovxPartnerHomeStrings.recentEmpty);
    }
    return _Card(
      child: Column(
        children: [
          for (final (i, sale) in sales.indexed) ...[
            if (i > 0) const Divider(height: 1, color: JovxColors.lightGray),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sale.memberName, maxLines: 1, overflow: TextOverflow.ellipsis, style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          [sale.storeName, _time(sale.createdAt)].where((e) => e.isNotEmpty).join(' · '),
                          style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${JovxCurrency.format(sale.net)} ${JovxPartnerHomeStrings.currencyUnit}',
                            style: JovxTypography.label.copyWith(
                          color: sale.cancelled ? JovxColors.gray : JovxColors.evergreen,
                          fontWeight: FontWeight.w700,
                          decoration: sale.cancelled ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (sale.cancelled)
                        const JovxStatusPill(label: JovxPartnerHomeStrings.cancelled, kind: JovxStatusKind.danger, fontSize: 11)
                      else if (sale.points > 0)
                        JovxStatusPill(
                          label: JovxPartnerHomeStrings.earnedPoints(JovxCurrency.format(sale.points)),
                          kind: JovxStatusKind.gold,
                          fontSize: 11,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
