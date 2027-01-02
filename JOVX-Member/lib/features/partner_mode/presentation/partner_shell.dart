import '../../../core/localization/jovx_l10n.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/router/customer_home_navigation.dart';
import '../../../core/router/logout_confirmation.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_partner_home_repository.dart';
import '../data/partner_repository.dart';
import '../data/api_partner_sales_repository.dart';
import '../domain/partner_home_repository.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_sell_screen.dart';
import '../data/api_partner_catalog_repository.dart';
import '../data/api_partner_store_repository.dart';
import '../domain/partner_catalog_repository.dart';
import 'partner_catalog_controller.dart';
import 'partner_products_screen.dart';
import '../data/api_partner_wallet_repository.dart';
import '../domain/partner_store_repository.dart';
import 'partner_my_store_screen.dart';
import 'partner_store_controller.dart';
import '../domain/partner_wallet_repository.dart';
import 'partner_wallet_controller.dart';
import 'partner_wallet_screen.dart';
import '../services/partner_push_registration.dart';
import 'partner_account_screen.dart';
import 'partner_bottom_nav.dart';
import 'partner_home_controller.dart';
import '../../notifications/data/notifications_repository.dart';
import 'partner_receipt_screen.dart';
import 'partner_home_screen.dart';
import '../../notifications/presentation/notifications_screen.dart';
import '../../notifications/services/notification_push_service.dart';
import 'partner_stats_controller.dart';
import 'partner_stats_screen.dart';
import 'partner_store_hub.dart';
import 'partner_account_pages.dart';
import '../../../core/localization/jovx_language_tile.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../account/data/api_member_pin_repository.dart';
import '../../account/presentation/change_pin_screen.dart';
import '../../support/data/support_repository.dart';
import '../../support/presentation/support_screen.dart';
import '../../../core/design/jovx_colors.dart';
import 'partner_contact_phone_controller.dart';
import '../data/api_partner_contact_phone_repository.dart';
import '../data/api_partner_employees_repository.dart';
import 'partner_employees_controller.dart';
import 'partner_employees_screen.dart';
import '../../partner_ratings/data/api_partner_own_ratings_repository.dart';
import '../../../core/network/api_providers.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/router/member_shell_scope.dart';

/// The partner area: home, products, wallet and account behind one bottom bar, with the
/// round sale button in the middle. Products, wallet and the sale itself open here as
/// their screens move to the new server.
class PartnerShell extends StatefulWidget {
  const PartnerShell({super.key, this.home, this.sales, this.wallet, this.stores, this.catalog, this.repository, this.appController, this.notifications});

  /// Replaced in tests.
  final PartnerHomeRepository? home;
  final PartnerSalesRepository? sales;
  final PartnerWalletRepository? wallet;
  final PartnerStoreRepository? stores;
  final PartnerCatalogRepository? catalog;
  final PartnerRepository? repository;
  final NotificationsRepository? notifications;

  /// The app-wide controller the customer page of «متجري» needs; null in the old partner sign-in path.
  final JovxController? appController;


  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> with WidgetsBindingObserver {
  late final PartnerRepository _repository =
      widget.repository ?? PartnerRepository();
  late final PartnerHomeRepository _homeRepository =
      widget.home ?? ApiPartnerHomeRepository();
  late final PartnerHomeController _home = PartnerHomeController(
    repository: _homeRepository,
  )..load();
  late final PartnerStatsController _stats = PartnerStatsController(
    repository: _homeRepository,
  );
  late final PartnerWalletController _wallet = PartnerWalletController(repository: widget.wallet ?? ApiPartnerWalletRepository());

  void _openStore() {
    final controller = PartnerStoreController(repository: widget.stores ?? ApiPartnerStoreRepository())..load();
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Directionality(
              textDirection: jovxTextDirection,
              child: PartnerMyStoreScreen(controller: controller),
            ),
          ),
        )
        // The store's name shows on the home head.
        .then((_) {
          controller.dispose();
          _home.loadHeader();
        });
  }

  late final PartnerCatalogController _catalog = PartnerCatalogController(
    repository: widget.catalog ?? ApiPartnerCatalogRepository(),
  );

  /// Tabs the partner has opened. A tab reads the server when it is first opened, not before.
  final _opened = <int>{0};
  final _unread = ValueNotifier<int>(0);
  final _avatar = ValueNotifier<String>('');
  int _tab = 0;
  bool _signingOut = false;

  late final NotificationsRepository _notifications = widget.notifications ?? NotificationsRepository(partner: true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _incoming.addListener(_refreshAfterPush);
    unawaited(_refreshUnread());
  }

  final _incoming = JovxNotificationPushService.instance.incomingRevision;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A push received in the background tells the app nothing.
    if (state == AppLifecycleState.resumed) _refreshAfterPush();
  }

  /// A cancelled sale, an approved request or a reviewed product changes what the tabs show.
  void _refreshAfterPush() {
    unawaited(_home.load());
    if (_opened.contains(1)) _catalog.load();
    if (_opened.contains(2)) _wallet.load();
    unawaited(_refreshUnread());
  }

  /// The bell's count; a failure leaves it as it was.
  Future<void> _refreshUnread() async {
    try {
      final count = await _notifications.unreadCount();
      if (mounted) _unread.value = count.total;
    } catch (_) {}
  }

  @override
  void dispose() {
    _incoming.removeListener(_refreshAfterPush);
    WidgetsBinding.instance.removeObserver(this);
    _home.dispose();
    _stats.dispose();
    _wallet.dispose();
    _hubStores.dispose();
    _catalog.dispose();
    _unread.dispose();
    _avatar.dispose();
    super.dispose();
  }

  void _select(int tab) {
    if (tab == _tab) return;
    if (_opened.add(tab)) {
      if (tab == 1) _catalog.load();
      if (tab == 2) _wallet.load();
    }
    setState(() => _tab = tab);
  }

  late final PartnerStoreController _hubStores = PartnerStoreController(repository: widget.stores ?? ApiPartnerStoreRepository());

  Widget _storefront() {
    final app = widget.appController;
    if (app == null) return Center(child: Text(JovxPartnerStoreStrings.storefrontFailed));
    return PartnerStoreHub(appController: app, controller: _hubStores);
  }

  void _openContactPhone() {
    final controller = PartnerContactPhoneController(
      repository: ApiPartnerContactPhoneRepository(api: appContainer.read(partnerJovxApiProvider)),
      isOwner: true,
    )..load();
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => PartnerContactPhoneScreen(controller: controller)))
        .then((_) => controller.dispose());
  }

  void _openEmployees() {
    final controller = PartnerEmployeesController(
      repository: ApiPartnerEmployeesRepository(api: appContainer.read(partnerJovxApiProvider)),
      stores: widget.stores ?? ApiPartnerStoreRepository(),
    )..load();
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => PartnerEmployeesScreen(controller: controller)))
        .then((_) => controller.dispose());
  }

  void _openChangePin() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Directionality(
        textDirection: jovxTextDirection,
        child: ChangePinScreen(
          // The recovery code is the card holder's; administration resets a partner's PIN.
          identifier: '',
          allowRecovery: false,
          repository: ApiMemberPinRepository(api: appContainer.read(partnerJovxApiProvider)),
          onPinChanged: _leaveEndedSession,
        ),
      ),
    ),
  );

  /// The server ended every session with the old PIN: forget this one and go to sign-in.
  Future<void> _leaveEndedSession() async {
    PartnerPushRegistration.instance.detach();
    try {
      await _repository.logout();
    } catch (_) {}
    if (mounted) CustomerHomeNavigation.goLogin(context);
  }

  void _openSupport() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Directionality(
        textDirection: jovxTextDirection,
        child: SupportScreen(repository: SupportRepository.partner()),
      ),
    ),
  );

  void _openRatings() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PartnerOwnRatingsScreen(
        repository: ApiPartnerOwnRatingsRepository(api: appContainer.read(partnerJovxApiProvider)),
      ),
    ),
  );

  /// The receipt of a listed sale, where its cancellation can be asked for. [after] reads the
  /// other list it was opened from.
  void _openSale(PartnerSaleItem sale, {VoidCallback? after}) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Directionality(
        textDirection: jovxTextDirection,
        child: PartnerReceiptScreen(
          repository: widget.sales ?? ApiPartnerSalesRepository(),
          sale: sale,
          onChanged: () {
            _home.load();
            after?.call();
          },
        ),
      ),
    ),
  );

  void _openStats() {
    _stats.load();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerStatsScreen(controller: _stats, onOpenSale: (sale) => _openSale(sale, after: _stats.load), showBack: true),
        ),
      ),
    );
  }

  void _openAccount() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: jovxTextDirection,
          child: PartnerAccountScreen(
            languageTile: widget.appController == null || !jovxOffersLanguageChoice
                ? null
                : JovxLanguageTile(
                    controller: widget.appController!,
                    leading: const Icon(Icons.language, color: JovxColors.emerald),
                  ),
            controller: _home,
            onSignOut: _signOut,
            signingOut: _signingOut,
            onOpenStore: _openStore,
            onOpenStats: _openStats,
            onOpenContactPhone: _openContactPhone,
            onOpenRatings: _openRatings,
            onOpenEmployees: _openEmployees,
            onChangePin: _openChangePin,
            onOpenSupport: _openSupport,
          ),
        ),
      ),
    );
  }

  void _openNotifications() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NotificationsScreen(partner: true, repository: _notifications, onUnread: (n) => _unread.value = n),
    ),
  );

  void _sell() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Directionality(
              textDirection: jovxTextDirection,
              child: PartnerSellScreen(
                repository: widget.sales ?? ApiPartnerSalesRepository(),
              ),
            ),
          ),
        )
        // A sale changes the wallet, the summary and the lists.
        .then((_) {
          _home.load();
          if (_opened.contains(2)) _wallet.load();
          // A sale lowers the stock of tracked products.
          if (_opened.contains(1)) _catalog.load();
        });
  }

  Future<void> _signOut() async {
    if (_signingOut || !await confirmLogout(context) || !mounted) return;
    setState(() => _signingOut = true);
    try {
      try {
        await PartnerPushRegistration.instance
            .unregister(_repository)
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
      PartnerPushRegistration.instance.detach();
      await _repository.logout();
      if (mounted) CustomerHomeNavigation.goLogin(context);
    } catch (_) {
      if (mounted) showJovxSnack(context, JovxPartnerHomeStrings.signOutFailed);
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) => MemberShellScope(
    openProfile: _openAccount,
    openNotifications: _openNotifications,
    avatarUrl: _avatar,
    unreadCount: _unread,
    child: PopScope(
      // Back never signs the partner out: from another tab it returns to the home.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _tab != 0) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            PartnerHomeScreen(controller: _home, onOpenSale: _openSale),
            _opened.contains(1) ? PartnerProductsScreen(controller: _catalog) : const SizedBox.shrink(),
            _opened.contains(2) ? PartnerWalletScreen(controller: _wallet) : const SizedBox.shrink(),
            _opened.contains(3) ? _storefront() : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: PartnerBottomNav(
          selectedIndex: _tab,
          onSelected: _select,
          onSell: _sell,
        ),
      ),
    ),
  );
}
