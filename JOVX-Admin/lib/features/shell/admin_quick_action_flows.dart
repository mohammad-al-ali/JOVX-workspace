import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin_messages/admin_messages_providers.dart';
import '../admin_messages/presentation/admin_compose_screen.dart';
import '../admin_messages/presentation/admin_messages_controller.dart';
import '../admin_messages/presentation/admin_messages_strings.dart';
import '../membership_sale/presentation/membership_sale_screen.dart';
import '../partner_wallets/presentation/wallet_list_screen.dart';
import '../points_store/domain/points_store.dart';
import '../points_store/presentation/points_store_providers.dart';
import '../points_store/presentation/product_editor_screen.dart';
import '../sponsored_ads/presentation/ad_campaign_editor_screen.dart';
import '../sponsored_ads/presentation/sponsored_ads_admin_screen.dart';

/// The «+» actions that open a page of their own. Each answers true when
/// something was created, so the open tab is read again.
abstract final class AdminQuickActionFlows {
  static Future<T?> _push<T>(BuildContext context, Widget page) =>
      Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));

  static ProviderContainer _providers(BuildContext context) =>
      ProviderScope.containerOf(context, listen: false);

  static Future<bool> sale(BuildContext context) async =>
      await _push<bool>(context, const MembershipSaleScreen()) == true;

  /// Picks the partner from the wallet balances, then tops it up there.
  static Future<bool> topup(BuildContext context) async {
    await _push<void>(context, const WalletListScreen());
    return true;
  }

  static Future<bool> campaign(BuildContext context) async {
    final repository = _providers(context).read(sponsoredAdsAdminRepositoryProvider);
    final saved = await _push<bool>(
      context,
      AdCampaignEditorScreen(repository: repository),
    );
    return saved == true;
  }

  static Future<bool> product(BuildContext context) async {
    final repository = _providers(context).read(pointsStoreRepositoryProvider);
    final saved = await _push<RewardProduct>(
      context,
      ProductEditorScreen(repository: repository),
    );
    return saved != null;
  }

  static Future<bool> message(BuildContext context) async {
    final controller = AdminMessagesController(
      _providers(context).read(adminMessagesRepositoryProvider),
    );
    try {
      final reached = await _push<int>(
        context,
        AdminComposeScreen(controller: controller),
      );
      if (reached != null && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(const AdminMessagesStrings().sent(reached))),
        );
      }
      return reached != null;
    } finally {
      controller.dispose();
    }
  }
}
