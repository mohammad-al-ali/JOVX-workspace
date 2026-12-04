import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../../../core/theme/admin_tokens.dart';
import '../data/api_partner_tier_repository.dart';
import '../domain/partner_tiers.dart';
import 'partner_tier_editor_screen.dart';
import 'partner_tier_style.dart';
import 'partner_tiers_controller.dart';

final partnerTierRepositoryProvider = Provider<PartnerTierRepository>(
  (ref) => ApiPartnerTierRepository(ref.watch(jovxApiProvider)),
);

/// Partners grouped by tier (design 2, owner choice 2026-12-04). A tap opens
/// the tier page of that partner.
class PartnerTiersScreen extends ConsumerStatefulWidget {
  /// Today's date, for the "ends in" text. Tests pass a fixed day.
  final DateTime? today;
  const PartnerTiersScreen({super.key, this.today});

  @override
  ConsumerState<PartnerTiersScreen> createState() => _PartnerTiersScreenState();
}

class _PartnerTiersScreenState extends ConsumerState<PartnerTiersScreen> {
  late final PartnerTiersController controller = PartnerTiersController(
    ref.read(partnerTierRepositoryProvider),
  )..load();

  DateTime get today => widget.today ?? DateTime.now();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _open(TierPartner partner) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PartnerTierEditorScreen(
          partner: partner,
          repository: controller.repository,
          today: today,
        ),
      ),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حُفظت رتبة «${partner.name}».')),
      );
      await controller.load();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      if (controller.loading && controller.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      if (controller.failed && controller.isEmpty) {
        return _Message(
          text: 'تعذر تحميل الشركاء من الخادم الجديد.',
          action: 'إعادة المحاولة',
          onAction: controller.load,
        );
      }
      if (controller.isEmpty) {
        return const _Message(text: 'لا يوجد شركاء على الخادم الجديد بعد.');
      }
      final groups = controller.groups;
      return RefreshIndicator(
        onRefresh: controller.load,
        child: ListView(
          key: const Key('partner-tiers-list'),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          children: [
            TextField(
              key: const Key('partner-tiers-search'),
              onChanged: controller.search,
              decoration: const InputDecoration(
                hintText: 'ابحث باسم الشريك',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
            for (final entry in groups.entries) ...[
              _GroupTitle(tier: entry.key, count: entry.value.length),
              if (entry.value.isEmpty)
                const Padding(
                  padding: EdgeInsetsDirectional.only(start: 4, bottom: 4),
                  child: Text('لا أحد', style: TextStyle(color: AdminPalette.muted)),
                ),
              for (final partner in entry.value)
                _PartnerRow(
                  partner: partner,
                  today: today,
                  onTap: () => _open(partner),
                ),
            ],
          ],
        ),
      );
    },
  );
}

class _GroupTitle extends StatelessWidget {
  final PartnerTierLevel tier;
  final int count;
  const _GroupTitle({required this.tier, required this.count});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 6),
    child: Text(
      '${tier.label} ($count)',
      key: ValueKey('partner-tiers-group-${tier.wire}'),
      style: TextStyle(
        color: tier.ink,
        fontSize: 16,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

class _PartnerRow extends StatelessWidget {
  final TierPartner partner;
  final DateTime today;
  final VoidCallback onTap;
  const _PartnerRow({
    required this.partner,
    required this.today,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final expires = partner.expiresOn;
    final subtitle = partner.terminated
        ? 'شراكة منتهية'
        : partner.tier.featured && expires != null
        ? '${tierEndsText(expires, today)} · ${tierDateText(expires)}'
        : tierStoresText(partner.storeCount);
    return Card(
      key: ValueKey('partner-tier-${partner.id}'),
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: partner.terminated ? null : onTap,
        title: Text(partner.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle),
        trailing: partner.terminated ? null : const Icon(Icons.chevron_left),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const _Message({required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
