import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

import '../../features/card/presentation/card_qr_sheet.dart';
import '../design/jovx_colors.dart';

import '../../features/card/presentation/card_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/notifications/domain/notification_payload.dart';
import '../../features/partners/presentation/partners_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/store/presentation/store_screen.dart';
import '../app/jovx_controller.dart';
import '../diagnostics/jovx_performance_telemetry.dart';
import '../localization/jovx_shell_strings.dart';
import '../widgets/jovx_premium_bottom_nav.dart';
import '../widgets/jovx_snack.dart';

/// The Home tab, whose page runs under the status bar.
const homeTabIndex = 0;

/// The partners tab: its page goes back to its original state when this tab
/// is left.
const partnersTabIndex = 1;

/// The Store tab: its page goes back to its original state when this tab is
/// left.
const storeTabIndex = 2;

/// The card tab, whose green card also runs under the status bar.
const cardTabIndex = 3;

/// How many tab pages the shell has: Home, Partners, Store, Card. Profile is
/// not a tab; the avatar buttons open it as a page through
/// [JovxAppShellState.openProfile]. The bar shows one button more, "watch and
/// earn", which is no tab and has no page (owner, 2026-12-15): it only shows a
/// notice ([JovxAppShellState.announceWatchEarn]).
const shellTabCount = 4;

final GlobalKey<JovxAppShellState> jovxAppShellKey =
    GlobalKey<JovxAppShellState>();

int? _pendingJovxShellTab;

int? jovxShellTabForNotificationPayload(Map<String, dynamic> rawPayload) {
  final payload = normalizeNotificationPayload(rawPayload);
  final kind = (payload['kind'] ?? payload['type'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  var action = (payload['action_type'] ?? '').toString().trim().toLowerCase();
  if (action.isEmpty) {
    action = switch (kind) {
      'order_status' => 'order',
      'reward_won' => 'prize',
      'support_reply' => 'support',
      _ => '',
    };
  }

  return switch (action) {
    'home' || 'main' => 0,
    'partners' || 'partner' || 'offer' || 'offers' => 1,
    'store' || 'product' || 'order' || 'orders' => 2,
    'membership' || 'card' => 3,
    'profile' ||
    'account' ||
    'prize' ||
    'rewards' ||
    'savings' ||
    'support' => 0,
    _ => null,
  };
}

void seedJovxShellTabFromNotificationPayload(Map<String, dynamic> payload) {
  final tab = jovxShellTabForNotificationPayload(payload);
  if (tab != null) _pendingJovxShellTab = tab;
}

Future<bool> requestJovxShellTab(int tabIndex) async {
  if (tabIndex < 0 || tabIndex >= shellTabCount) return false;

  final state = jovxAppShellKey.currentState;
  if (state != null) {
    state.selectExternalTab(tabIndex);
    await Future<void>.delayed(Duration.zero);
    return state.currentIndex == tabIndex;
  }

  _pendingJovxShellTab = tabIndex;
  for (var attempt = 0; attempt < 40; attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final mountedState = jovxAppShellKey.currentState;
    if (mountedState == null) continue;
    final pending = _pendingJovxShellTab;
    if (pending != null) {
      mountedState.selectExternalTab(pending);
      _pendingJovxShellTab = null;
      await Future<void>.delayed(Duration.zero);
    }
    return mountedState.currentIndex == tabIndex;
  }
  return false;
}

class AppShell extends StatefulWidget {
  final JovxController controller;

  const AppShell({super.key, required this.controller});

  @override
  State<AppShell> createState() => JovxAppShellState();
}

class JovxAppShellState extends State<AppShell> with WidgetsBindingObserver {
  late int index;
  late final ValueNotifier<int> activeIndex;
  late final List<Widget?> pages;

  /// The navigator inside the shell. Every page opened from a tab lands here, so
  /// the bottom bar below it stays on screen.
  final GlobalKey<NavigatorState> _nav = GlobalKey<NavigatorState>();
  final ValueNotifier<bool> _pagePushed = ValueNotifier<bool>(false);
  late final _ShellNavObserver _navObserver = _ShellNavObserver(_syncPushed);

  void _syncPushed() {
    // Navigator callbacks can arrive during a build, so settle after it.
    scheduleMicrotask(() {
      if (!mounted) return;
      _pagePushed.value = _nav.currentState?.canPop() ?? false;
    });
  }

  @override
  void initState() {
    super.initState();
    // Consume a cold-start destination before the first AppShell frame. This
    // prevents Home (index 0) from becoming the visible default when Android
    // launched the process from a notification.
    index = _pendingJovxShellTab ?? 0;
    _pendingJovxShellTab = null;
    activeIndex = ValueNotifier<int>(index);
    pages = List<Widget?>.filled(shellTabCount, null, growable: false);
    pages[index] = _createPage(index);
    WidgetsBinding.instance.addObserver(this);
  }

  /// Back in the foreground and possibly online again: renew the offline card
  /// enrolment.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.controller.loggedIn) {
      unawaited(widget.controller.offlineCard?.sync());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    activeIndex.dispose();
    _pagePushed.dispose();
    super.dispose();
  }

  Object? _controllerRevisionFor(int pageIndex) {
    final controller = widget.controller;
    return switch (pageIndex) {
      // Home depends on the member snapshot, catalog/loading state, reward gate,
      // and local discovery coordinates. Ignore unrelated controller toggles.
      0 => (
        controller.loggedIn,
        controller.member,
        controller.dailyRewardStatus,
        controller.pointsBalance,
        controller.catalog,
        controller.catalogLoading,
        controller.catalogError,
        controller.userLatitude,
        controller.userLongitude,
      ),
      // The hearts follow the partner favourites on their own.
      1 => (
        controller.loggedIn,
        controller.catalog,
        controller.catalogLoading,
        controller.catalogError,
        controller.userLatitude,
        controller.userLongitude,
      ),
      // Store owns a dedicated controller that forwards only membership/points
      // changes from the app controller, so the shell must not rebuild it too.
      2 => null,
      3 => (
        controller.loggedIn,
        controller.member,
        controller.memberSavings,
        controller.pointsBalance,
      ),
      _ => null,
    };
  }

  Widget _createPage(int pageIndex) {
    return _ActiveControllerPage(
      controller: widget.controller,
      activeIndex: activeIndex,
      pageIndex: pageIndex,
      revision: () => _controllerRevisionFor(pageIndex),
      builder: () {
        switch (pageIndex) {
          case homeTabIndex:
            return HomeScreen(
              controller: widget.controller,
              onSelectTab: _select,
              onOpenProfile: openProfile,
            );
          case partnersTabIndex:
            return PartnersScreen(
              controller: widget.controller,
              listenToController: false,
              activeTab: activeIndex,
              tabIndex: partnersTabIndex,
            );
          case storeTabIndex:
            return StoreScreen(
              controller: widget.controller,
              activeTab: activeIndex,
              tabIndex: storeTabIndex,
            );
          case cardTabIndex:
            return CardScreen(
              controller: widget.controller,
              onOpenProfile: openProfile,
            );
          default:
            return const SizedBox.shrink();
        }
      },
    );
  }

  int get currentIndex => index;

  void selectExternalTab(int next) {
    if (!mounted || next < 0 || next >= shellTabCount) return;
    _select(next);
  }

  bool _cardSheetOpen = false;

  /// A tap on the card button: the code, without leaving the current page.
  Future<void> _openCardSheet() async {
    if (_cardSheetOpen) return;
    _cardSheetOpen = true;
    try {
      await showCardQrSheet(
        context,
        controller: widget.controller,
        onDetails: () => _select(JovxPremiumBottomNav.cardIndex),
      );
    } finally {
      _cardSheetOpen = false;
    }
  }

  /// Opens the profile page on top of the current tab, bar still showing.
  Future<void> openProfile() async {
    await (_nav.currentState ?? Navigator.of(context)).push<void>(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(controller: widget.controller),
      ),
    );
  }

  /// A tap on the bar's "watch and earn" button: a haptic and a notice like
  /// the «امسح واربح» card's. The selected tab and the page on screen stay.
  /// The same notice tapped again while it shows is not stacked: it stays and
  /// its time starts again ([showJovxSnack]).
  void announceWatchEarn() {
    HapticFeedback.selectionClick();
    showJovxSnack(context, JovxShellStrings.watchEarnComingSoon);
  }

  void _select(int next) {
    // A tab button always brings the member back to that tab's own page, even
    // from a page opened on top of it.
    final nav = _nav.currentState;
    if (nav != null && nav.canPop()) nav.popUntil((route) => route.isFirst);
    if (next == index) return;
    final previous = index;
    final stopwatch = Stopwatch()..start();

    if (pages[next] == null) {
      pages[next] = _createPage(next);
    }

    setState(() => index = next);
    activeIndex.value = next;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      JovxPerformanceTelemetry.recordDuration(
        category: 'navigation',
        name: 'tab_switch',
        durationMs: stopwatch.elapsedMilliseconds,
        detail: '$previous->$next',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final nav = _nav.currentState;
        if (nav != null && nav.canPop()) {
          await nav.maybePop();
          return;
        }
        if (index != 0) {
          _select(0);
          return;
        }
        await SystemNavigator.pop();
      },
      child: Scaffold(
        // The strip above the white bar, where the card button rises, is
        // transparent: the page stops at the bar and shows through around it.
        extendBody: true,
        body: Builder(
          builder: (context) {
            final covered = math.max(
              0.0,
              MediaQuery.paddingOf(context).bottom -
                  JovxPremiumBottomNav.overhang,
            );
            return ValueListenableBuilder<bool>(
              valueListenable: _pagePushed,
              builder: (context, pushed, _) => Padding(
                // A page opened on top of a tab also stops above the card
                // button's rise, so nothing of it hides behind the button.
                padding: EdgeInsets.only(
                  bottom:
                      covered +
                      (pushed && !keyboardOpen
                          ? JovxPremiumBottomNav.overhang
                          : 0),
                ),
                child: MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: Navigator(
                    key: _nav,
                    observers: [_navObserver],
                    onGenerateRoute: (settings) => MaterialPageRoute<void>(
                      settings: settings,
                      builder: (_) => _tabsBody(),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        // The bar gives way to the keyboard instead of riding above it.
        bottomNavigationBar: keyboardOpen
            ? null
            : JovxPremiumBottomNav(
                selectedIndex: index,
                onSelected: _select,
                onWatchEarnTap: announceWatchEarn,
                onCardTap: _openCardSheet,
                onCardHold: () => _select(JovxPremiumBottomNav.cardIndex),
              ),
      ),
    );
  }

  /// The four tab pages, kept alive side by side; the page of the selected tab
  /// shows.
  Widget _tabsBody() {
    return ValueListenableBuilder<int>(
      valueListenable: activeIndex,
      builder: (context, selected, _) => ColoredBox(
        color: JovxColors.softWhite,
        child: IndexedStack(
          index: selected,
          children: List<Widget>.generate(
            pages.length,
            (i) => TickerMode(
              enabled: i == selected,
              child: RepaintBoundary(
                // Home's and the card's green panels run under the status
                // bar and pad their own content below it (owner requests
                // 2026-12-08 and 2026-12-13).
                child: SafeArea(
                  top: i != homeTabIndex && i != cardTabIndex,
                  child: pages[i] ?? const SizedBox.shrink(),
                ),
              ),
            ),
            growable: false,
          ),
        ),
      ),
    );
  }
}

/// Tells the shell when a page was opened on or removed from its navigator.
class _ShellNavObserver extends NavigatorObserver {
  final VoidCallback onChanged;
  _ShellNavObserver(this.onChanged);

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChanged();
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChanged();
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      onChanged();
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      onChanged();
}

class _ActiveControllerPage extends StatefulWidget {
  final JovxController controller;
  final ValueNotifier<int> activeIndex;
  final int pageIndex;
  final Object? Function() revision;
  final Widget Function() builder;

  const _ActiveControllerPage({
    required this.controller,
    required this.activeIndex,
    required this.pageIndex,
    required this.revision,
    required this.builder,
  });

  @override
  State<_ActiveControllerPage> createState() => _ActiveControllerPageState();
}

class _ActiveControllerPageState extends State<_ActiveControllerPage> {
  bool listening = false;
  Object? lastRevision;

  bool get isActive => widget.activeIndex.value == widget.pageIndex;

  @override
  void initState() {
    super.initState();
    lastRevision = widget.revision();
    widget.activeIndex.addListener(_activeChanged);
    _syncControllerListener();
  }

  @override
  void didUpdateWidget(covariant _ActiveControllerPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.activeIndex != widget.activeIndex) {
      oldWidget.activeIndex.removeListener(_activeChanged);
      widget.activeIndex.addListener(_activeChanged);
    }

    if (oldWidget.controller != widget.controller && listening) {
      oldWidget.controller.removeListener(_controllerChanged);
      listening = false;
    }

    lastRevision = widget.revision();
    _syncControllerListener();
  }

  @override
  void dispose() {
    widget.activeIndex.removeListener(_activeChanged);
    if (listening) {
      widget.controller.removeListener(_controllerChanged);
    }
    super.dispose();
  }

  void _activeChanged() {
    final wasListening = listening;
    _syncControllerListener();

    // The page leaving the foreground does not need a rebuild. The page that
    // becomes active rebuilds only when relevant controller state changed while
    // it was parked in IndexedStack.
    if (!wasListening && listening) {
      final nextRevision = widget.revision();
      final changed = nextRevision != lastRevision;
      lastRevision = nextRevision;
      if (changed && mounted) setState(() {});
    }
  }

  void _syncControllerListener() {
    final shouldListen = isActive;

    if (shouldListen && !listening) {
      widget.controller.addListener(_controllerChanged);
      listening = true;
    } else if (!shouldListen && listening) {
      widget.controller.removeListener(_controllerChanged);
      listening = false;
    }
  }

  void _controllerChanged() {
    if (!mounted || !isActive) return;
    final nextRevision = widget.revision();
    if (nextRevision == lastRevision) return;
    lastRevision = nextRevision;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => widget.builder();
}
