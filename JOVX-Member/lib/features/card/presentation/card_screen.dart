import '../../../core/widgets/jovx_snack.dart';
import '../../support/presentation/support_screen.dart';
import '../../../core/widgets/jovx_v3_chrome.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import 'dart:async';
import '../../../core/design/jovx_colors.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/brand/jovx_mark.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../family/data/api_family_repository.dart';
import '../../family/domain/family_repository.dart';
import '../../family/presentation/family_screen.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../data/card_repository.dart';
import '../../../core/design/jovx_spacing.dart';

class CardScreen extends StatefulWidget {
  final JovxController controller;
  final ValueChanged<int>? onSelectTab;

  const CardScreen({
    super.key,
    required this.controller,
    this.onSelectTab,
  });

  @override
  State<CardScreen> createState() => _CardScreenState();
}

class _CardScreenState extends State<CardScreen> with WidgetsBindingObserver {
  late final CardRepository repository;
  late final FamilyRepository familyRepository;
  int _accountEpoch = 0;

  MemberScanToken? credential;
  FamilyOverview? familyOverview;
  FamilyProfile? familyProfile;
  Timer? expiryTicker;
  bool _tickerEnabled = true;
  bool _appResumed = true;
  bool busy = false;
  bool familyLoading = false;
  String error = '';
  String familyError = '';

  @override
  void initState() {
    super.initState();
    repository = CardRepository(
      sessions: widget.controller.sessions,
      offlineCard: widget.controller.offlineCard,
    );
    familyRepository = ApiFamilyRepository(sessions: widget.controller.sessions);
    SessionManager.instance.addMemberIdentityListener(_accountChanged);
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(() => load(refresh: false));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wasEnabled = _tickerEnabled;
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _startExpiryTicker();
    if (!wasEnabled && _tickerEnabled && credential == null && !busy) {
      Future<void>.microtask(() => load(refresh: false));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _startExpiryTicker();
    if (_appResumed && _tickerEnabled && mounted) setState(() {});
  }

  @override
  void dispose() {
    SessionManager.instance.removeMemberIdentityListener(_accountChanged);
    _accountEpoch++;
    WidgetsBinding.instance.removeObserver(this);
    expiryTicker?.cancel();
    super.dispose();
  }

  void _accountChanged() {
    _accountEpoch++;
    expiryTicker?.cancel();
    credential = null;
    familyOverview = null;
    familyProfile = null;
    error = '';
    familyError = '';
    busy = false;
    familyLoading = false;
    if (!mounted) return;
    setState(() {});
    if (_tickerEnabled) Future<void>.microtask(() => load(refresh: false));
  }

  bool _isCurrent(int epoch, String? owner) => mounted &&
      epoch == _accountEpoch && widget.controller.loggedIn &&
      widget.controller.sessions.memberIdentity == owner;

  Future<void> load({bool refresh = true}) async {
    if (!mounted || !widget.controller.loggedIn || busy) return;
    final epoch = _accountEpoch;
    final owner = widget.controller.sessions.memberIdentity;

    busy = true;
    error = '';
    expiryTicker?.cancel();
    if (mounted) setState(() {});

    // Render the QR as soon as it is ready; family and savings are independent.
    unawaited(_loadFamily());
    unawaited(widget.controller.refreshMember());
    unawaited(widget.controller.refreshSavings(force: refresh));

    try {
      final token = await repository.scanToken().timeout(const Duration(seconds: 15));
      if (!_isCurrent(epoch, owner)) return;
      credential = token;
      _startExpiryTicker();
    } on JovxApiException catch (e) {
      if (!_isCurrent(epoch, owner)) return;
      credential = null;
      error = memberCardError(e.code);
    } catch (_) {
      if (!_isCurrent(epoch, owner)) return;
      credential = null;
      error = 'تعذر إنشاء رمز البطاقة الآن.';
    } finally {
      if (_isCurrent(epoch, owner)) setState(() => busy = false);
    }
  }

  Future<void> _loadFamily() async {
    if (!mounted || !widget.controller.loggedIn || familyLoading) return;
    final epoch = _accountEpoch;
    final owner = widget.controller.sessions.memberIdentity;
    familyLoading = true;
    if (mounted) setState(() {});
    try {
      if (widget.controller.member?.isFamily == true) {
        final profile = await familyRepository.loadProfile().timeout(const Duration(seconds: 15));
        if (!_isCurrent(epoch, owner)) return;
        familyProfile = profile;
      } else {
        final overview = await familyRepository.loadOverview().timeout(const Duration(seconds: 15));
        if (!_isCurrent(epoch, owner)) return;
        familyOverview = overview;
      }
      familyError = '';
    } on JovxApiException catch (e) {
      if (!_isCurrent(epoch, owner)) return;
      familyError = _familyError(e.code);
    } catch (_) {
      if (!_isCurrent(epoch, owner)) return;
      familyError = JovxFamilyStrings.loadCardFailed;
    } finally {
      if (_isCurrent(epoch, owner)) setState(() => familyLoading = false);
    }
  }

  Future<void> _openFamily() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => FamilyScreen(
          isFamilyAccount: widget.controller.member?.isFamily == true,
          memberNumber: widget.controller.member?.memberNumber ?? '',
        ),
      ),
    );
    if (!mounted) return;
    await _loadFamily();
    await widget.controller.refreshSavings(force: true);
  }

  /// Replaces a code made on the phone as soon as it runs out. Only the code
  /// is renewed; the rest of the page is left alone.
  Future<void> _renewOfflineCode() async {
    if (!mounted || busy || !widget.controller.loggedIn) return;
    final epoch = _accountEpoch;
    final owner = widget.controller.sessions.memberIdentity;
    busy = true;
    MemberScanToken? token;
    var failure = '';
    try {
      token = await repository.scanToken().timeout(const Duration(seconds: 15));
    } on JovxApiException catch (e) {
      failure = memberCardError(e.code);
    } catch (_) {
      failure = memberCardError('');
    }
    if (!_isCurrent(epoch, owner)) return;
    setState(() {
      busy = false;
      credential = token;
      error = failure;
    });
    _startExpiryTicker();
  }

  void _startExpiryTicker() {
    expiryTicker?.cancel();
    if (!_tickerEnabled || !_appResumed || credential == null) return;
    if (credential!.remainingSeconds() <= 0) {
      if (credential!.offline) {
        Future<void>.microtask(_renewOfflineCode);
      }
      return;
    }
    expiryTicker = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        final current = credential;
        if (!mounted || current == null) {
          timer.cancel();
          return;
        }
        if (current.remainingSeconds() <= 0) {
          timer.cancel();
          if (current.offline) unawaited(_renewOfflineCode());
        }
        if (mounted) setState(() {});
      },
    );
  }

  Future<void> _copyMemberNumber(String value) async {
    if (value.trim().isEmpty || value == '—') return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    showJovxSnack(context, 'تم نسخ رقم العضوية.');
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.controller.member;

    if (member == null && widget.controller.loggedIn) {
      return ColoredBox(
        color: JovxColors.softWhite,
        child: SafeArea(child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const JovxV3BrandRow(),
            if (widget.controller.memberRefreshing || busy)
              const JovxSkeletonBar(height: 330, radius: 24)
            else
              _InlineError(message: 'تعذر تحميل بيانات البطاقة. أعد المحاولة.',
                onRetry: load),
          ],
        )),
      );
    }

    if (member == null) {
      return const ColoredBox(
        color: JovxColors.softWhite,
        child: Center(child: Text('سجل دخولك لفتح البطاقة الرقمية')),
      );
    }

    final current = credential;
    final remaining = current?.remainingSeconds() ?? 0;
    final valid = current != null && remaining > 0;
    return RefreshIndicator(
      onRefresh: load,
      color: JovxColors.emerald,
      backgroundColor: JovxColors.softWhite,
      child: ColoredBox(
        color: JovxColors.softWhite,
        child: SafeArea(
          bottom: false,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
            children: [
              _CardTopHeader(
                controller: widget.controller,
                onProfileTap: widget.onSelectTab == null
                    ? null
                    : () => widget.onSelectTab!(4),
              ),
              const SizedBox(height: 2),
              Text(
                'بطاقتي',
                textAlign: TextAlign.center,
                style: JovxTypography.h2.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 14),
              _MembershipCardHero(
                memberName: member.name,
                memberNumber: member.displayMemberNumber,
                planName: member.planNameAr,
                expiresAt: member.expiresAt,
                daysRemaining: member.daysRemaining,
                membershipState: member.membershipState,
                validQr: valid,
                qrToken: current?.token ?? '',
                qrRemainingSeconds: remaining,
                loadingQr: busy,
                onRefreshQr: load,
                onCopyMemberNumber: () =>
                    _copyMemberNumber(member.displayMemberNumber),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SupportScreen())),
                icon: const Icon(Icons.support_agent_rounded),
                label: const Text('الدعم وخدمة العملاء'),
              ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 10),
                _InlineError(message: error, onRetry: load),
              ],
              if (_familySectionRelevant(member)) ...[
                const SizedBox(height: 18),
                _FamilyOverviewCard(
                  memberName: member.name,
                  memberStatus: member.status,
                  isPrimary: member.isPrimary,
                  overview: familyOverview,
                  profile: familyProfile,
                  loading: familyLoading,
                  error: familyError,
                  onManage: _openFamily,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _familySectionRelevant(dynamic member) {
    if (member.isFamily == true) return true;
    if ((member.familySlots as int) > 0) return true;
    final current = familyOverview;
    return current != null && (current.accounts.isNotEmpty || current.slots > 0);
  }
}

class _CardTopHeader extends StatelessWidget {
  final JovxController controller;
  final VoidCallback? onProfileTap;

  const _CardTopHeader({required this.controller, this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return JovxV3BrandRow(
      start: JovxV3CircleAction(tooltip: 'حسابي', onPressed: onProfileTap,
        child: const Icon(Icons.person_outline_rounded)),
      end: NotificationBell(controller: controller,
        initialLoadDelay: const Duration(milliseconds: 900)),
    );
  }
}

class _MembershipCardHero extends StatelessWidget {
  final String memberName;
  final String memberNumber;
  final String planName;
  final DateTime? expiresAt;
  final int daysRemaining;
  final JovxMembershipState membershipState;
  final bool validQr;
  final String qrToken;
  final int qrRemainingSeconds;
  final bool loadingQr;
  final VoidCallback onRefreshQr;
  final VoidCallback onCopyMemberNumber;

  const _MembershipCardHero({
    required this.memberName,
    required this.memberNumber,
    required this.planName,
    required this.expiresAt,
    required this.daysRemaining,
    required this.membershipState,
    required this.validQr,
    required this.qrToken,
    required this.qrRemainingSeconds,
    required this.loadingQr,
    required this.onRefreshQr,
    required this.onCopyMemberNumber,
  });

  @override
  Widget build(BuildContext context) {
    final stateLabel = JovxMemberPresentation.stateLabel(membershipState);

    return JovxBrandPanel(
      padding: const EdgeInsets.all(JovxSpacing.md),
      child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 340;
                final qrSize = compact ? 108.0 : 120.0;
                return Column(
                  children: [
                    Row(
                      textDirection: TextDirection.rtl,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: qrSize,
                          child: Column(
                            children: [
                              const Text(
                                'اعرض الرمز عند الشريك',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: JovxColors.mintSoft,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _QrPanel(
                                size: qrSize,
                                loading: loadingQr,
                                valid: validQr,
                                data: qrToken,
                                onRefresh: onRefreshQr,
                              ),
                              const SizedBox(height: 7),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.verified_user_rounded,
                                    color: JovxColors.warmAccent,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      validQr
                                          ? 'آمن • $qrRemainingSeconds ث'
                                          : stateLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: JovxColors.mint,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: compact ? 10 : 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const JovxWordmark(
                                color: Colors.white,
                                symbolSize: 24,
                              ),
                              SizedBox(height: compact ? 15 : 20),
                              const Text(
                                'الاسم',
                                style: TextStyle(
                                  color: JovxColors.lightGray,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                memberName.trim().isEmpty ? 'عضو JOVX' : memberName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18.5,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 11),
                              const Text(
                                'رقم العضوية',
                                style: TextStyle(
                                  color: JovxColors.lightGray,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 3),
                              InkWell(
                                onTap: onCopyMemberNumber,
                                borderRadius: BorderRadius.circular(JovxRadii.xs),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    textDirection: TextDirection.ltr,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          memberNumber,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.copy_rounded,
                                        size: 16,
                                        color: JovxColors.emerald,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (planName.trim().isNotEmpty) ...[
                                const SizedBox(height: 9),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .08),
                                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                                  ),
                                  child: Text(
                                    planName.trim(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: JovxColors.mintSoft,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Divider(color: Colors.white.withValues(alpha: .16), height: 1),
                    const SizedBox(height: 11),
                    Row(
                      children: [
                        Expanded(
                          child: _HeroMeta(
                            label: 'الحالة',
                            value: stateLabel,
                            icon: Icons.verified_outlined,
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroMeta(
                            label: 'تاريخ الانتهاء',
                            value: _cardLongDate(expiresAt),
                            icon: Icons.calendar_month_outlined,
                          ),
                        ),
                        _HeroDivider(),
                        Expanded(
                          child: _HeroMeta(
                            label: 'الأيام المتبقية',
                            value: '${daysRemaining < 0 ? 0 : daysRemaining} يوم',
                            icon: Icons.hourglass_bottom_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
      ),
    );
  }
}

class _QrPanel extends StatelessWidget {
  final double size;
  final bool loading;
  final bool valid;
  final String data;
  final VoidCallback onRefresh;

  const _QrPanel({
    required this.size,
    required this.loading,
    required this.valid,
    required this.data,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(JovxRadii.md),
      child: InkWell(
        onTap: valid || loading ? null : onRefresh,
        borderRadius: BorderRadius.circular(JovxRadii.md),
        child: Container(
          width: size,
          height: size,
          padding: EdgeInsets.all(size < 120 ? 8 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(JovxRadii.md),
            border: Border.all(
              color: valid ? JovxColors.warmAccent : JovxColors.lightGray,
              width: valid ? 1.5 : 1,
            ),
          ),
          child: loading
              ? const Center(
                  child: SizedBox.square(
                    dimension: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                )
              : valid
                  ? MemberQrCode(data: data, size: size - 20)
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 46,
                          color: JovxColors.evergreen,
                        ),
                        SizedBox(height: 5),
                        Text(
                          'تحديث الرمز',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: JovxColors.evergreen,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}

class _HeroMeta extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _HeroMeta({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 16, color: JovxColors.emerald),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: JovxColors.lightGray, fontSize: 9.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _HeroDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 42,
      color: Colors.white.withValues(alpha: .14),
    );
  }
}

class _FamilyOverviewCard extends StatelessWidget {
  final String memberName;
  final String memberStatus;
  final bool isPrimary;
  final FamilyOverview? overview;
  final FamilyProfile? profile;
  final bool loading;
  final String error;
  final VoidCallback onManage;

  const _FamilyOverviewCard({
    required this.memberName,
    required this.memberStatus,
    required this.isPrimary,
    required this.overview,
    required this.profile,
    required this.loading,
    required this.error,
    required this.onManage,
  });

  @override
  Widget build(BuildContext context) {
    final data = isPrimary ? overview : profile;
    final slots = overview?.slots ?? 0;
    final used = overview?.used ?? 0;
    final people = _people();

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: JovxShadows.card,
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.family_restroom_rounded, color: JovxColors.evergreen),
              const SizedBox(width: 8),
              const Text(
                JovxFamilyStrings.membersTitle,
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onManage,
                icon: Icon(
                  isPrimary ? Icons.person_add_alt_1_rounded : Icons.manage_accounts_outlined,
                  size: 18,
                ),
                label: Text(
                  isPrimary
                      ? (slots > 0 && used >= slots ? JovxFamilyStrings.cardManage : JovxFamilyStrings.cardAdd)
                      : JovxFamilyStrings.cardDetails,
                ),
              ),
            ],
          ),
          if (loading && data == null) ...[
            const SizedBox(height: 8),
            const JovxSkeletonBar(height: 88, radius: 18),
          ] else if (people.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                for (final person in people.take(5))
                  Expanded(child: _FamilyPersonTile(person: person)),
              ],
            ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              error.isNotEmpty
                  ? error
                  : isPrimary
                      ? JovxFamilyStrings.cardEmptyHolder
                      : JovxFamilyStrings.cardEmptyMember,
              textAlign: TextAlign.center,
              style: JovxTypography.caption,
            ),
          ],
          if (slots > 0) ...[
            const SizedBox(height: 12),
            Text(
              JovxFamilyStrings.seatsUsed(used, slots),
              style: JovxTypography.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }

  List<_FamilyPerson> _people() {
    final result = <_FamilyPerson>[];
    if (isPrimary) {
      result.add(
        _FamilyPerson(
          name: memberName.trim().isEmpty ? JovxFamilyStrings.cardHolderFallback : memberName,
          status: memberStatus,
          primary: true,
        ),
      );
      for (final account in overview?.accounts ?? const <FamilyAccount>[]) {
        final name = account.name.trim();
        if (name.isEmpty) continue;
        result.add(_FamilyPerson(name: name, status: 'active', primary: false));
      }
    } else {
      final owner = profile?.holderName.trim() ?? '';
      if (owner.isNotEmpty) {
        result.add(_FamilyPerson(name: owner, status: 'active', primary: true));
      }
      result.add(
        _FamilyPerson(
          name: memberName.trim().isEmpty ? JovxFamilyStrings.youFallback : memberName,
          status: memberStatus,
          primary: false,
        ),
      );
    }
    return result;
  }
}

class _FamilyPerson {
  final String name;
  final String status;
  final bool primary;

  const _FamilyPerson({required this.name, required this.status, required this.primary});
}

class _FamilyPersonTile extends StatelessWidget {
  final _FamilyPerson person;

  const _FamilyPersonTile({required this.person});

  @override
  Widget build(BuildContext context) {
    final active = person.status.trim().toLowerCase() == 'active' || person.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: JovxColors.mintSoft,
              shape: BoxShape.circle,
              border: Border.all(color: JovxColors.mint, width: 1.5),
            ),
            child: Icon(
              person.primary ? Icons.person_rounded : Icons.person_outline_rounded,
              color: JovxColors.evergreen,
              size: 22,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _firstName(person.name),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
            decoration: BoxDecoration(
              color: active ? JovxColors.mintSoft : JovxColors.softGray,
              borderRadius: BorderRadius.circular(JovxRadii.pill),
            ),
            child: Text(
              person.primary ? 'أساسي' : active ? 'مفعل' : 'معلق',
              maxLines: 1,
              style: TextStyle(
                color: active ? JovxColors.evergreen : JovxColors.gray,
                fontSize: 8.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Retained for the next card-summary composition without affecting this RC.
// ignore: unused_element
class _UsageSummaryCard extends StatelessWidget {
  final int totalSavings;
  final int? totalOperations;
  final int points;

  const _UsageSummaryCard({
    required this.totalSavings,
    required this.totalOperations,
    required this.points,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: JovxShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.bar_chart_rounded, color: JovxColors.evergreen),
              SizedBox(width: 8),
              Text(
                'ملخص استخدام البطاقة',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  icon: Icons.account_balance_wallet_outlined,
                  label: 'إجمالي التوفير',
                  value: '${JovxCurrency.formatSyp(totalSavings)} SYP',
                  tint: JovxColors.mintSoft,
                ),
              ),
              _SummaryDivider(),
              Expanded(
                child: _SummaryMetric(
                  icon: Icons.receipt_long_outlined,
                  label: 'إجمالي العمليات',
                  value: totalOperations == null
                      ? '—'
                      : JovxCurrency.formatNumber(totalOperations!),
                  tint: JovxColors.softWhite,
                ),
              ),
              _SummaryDivider(),
              Expanded(
                child: _SummaryMetric(
                  icon: Icons.star_rounded,
                  label: 'إجمالي النقاط',
                  value: JovxCurrency.formatNumber(points),
                  tint: JovxColors.warmSoft,
                  accent: JovxColors.warmAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final Color accent;

  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    this.accent = JovxColors.evergreen,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          child: Icon(icon, color: accent, size: 19),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: JovxColors.gray, fontSize: 10.5),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            textDirection: TextDirection.ltr,
            style: const TextStyle(
              color: JovxColors.evergreen,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 72, color: JovxColors.lightGray);
  }
}

// Retained for the next card-security composition without affecting this RC.
// ignore: unused_element
class _SecurityNote extends StatelessWidget {
  const _SecurityNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: JovxColors.mintSoft,
        borderRadius: BorderRadius.circular(JovxRadii.lg),
      ),
      child: const Row(
        children: [
          Icon(Icons.shield_outlined, color: JovxColors.evergreen, size: 24),
          SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'استخدم بطاقتك بأمان',
                  style: TextStyle(
                    color: JovxColors.evergreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'رمز المسح مؤقت، وبطاقتك شخصية وغير قابلة للتحويل.',
                  style: TextStyle(color: JovxColors.gray, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _InlineError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(JovxSpacing.sm),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0EF),
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: JovxColors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: JovxColors.error, fontSize: 12),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
        ],
      ),
    );
  }
}

class MemberQrCode extends StatelessWidget {
  final String data;
  final double size;

  const MemberQrCode({
    super.key,
    required this.data,
    this.size = 220,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'رمز QR لبطاقة JOVX',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: QrImageView(
          data: data,
          version: QrVersions.auto,
          size: size,
          padding: EdgeInsets.zero,
          backgroundColor: Colors.white,
          eyeStyle: const QrEyeStyle(
            eyeShape: QrEyeShape.square,
            color: Colors.black,
          ),
          dataModuleStyle: const QrDataModuleStyle(
            dataModuleShape: QrDataModuleShape.square,
            color: Colors.black,
          ),
          errorCorrectionLevel: QrErrorCorrectLevel.M,
        ),
      ),
    );
  }
}

String _cardLongDate(DateTime? value) {
  if (value == null) return '—';
  const months = <String>[
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  return '${value.day} ${months[value.month - 1]} ${value.year}';
}

String _firstName(String value) {
  final clean = value.trim();
  if (clean.isEmpty) return 'عضو';
  return clean.split(RegExp(r'\s+')).first;
}

String memberCardError(String code) {
  return switch (code) {
    'AUTH_REQUIRED' || 'INVALID_SESSION' =>
      'انتهت جلسة العضو. سجّل الدخول من جديد.',
    'MEMBERSHIP_NOT_ACTIVE' => 'العضوية غير فعالة.',
    'MEMBERSHIP_NOT_STARTED' => 'العضوية لم تبدأ بعد.',
    'MEMBERSHIP_EXPIRED' => 'انتهت صلاحية العضوية.',
    'CARD_NOT_ACTIVE' => 'لا توجد بطاقة رقمية فعالة لهذا الحساب.',
    'OFFLINE_CODE_EXPIRED' => 'اتصل بالإنترنت لتجديد رمز بطاقتك.',
    'SCAN_TOKEN_RATE_LIMIT' =>
      'تم تحديث الرمز مرات كثيرة. انتظر قليلًا ثم حاول مجددًا.',
    'NETWORK_TIMEOUT' => 'الاتصال بطيء. حاول مرة أخرى.',
    'NETWORK_ERROR' => 'تعذر الاتصال بالسيرفر.',
    _ => 'تعذر إنشاء رمز البطاقة الآن.',
  };
}

String _familyError(String code) {
  return switch (code) {
    'AUTH_REQUIRED' || 'INVALID_SESSION' => JovxFamilyStrings.cardSessionEnded,
    'NETWORK_TIMEOUT' || 'NETWORK_ERROR' => JovxFamilyStrings.cardConnection,
    _ => JovxFamilyStrings.loadCardFailed,
  };
}
