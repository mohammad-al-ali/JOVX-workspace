import '../services/partner_auto_refresh.dart';
import 'partner_notifications_screen.dart';
import 'package:flutter/services.dart';
import '../../../core/router/logout_confirmation.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/network/jovx_api.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import 'partner_history_screen.dart';
import '../../../core/router/customer_home_navigation.dart';
import 'partner_wallet_screen.dart';
import 'partner_activity_panel.dart';
import 'partner_profile_screen.dart';
import 'partner_product_sale_screen.dart';

import 'partner_store_screen.dart';
import 'partner_visual.dart';
import '../services/partner_push_registration.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_status_pill.dart';
import '../../../core/widgets/jovx_empty_state.dart';

class PartnerDashboardScreen extends StatefulWidget {
  final PartnerRepository repository;
  const PartnerDashboardScreen({super.key, required this.repository});

  @override
  State<PartnerDashboardScreen> createState() => _PartnerDashboardScreenState();
}

class _PartnerDashboardScreenState extends State<PartnerDashboardScreen>
    with WidgetsBindingObserver {
  PartnerDashboardData? data;
  bool loading = true;
  String error = '';
  bool refreshing = false;
  bool signingOut = false;
  int tabIndex = 0;
  late final PartnerAutoRefresh autoRefresh;
  final visitedTabs = <int>{0};
  Map<String, dynamic>? activity;
  String activityError = '';
  bool activityLoading = false;
  bool walletLoading = false;
  Map<String, dynamic>? walletSnapshot;
  String walletError = '';

  Map<String, dynamic>? pendingTransaction;
  bool checkingTransaction = false;
  bool pendingChecked = false;

  @override
  void dispose() {
    autoRefresh.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(
      PartnerPushRegistration.instance.registerIfAuthorized(widget.repository),
    );
    WidgetsBinding.instance.addObserver(this);
    autoRefresh = PartnerAutoRefresh(refresh: _load, active: () => mounted && !signingOut && tabIndex == 0 && (ModalRoute.of(context)?.isCurrent ?? false));
    _load();

    unawaited(_loadPendingTransaction());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && !signingOut) _load();
  }

  Future<void> _load() async {
    if (refreshing || signingOut) return;
    if (mounted) {
      setState(() {
        loading = data == null;
        refreshing = true;
        error = '';
      });
    }
    unawaited(_loadPendingTransaction());

    try {
      final next = await widget.repository.dashboard();
      if (mounted) {
        setState(() => data = next);
        if (const {'owner','manager'}.contains(next.me.assignment.role)) { unawaited(_loadWallet()); unawaited(_loadActivity()); }
        else { walletSnapshot = null; activity = null; tabIndex = 0; }
      }
    } catch (e) {
      if (e is JovxApiException &&
          const {'AUTH_REQUIRED', 'INVALID_SESSION', 'PARTNER_ACCESS_NOT_ASSIGNED', 'PARTNER_NOT_ACTIVE'}.contains(e.code)) {
        await _logout();
        return;
      }
      if (mounted) setState(() => error = partnerErrorText(e));
    } finally {
      if (mounted)
        setState(() {
          loading = false;
          refreshing = false;
        });
    }
  }

  Future<void> _loadPendingTransaction() async {
    try {
      final pending = await widget.repository.pendingTransaction().timeout(
        const Duration(seconds: 3),
      );
      if (mounted)
        setState(() {
          pendingTransaction = pending;
          pendingChecked = true;
        });
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'تعذر التحقق من متابعة العمليات السابقة. حدّث الشاشة قبل بدء عملية جديدة.',
        );
    }
  }

  Future<void> _checkPendingTransaction() async {
    final pending = pendingTransaction;
    if (pending == null || checkingTransaction) return;
    setState(() => checkingTransaction = true);
    try {
      final result = await widget.repository.pendingTransactionStatus(pending);
      if (!mounted) return;
      if (result['resolved'] == true) {
        await widget.repository.clearPendingTransaction();
        if (!mounted) return;
        setState(() => pendingTransaction = null);
        final transaction = result['transaction'] as Map? ?? const {};
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('تم العثور على العملية'),
            content: Text(
              'المرجع: ${transaction['id']}\nالمبلغ: ${formatSyp((transaction['gross_syp'] as num?)?.toInt() ?? 0)}\nالصافي: ${formatSyp((transaction['net_syp'] as num?)?.toInt() ?? 0)}\nالحالة: ${transaction['status']}',
            ),
            actions: [
            IconButton(tooltip:'إشعارات الإدارة',icon:const Icon(Icons.notifications_none),onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const PartnerNotificationsScreen()))),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('تم'),
              ),
            ],
          ),
        );
        await _load();
      } else {
        setState(
          () => error =
              'لم تظهر نتيجة مسجلة بعد. راجع سجل العمليات قبل تنفيذ شراء جديد للعميل نفسه.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => error = partnerErrorText(e));
    } finally {
      if (mounted) setState(() => checkingTransaction = false);
    }
  }

  Future<void> _closePendingAfterReview() async {
    final close = await showJovxConfirm(context, title: 'راجعت سجل العمليات؟', body: 'إغلاق المتابعة لا يلغي أو ينفذ عملية شراء. تأكد من نتيجة العملية في السجل قبل مسح البطاقة مرة أخرى.', confirmText: 'راجعت السجل', cancelText: 'رجوع');
    if (close != true) return;
    await widget.repository.clearPendingTransaction();
    if (mounted) setState(() => pendingTransaction = null);
  }

  Future<void> _openScanner() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerProductSaleScreen(repository: widget.repository),
      ),
    );
    await _loadPendingTransaction();
    if (mounted) await _load();
  }

  Future<void> _openHistory(PartnerDashboardData current) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerHistoryScreen(
          repository: widget.repository,
          initialData: current,
        ),
      ),
    );
    await _load();
  }

  Future<void> _loadWallet() async {
    if (walletLoading || signingOut) return;
    if (mounted)
      setState(() {
        walletLoading = true;
        walletError = '';
      });
    try {
      final next = await widget.repository.productSalesSnapshot();
      if (mounted && !signingOut) setState(() => walletSnapshot = next);
    } catch (e) {
      if (mounted && !signingOut)
        setState(() => walletError = _sectionError(e, 'تعذر تحديث رصيد المحفظة.'));
    } finally {
      if (mounted) setState(() => walletLoading = false);
    }
  }

  Future<void> _openWallet() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerWalletScreen(repository: widget.repository),
      ),
    );
    if (mounted) await _loadWallet();
  }

  Future<void> _requestLogout() async {
    if (signingOut || !await confirmLogout(context) || !mounted) return;
    await _logout();
  }

  Future<void> _logout() async {
    if (signingOut) return;
    setState(() => signingOut = true);
    try {
      try {
        await PartnerPushRegistration.instance
            .unregister(widget.repository)
            .timeout(const Duration(seconds: 2));
      } catch (_) {}
      PartnerPushRegistration.instance.detach();
      await widget.repository.logout();
      if (mounted) CustomerHomeNavigation.goLogin(context);
    } catch (_) {
      if (mounted)
        setState(() => error = 'تعذر إنهاء الجلسة. أعد محاولة تسجيل الخروج.');
    } finally {
      if (mounted) setState(() => signingOut = false);
    }
  }

  /// A section still on the old server says so; any other failure keeps its own text.
  String _sectionError(Object e, String fallback) =>
      e is JovxApiException && e.code == 'FEATURE_NOT_MIGRATED' ? partnerErrorText(e) : fallback;

  Future<void> _loadActivity() async {
    if (activityLoading || signingOut) return;
    setState(() {
      activityLoading = true;
      activityError = '';
    });
    try {
      final next = await widget.repository.weeklyActivity();
      if (mounted) setState(() => activity = next);
    } catch (e) {
      if (mounted) setState(() => activityError = _sectionError(e, 'تعذر تحديث حصاد الأسبوع.'));
    } finally {
      if (mounted) setState(() => activityLoading = false);
    }
  }

  Widget _walletCard() => PartnerPointsHero(
    snapshot: walletSnapshot,
    loading: walletLoading && walletSnapshot == null,
    error: walletError,
    onTopup: signingOut ? null : _openWallet,
  );

  @override
  Widget build(BuildContext context) {
    final current = data;
    final cashier = current != null && !const {'owner','manager'}.contains(current.me.assignment.role);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) SystemNavigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(cashier ? 'بوابة الكاشير' : 'بوابة الشريك'),
          actions: [
            if (tabIndex == 0)
              IconButton(
                tooltip: 'تحديث',
                onPressed: refreshing ? null : _load,
                icon: refreshing
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: signingOut ? null : _requestLogout,
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        bottomNavigationBar: current == null || cashier ? null : Directionality(
          textDirection: TextDirection.rtl,
          child: NavigationBar(
            selectedIndex: tabIndex,
            onDestinationSelected: (index) {
              setState(() {
                tabIndex = index;
                visitedTabs.add(index);
              });
              if (index == 0) _load();
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.insights_outlined),
                selectedIcon: Icon(Icons.insights),
                label: 'حصاد النشاطات',
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'المنتجات',
              ),
              NavigationDestination(
                icon: Icon(Icons.storefront_outlined),
                selectedIcon: Icon(Icons.storefront),
                label: 'ملف الشريك',
              ),
            ],
          ),
        ),
        body: cashier ? _cashierBody(current) : IndexedStack(
          index: tabIndex,
          children: [
            _activityBody(current),
            if (visitedTabs.contains(1))
              PartnerStoreScreen(repository: widget.repository, embedded: true, active: tabIndex == 1)
            else
              const SizedBox.shrink(),
            if (visitedTabs.contains(2) &&
                current?.me.assignment.role == 'owner')
              PartnerProfileScreen(
                repository: widget.repository,
                embedded: true,
                isOwner: current?.me.assignment.role == 'owner',
              )
            else
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(JovxSpacing.lg),
                  child: Text(
                    current == null
                        ? 'حمّل بيانات الشريك أولاً.'
                        : '${current.me.assignment.partnerName}\n${current.me.assignment.branchName}\nتعديل الملف متاح لمالك حساب الشريك.',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cashierBody(PartnerDashboardData current) => RefreshIndicator(
    onRefresh: _load,
    child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(JovxSpacing.ml), children: [
      Text(current.me.assignment.partnerName, style: Theme.of(context).textTheme.headlineSmall),
      Text('حساب كاشير مستقل • ${current.me.assignment.branchName}'),
      const SizedBox(height:16),
      const Text('اختر المنتج والكمية ثم امسح بطاقة الزبون لتأكيد الشراء. تُسجّل العملية باسم حسابك.'),
      const SizedBox(height:16),
      FilledButton.icon(onPressed: signingOut ? null : _openScanner, icon: const Icon(Icons.qr_code_scanner), label: const Text('تأكيد شراء منتج')),
      const SizedBox(height:20),
      const Text('عملياتي الأخيرة', style: TextStyle(fontWeight:FontWeight.bold)),
      if(error.isNotEmpty) Text(error),
      if(current.me.recentTransactions.isEmpty) const Text('لا توجد عمليات مسجلة باسمك بعد.'),
      for(final tx in current.me.recentTransactions) ListTile(title:Text(tx.memberName),subtitle:Text('${tx.branchName} • ${tx.confirmedAt ?? ''}'),trailing:Text(formatSyp(tx.netSyp))),
    ]),
  );

  Widget _activityBody(PartnerDashboardData? current) => loading
      ? const Center(child: CircularProgressIndicator())
      : RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              if (error.isNotEmpty) ...[
                _DashboardError(message: error, onRetry: _load),
                const SizedBox(height: 14),
              ],
              if (current != null) ...[
                _walletCard(),
                const SizedBox(height: 16),
                Text(
                  current.me.assignment.partnerName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (pendingTransaction != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(JovxSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'هناك عملية سابقة تحتاج التحقق من نتيجتها قبل شراء جديد.',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          FilledButton(
                            onPressed: checkingTransaction
                                ? null
                                : _checkPendingTransaction,
                            child: const Text('تحقق من نتيجة العملية'),
                          ),
                          TextButton(
                            onPressed: checkingTransaction
                                ? null
                                : () => _openHistory(current),
                            child: const Text('عرض سجل العمليات'),
                          ),
                          TextButton(
                            onPressed: checkingTransaction
                                ? null
                                : _closePendingAfterReview,
                            child: const Text(
                              'إغلاق المتابعة بعد مراجعة السجل',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('partner-primary-scan'),
                  onPressed: pendingChecked && pendingTransaction == null
                      ? _openScanner
                      : null,
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('تأكيد شراء منتج'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                PartnerActivityPanel(
                  data: activity,
                  loading: activityLoading && activity == null,
                  error: activityError,
                  onRetry: _loadActivity,
                  totalViews: (walletSnapshot?['product_views_total'] as num?)
                      ?.toInt(),
                ),
                const SizedBox(height: 18),
                PartnerSectionTitle(
                  title: 'آخر العمليات',
                  subtitle: 'عمليات الشراء المسجلة لدى الشريك',
                  trailing: TextButton(
                    onPressed: () => _openHistory(current),
                    child: const Text('عرض الكل'),
                  ),
                ),
                const SizedBox(height: 10),
                if (current.me.recentTransactions.isEmpty)
                  const _EmptyTransactions()
                else
                  ...current.me.recentTransactions
                      .take(3)
                      .map(
                        (tx) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _TransactionTile(transaction: tx),
                        ),
                      ),
              ],
            ],
          ),
        );
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});
  final PartnerTransaction transaction;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: transaction.isReversed
                ? JovxColors.errorSoft
                : JovxColors.successSoft,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            transaction.isReversed ? Icons.undo_rounded : Icons.check_rounded,
            color: transaction.isReversed
                ? JovxColors.error
                : JovxColors.success,
          ),
        ),
        title: Text(
          transaction.memberName,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${formatSyp(transaction.grossSyp)} · توفير ${formatSyp(transaction.discountSyp)}',
        ),
        trailing: JovxStatusPill(
          label: transaction.isReversed
              ? 'معكوسة'
              : formatDiscountBps(transaction.discountBps),
          kind: transaction.isReversed
              ? JovxStatusKind.danger
              : JovxStatusKind.gold,
        ),
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    return const JovxEmptyState(
      icon: Icons.qr_code_scanner_rounded,
      iconSize: 42,
      title: 'لا توجد عمليات بعد',
      subtitle: 'ابدأ بمسح بطاقة أو QR عضو JOVX.',
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            const Icon(Icons.error_outline_rounded, color: JovxColors.error),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
