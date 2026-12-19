import '../../core/focus/admin_focus.dart';
import '../members/renewal_review_screen.dart';
import 'package:flutter/material.dart';

import '../../core/access/admin_capabilities.dart';
import '../../core/navigation/admin_destination.dart';
import '../../data/admin_repository.dart';
import '../account_deletion/account_deletions_screen.dart';
import '../ads/ads_admin_screen.dart';
import '../sponsored_ads/presentation/sponsored_ads_admin_screen.dart';
import '../audit/audit_screen.dart';
import '../daily_rewards/daily_rewards_admin_screen.dart';
import '../grocery/grocery_admin_screen.dart';
import '../members/member_management_hub.dart';
import '../members/members_screen.dart';
import '../members/membership_review_screen.dart';
import '../admin_notifications/presentation/admin_notifications_screen.dart';
import '../partners/partners_screen.dart';
import '../points/points_control_screen.dart';
import '../rewards/rewards_admin_screen.dart';
import '../store/store_admin_screen.dart';
import '../support/presentation/support_admin_screen.dart';
import '../transactions/transactions_screen.dart';

/// The only page builder for typed Admin destinations.
class AdminDestinationPageFactory {
  const AdminDestinationPageFactory._();

  static Widget? build({
    required AdminRouteIntent intent,
    required AdminRepository repository,
    required String role,
    required AdminCapabilities capabilities,
    AdminDestinationOpener? openDestination,
  }) {
    final section = switch (intent.payload['store_section']) {
      'points' => 'points',
      'general' => 'general',
      _ => 'all',
    };
    final storeTitle = section == 'points'
        ? 'متجر النقاط'
        : section == 'general'
        ? 'المتجر العام'
        : 'المتجر';
    switch (intent.destination) {
      case AdminDestinationId.dashboard:
      case AdminDestinationId.operationsHub:
      case AdminDestinationId.membersHub:
      case AdminDestinationId.commerceHub:
      case AdminDestinationId.moreHub:
        return null;
      case AdminDestinationId.storeOrders:
        return _framed(
          'طلبات $storeTitle',
          StoreOrdersScreen(repository: repository, section: section),
        );
      case AdminDestinationId.groceryToday:
        return _framed(
          AdminDestinationRegistry.titleOf(intent.destination),
          GroceryAdminScreen(repository: repository, initialTabIndex: 0),
        );
      case AdminDestinationId.groceryProducts:
        return _framed(
          AdminDestinationRegistry.titleOf(intent.destination),
          GroceryAdminScreen(repository: repository, initialTabIndex: 1),
        );
      case AdminDestinationId.groceryInventory:
        return _framed(
          AdminDestinationRegistry.titleOf(intent.destination),
          GroceryAdminScreen(repository: repository, initialTabIndex: 2),
        );
      case AdminDestinationId.groceryManagement:
        return GroceryManagementScreen(repository: repository);
      case AdminDestinationId.supportAll:
        return const SupportAdminScreen();
      case AdminDestinationId.supportWaiting:
        return const SupportAdminScreen(
          initialStatus: 'waiting_support',
        );
      case AdminDestinationId.supportWaitingMember:
        return const SupportAdminScreen(
          initialStatus: 'waiting_member',
        );
      case AdminDestinationId.supportClosed:
        return const SupportAdminScreen(
          initialStatus: 'closed',
        );
      case AdminDestinationId.members:
        return _framed(
          AdminDestinationRegistry.titleOf(intent.destination),
          MembersScreen(
            repository: repository,
            canWrite: capabilities.allows(AdminCapability.membersWrite),
            canReview: capabilities.allows(AdminCapability.membershipReview),
          ),
        );
      case AdminDestinationId.cards:
        return CardsAndActivationScreen(
          repository: repository,
          canWriteCards: capabilities.allows(AdminCapability.cardsWrite),
          showActivationCodes: capabilities.allows(
            AdminCapability.activationCodes,
          ),
          initialTabIndex: 0,
        );
      case AdminDestinationId.activationCodes:
        return CardsAndActivationScreen(
          repository: repository,
          canWriteCards: capabilities.allows(AdminCapability.cardsWrite),
          showActivationCodes: true,
          initialTabIndex: 1,
        );
      case AdminDestinationId.membershipRenewals:
        return const RenewalReviewScreen();
      case AdminDestinationId.membershipReview:
        return MembershipReviewScreen(repository: repository);
      case AdminDestinationId.partners:
        return _framed(
          AdminDestinationRegistry.titleOf(intent.destination),
          PartnersScreen(
            repository: repository,
            initialStatus: intent.payload['initial_status'] is String
                ? intent.payload['initial_status'] as String
                : '',
          ),
        );
      case AdminDestinationId.storeProducts:
        return _framed(
          'منتجات $storeTitle',
          StoreAdminScreen(
            repository: repository,
            role: role,
            section: section,
            initialTabIndex: 0,
          ),
        );
      case AdminDestinationId.storeReview:
        return _framed(
          'مراجعة منتجات $storeTitle',
          StoreAdminScreen(
            repository: repository,
            role: role,
            section: section,
            initialTabIndex: 1,
          ),
        );
      case AdminDestinationId.storeInventory:
        return _framed(
          'مخزون $storeTitle',
          StoreAdminScreen(
            repository: repository,
            role: role,
            section: section,
            initialTabIndex: 2,
          ),
        );
      case AdminDestinationId.points:
        return _framed(
          AdminDestinationRegistry.titleOf(intent.destination),
          AdminRewardsFocus(child: PointsControlScreen(repository: repository)),
        );
      case AdminDestinationId.dailyRewards:
        return AdminRewardsFocus(child: DailyRewardsAdminScreen(repository: repository));
      case AdminDestinationId.rewards:
        return AdminRewardsFocus(child: RewardsAdminScreen(repository: repository));
      case AdminDestinationId.notifications:
        return AdminNotificationsScreen(
          initialTab: AdminNotificationsTab.sent,
          canSend: capabilities.allows(AdminCapability.notifications),
          canSwitchKinds: capabilities.role == 'super_admin',
          onOpenNotice: (notice) => openDestination?.call(
            AdminRouteIntent.fromPayload(notice.tapPayload),
          ),
        );
      case AdminDestinationId.ads:
        final rewardedOnly = intent.payload['rewarded_only'] == true;
        // Member app ads run on the Spring server; "watch and earn" videos
        // stay on the legacy screen until they migrate.
        if (!rewardedOnly) return const SponsoredAdsAdminScreen();
        return AdminRewardsFocus(
          child: AdsAdminScreen(repository: repository, role: role, rewardedOnly: true),
        );
      case AdminDestinationId.transactions:
        return TransactionsScreen(repository: repository);
      case AdminDestinationId.audit:
        return AuditScreen(repository: repository);
      case AdminDestinationId.accountDeletions:
        return AccountDeletionsScreen(
          repository: repository,
          initialStatus: (intent.payload['initial_status'] ?? 'pending')
              .toString()
              .trim()
              .toLowerCase(),
        );
    }
  }

  static Widget _framed(String title, Widget body) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
  }
}
