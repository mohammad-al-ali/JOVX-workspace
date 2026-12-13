import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/config/jovx_config.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_typography.dart';
import '../data/daily_rewards_repository.dart';
import '../domain/daily_reward_models.dart';
import 'daily_scratch_screen.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

/// The corner radius of the sponsored ad banner this card sits under.
const double _adRadius = 16;

class DailyRewardHomeCard extends StatefulWidget {
  final JovxController controller;
  final DailyRewardsRepository? repository;
  final bool compact;

  /// False while the feature is unreleased: the card makes no reward requests
  /// and a tap only says that it is coming soon.
  final bool released;

  static const comingSoonMessage =
      'امسح واربح قريباً. خلّيك قريب لتكون أول الرابحين';

  const DailyRewardHomeCard({
    super.key,
    required this.controller,
    this.repository,
    this.compact = false,
    this.released = JovxConfig.dailyScratchReleased,
  });

  @override
  State<DailyRewardHomeCard> createState() => _DailyRewardHomeCardState();
}

enum _DailyRewardUiState {
  loading,
  available,
  usedToday,
  nextAttempt,
  error,
  disabled,
}

class _DailyRewardHomeCardState extends State<DailyRewardHomeCard> {
  late final DailyRewardsRepository repository;
  Timer? _initialStatusTimer;
  bool opening = false;
  bool failed = false;
  bool checking = false;
  DailyRewardStatus? fetchedStatus;
  DailyRewardStatus? observedStatus;

  @override
  void initState() {
    super.initState();
    repository =
        widget.repository ??
        DailyRewardsRepository(sessions: widget.controller.sessions);
    observedStatus = widget.controller.dailyRewardStatus;
    if (widget.released &&
        widget.controller.loggedIn &&
        widget.controller.dailyRewardStatus == null) {
      // Bootstrap already fetches this status. Give it time to complete
      // before issuing the standalone fallback request.
      _initialStatusTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted ||
            opening ||
            fetchedStatus != null ||
            widget.controller.dailyRewardStatus != null)
          return;
        unawaited(_loadStatus());
      });
    }
  }

  @override
  void dispose() {
    _initialStatusTimer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant DailyRewardHomeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final latest = widget.controller.dailyRewardStatus;
    if (!identical(latest, observedStatus)) {
      observedStatus = latest;
      fetchedStatus = null;
      if (latest != null) {
        _initialStatusTimer?.cancel();
        failed = false;
      }
    }
  }

  Future<void> _loadStatus() async {
    if (!mounted || checking || !widget.controller.loggedIn) return;
    setState(() {
      checking = true;
      failed = false;
    });
    try {
      final status = await repository.status().timeout(
        const Duration(seconds: 15),
      );
      if (mounted) setState(() => fetchedStatus = status);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    showJovxSnack(context, message);
  }

  Future<void> _open() async {
    if (!widget.released) {
      HapticFeedback.selectionClick();
      _showMessage(DailyRewardHomeCard.comingSoonMessage);
      return;
    }
    if (opening || checking) return;
    if (!widget.controller.loggedIn) {
      _showMessage('سجّل الدخول أولاً لفتح المكافأة اليومية.');
      return;
    }
    _initialStatusTimer?.cancel();
    setState(() {
      opening = true;
      failed = false;
    });
    HapticFeedback.selectionClick();
    try {
      final status = await repository.status().timeout(
        const Duration(seconds: 15),
      );
      if (!mounted) return;
      setState(() => fetchedStatus = status);
      if (!status.programEnabled) {
        _showMessage('المكافآت اليومية موقوفة حالياً.');
        return;
      }
      if (!status.eligible || widget.controller.member?.isFamily == true) {
        _showMessage('المكافأة اليومية غير متاحة لهذه العضوية.');
        return;
      }
      final existing = status.claim;
      final canResume =
          existing != null &&
          existing.id.isNotEmpty &&
          !existing.revealed &&
          !existing.expired;
      if (!canResume && (status.alreadyPlayed || existing?.revealed == true)) {
        _showMessage('استخدمت مكافأتك اليوم. عد غداً لمحاولة جديدة.');
        return;
      }
      if (!canResume && !status.available) {
        _showMessage('لا توجد مكافأة متاحة الآن. حاول لاحقاً.');
        return;
      }
      final DailyRewardClaim claim;
      if (existing != null && canResume) {
        claim = existing;
      } else {
        claim = await repository.reserve().timeout(const Duration(seconds: 15));
      }
      if (claim.id.isEmpty || claim.expired) {
        throw StateError('Invalid daily reward reservation');
      }
      if (claim.revealed) {
        _showMessage('استخدمت مكافأتك اليوم. عد غداً لمحاولة جديدة.');
        await _loadStatus();
        return;
      }
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (routeContext) => DailyScratchScreen(
            claim: claim,
            repository: repository,
            onRevealed: (_) =>
                unawaited(widget.controller.refreshPointsBalance()),
            onDone: () => Navigator.pop(routeContext),
          ),
        ),
      );
      if (!mounted) return;
      // Member refresh must not hold the home action in a busy state.
      unawaited(widget.controller.refreshMember());
      unawaited(widget.controller.refreshPointsBalance());
      await _loadStatus();
    } catch (_) {
      if (mounted) {
        setState(() => failed = true);
        showJovxSnack(context, 'تعذر تجهيز هديتك الآن. تحقق من الإنترنت وحاول مرة ثانية.');
      }
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = fetchedStatus ?? widget.controller.dailyRewardStatus;
    final member = widget.controller.member;

    final disabled =
        !widget.controller.loggedIn ||
        member?.isFamily == true ||
        (status != null && (!status.eligible || !status.programEnabled));
    final waiting = !disabled && status == null;
    final pendingClaim = status?.claim;
    final continuing =
        pendingClaim != null &&
        pendingClaim.id.isNotEmpty &&
        !pendingClaim.revealed &&
        !pendingClaim.expired;
    final completed =
        !continuing &&
        (status?.alreadyPlayed == true || pendingClaim?.revealed == true);
    final available = status?.available == true && !completed;
    final comingSoon = !widget.released;
    final canTap = comingSoon || (!opening && !checking);
    final uiState = disabled
        ? _DailyRewardUiState.disabled
        : failed
        ? _DailyRewardUiState.error
        : waiting || opening || checking
        ? _DailyRewardUiState.loading
        : completed
        ? _DailyRewardUiState.usedToday
        : available || continuing
        ? _DailyRewardUiState.available
        : _DailyRewardUiState.nextAttempt;
    final subtitle = comingSoon
        ? 'شي حلو عم يتحضّر…'
        : switch (uiState) {
      _DailyRewardUiState.disabled =>
        !widget.controller.loggedIn
            ? 'سجّل الدخول لمعرفة مكافأتك'
            : status?.programEnabled == false
            ? 'المكافآت اليومية غير متاحة حالياً'
            : 'المكافأة غير متاحة لهذه العضوية',
      _DailyRewardUiState.loading => 'جار تجهيز محاولتك اليومية',
      _DailyRewardUiState.error => 'اضغط للمحاولة من جديد',
      _DailyRewardUiState.usedToday => 'نلتقي بكرا بمحاولة جديدة',
      _DailyRewardUiState.nextAttempt => 'سنفعّلها تلقائياً عند توفرها',
      _DailyRewardUiState.available =>
        continuing ? 'ارجع للمسح واكشف جائزتك' : 'محاولتك اليومية جاهزة',
    };
    final actionLabel = comingSoon
        ? 'امسح'
        : failed
        ? 'إعادة المحاولة'
        : continuing && !disabled
        ? 'كمّل'
        : available && !disabled
        ? 'جرّب حظك'
        : 'تحقّق';

    if (widget.compact) {
      return Material(color: const Color(0xFFFFF9EE), borderRadius: BorderRadius.circular(JovxRadii.lg), clipBehavior: Clip.antiAlias,
        child: InkWell(key: const ValueKey('daily-reward-action'), onTap: canTap ? _open : null,
          child: Padding(padding: const EdgeInsets.all(JovxSpacing.md), child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.event_available_rounded, color: JovxColors.evergreen, size: 30),
            const SizedBox(height: 8), Text('امسح واربح', textAlign: TextAlign.center, style: JovxTypography.label.copyWith(color: JovxColors.evergreen, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4), Text(subtitle, textAlign: TextAlign.center, style: JovxTypography.caption.copyWith(color: const Color(0xFF635335))),
            if (!canTap) const Padding(padding: EdgeInsets.only(top: 8), child: SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))),
          ])),
        ));
    }

    // The same frame as the sponsored ad above it on Home: full width, 16:7
    // and 16 px corners (owner request 2026-12-13), so the content sits in
    // one row: badge, text, action.
    final content = AspectRatio(
      aspectRatio: 16 / 7,
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFAEC), Color(0xFFFFE3AB)],
          ),
          borderRadius: BorderRadius.circular(_adRadius),
          border: Border.all(color: const Color(0xFFEACB8B)),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF287B59), JovxColors.evergreen],
                ),
              ),
              child: const Icon(
                Icons.stars_rounded,
                color: Color(0xFFFFE3A5),
                size: 36,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'امسح واربح',
                      style: JovxTypography.title.copyWith(
                        color: JovxColors.evergreen,
                        fontSize: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: JovxTypography.caption.copyWith(
                      color: const Color(0xFF635335),
                    ),
                  ),
                  if (!comingSoon) ...[
                    const SizedBox(height: 2),
                    Text(
                      completed
                          ? 'تمت المحاولة اليوم'
                          : disabled
                          ? 'تحقق من حالة المكافأة'
                          : 'امسح البطاقة واكتشف هديتك',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: JovxTypography.caption.copyWith(
                        color: JovxColors.evergreen,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 84),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: JovxColors.evergreen,
                borderRadius: BorderRadius.circular(JovxRadii.md),
              ),
              child: canTap
                  ? Text(
                      actionLabel,
                      textAlign: TextAlign.center,
                      style: JovxTypography.buttonLabel.copyWith(
                        color: Colors.white,
                      ),
                    )
                  : const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const ValueKey('daily-reward-action'),
        onTap: canTap ? _open : null,
        borderRadius: BorderRadius.circular(_adRadius),
        child: content,
      ),
    );
  }
}
