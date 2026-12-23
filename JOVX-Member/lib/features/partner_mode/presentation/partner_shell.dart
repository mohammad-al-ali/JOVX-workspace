import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/jovx_partner_home_strings.dart';
import '../../../core/router/customer_home_navigation.dart';
import '../../../core/router/logout_confirmation.dart';
import '../../../core/widgets/jovx_empty_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../data/api_partner_home_repository.dart';
import '../data/partner_repository.dart';
import '../data/api_partner_sales_repository.dart';
import '../domain/partner_home_repository.dart';
import '../domain/partner_sales_repository.dart';
import 'partner_sell_screen.dart';
import '../data/api_partner_wallet_repository.dart';
import '../domain/partner_wallet_repository.dart';
import 'partner_wallet_controller.dart';
import 'partner_wallet_screen.dart';
import '../services/partner_push_registration.dart';
import 'partner_account_screen.dart';
import 'partner_bottom_nav.dart';
import 'partner_home_controller.dart';
import 'partner_home_screen.dart';
import 'partner_stats_controller.dart';
import 'partner_stats_screen.dart';
import '../../../core/router/member_shell_scope.dart';

/// The partner area: home, products, wallet and account behind one bottom bar, with the
/// round sale button in the middle. Products, wallet and the sale itself open here as
/// their screens move to the new server.
class PartnerShell extends StatefulWidget {
  const PartnerShell({super.key, this.home, this.sales, this.wallet, this.repository});

  /// Replaced in tests.
  final PartnerHomeRepository? home;
  final PartnerSalesRepository? sales;
  final PartnerWalletRepository? wallet;
  final PartnerRepository? repository;

  @override
  State<PartnerShell> createState() => _PartnerShellState();
}

class _PartnerShellState extends State<PartnerShell> {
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

  /// Tabs the partner has opened. A tab reads the server when it is first opened, not before.
  final _opened = <int>{0};
  final _unread = ValueNotifier<int>(0);
  final _avatar = ValueNotifier<String>('');
  int _tab = 0;
  bool _signingOut = false;

  @override
  void dispose() {
    _home.dispose();
    _stats.dispose();
    _wallet.dispose();
    _unread.dispose();
    _avatar.dispose();
    super.dispose();
  }

  void _select(int tab) {
    if (tab == _tab) return;
    if (_opened.add(tab)) {
      if (tab == 2) _wallet.load();
      if (tab == 3) _stats.load();
    }
    setState(() => _tab = tab);
  }

  void _openAccount() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Directionality(
          textDirection: TextDirection.rtl,
          child: PartnerAccountScreen(
            controller: _home,
            onSignOut: _signOut,
            signingOut: _signingOut,
          ),
        ),
      ),
    );
  }

  void _openNotifications() =>
      showJovxSnack(context, JovxPartnerHomeStrings.notificationsSoon);

  void _sell() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => Directionality(
              textDirection: TextDirection.rtl,
              child: PartnerSellScreen(
                repository: widget.sales ?? ApiPartnerSalesRepository(),
              ),
            ),
          ),
        )
        // A sale changes the wallet, the summary and the lists.
        .then((_) {
          _home.load();
          if (_opened.contains(3)) _stats.load();
          if (_opened.contains(2)) _wallet.load();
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
            PartnerHomeScreen(controller: _home),
            const _ComingSoon(
              title: JovxPartnerHomeStrings.tabProducts,
              icon: Icons.inventory_2_outlined,
            ),
            _opened.contains(2) ? PartnerWalletScreen(controller: _wallet) : const SizedBox.shrink(),
            _opened.contains(3) ? PartnerStatsScreen(controller: _stats) : const SizedBox.shrink(),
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

class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.title, required this.icon});
  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: JovxMemberBar(title: title, showBack: false),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: JovxEmptyState(
          icon: icon,
          title: title,
          subtitle: JovxPartnerHomeStrings.sectionSoon,
        ),
      ),
    ),
  );
}
