import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_family_strings.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import 'home_redesign_widgets.dart';
import '../../../core/localization/jovx_l10n.dart';

/// Which savings total the Home card is showing.
enum HomeSavingsScope { personal, family }

/// How far [savings] has come towards paying back [cardPrice], from 0 to 1.
double homeSavingsPayback(int savings, int cardPrice) {
  if (cardPrice <= 0 || savings <= 0) return 0;
  return (savings / cardPrice).clamp(0.0, 1.0).toDouble();
}

/// Home savings card: a "mine / my family" switch, the selected total counting
/// up from zero, a capsule progress bar towards the card price with a light
/// sweeping along it, and the member's points balance, which stays put when the
/// switch moves.
class HomeSavingsCard extends StatefulWidget {
  final int personalSavings, familySavings, pointsBalance;

  /// A family member sees only his own savings: no «توفير عائلتي» switch and no
  /// household total.
  final bool showFamilyScope;

  /// A family member's points are the holder's whole balance, read only:
  /// «رصيد صاحب البطاقة» with the line that his points go to the holder.
  final bool pointsOfHolder;

  /// What the member paid for the card. Without it there is nothing to measure
  /// the savings against, so the progress bar is left out.
  final int? cardPrice;
  final bool hasActivity, loading, unavailable, stale;
  final VoidCallback? onSavingsTap, onPointsTap;

  /// Shown at the top of the panel, above the switch.
  final Widget? header;

  /// Edge-to-edge panel pinned to the top of the screen: only the bottom
  /// corners are rounded and [topInset] keeps the content below the status bar.
  final bool fullBleed;
  final double topInset;

  const HomeSavingsCard({
    super.key,
    required this.personalSavings,
    required this.familySavings,
    required this.cardPrice,
    required this.pointsBalance,
    required this.hasActivity,
    required this.loading,
    required this.unavailable,
    required this.stale,
    this.showFamilyScope = true,
    this.pointsOfHolder = false,
    this.onSavingsTap,
    this.onPointsTap,
    this.header,
    this.fullBleed = false,
    this.topInset = 0,
  });

  @override
  State<HomeSavingsCard> createState() => _HomeSavingsCardState();
}

class _HomeSavingsCardState extends State<HomeSavingsCard>
    with TickerProviderStateMixin {
  static const _countDuration = Duration(milliseconds: 1200);

  /// Text and icons on the gold points bar.
  static const _onGold = Color(0xFF063E2D);

  late final AnimationController _count = AnimationController(
    vsync: this,
    duration: _countDuration,
  );
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  HomeSavingsScope _scope = HomeSavingsScope.personal;
  double _from = 0, _to = 0;
  bool _showTotals = false;
  bool _reduceMotion = false;

  bool get _hasValue => !widget.loading && !widget.unavailable;

  int get _target {
    if (!_hasValue) return 0;
    return _scope == HomeSavingsScope.personal
        ? widget.personalSavings
        : widget.familySavings;
  }

  double get _shown =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_count.value);

  int get _shownAmount => _count.isAnimating ? _shown.round() : _to.round();

  int get _price => widget.cardPrice ?? 0;

  bool get _priced => _price > 0;

  double get _progress =>
      _hasValue ? homeSavingsPayback(_shown.round(), _price) : 0;

  @override
  void initState() {
    super.initState();
    _to = _target.toDouble();
    _count.forward();
  }

  /// The light only sweeps while there is a filled part to sweep along, so a
  /// loading or empty card costs no frames. At rest it sits outside the bar.
  void _syncShimmer() {
    // The same light also crosses the points bar, which is always on screen.
    final run =
        !_reduceMotion &&
        ((_hasValue && homeSavingsPayback(_target, _price) > 0) ||
            widget.pointsBalance > 0);
    if (!run) {
      _shimmer.reset();
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _count.value = 1;
    _syncShimmer();
  }

  @override
  void didUpdateWidget(HomeSavingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _retarget();
  }

  void _retarget() {
    _syncShimmer();
    final next = _target.toDouble();
    if (next == _to) return;
    _from = _shown;
    _to = next;
    if (_reduceMotion) {
      _count.value = 1;
    } else {
      _count.forward(from: 0);
    }
  }

  void _select(HomeSavingsScope scope) {
    if (scope == _scope) return;
    setState(() => _scope = scope);
    _retarget();
  }

  @override
  void dispose() {
    _count.dispose();
    _shimmer.dispose();
    super.dispose();
  }

  String _hint(double progress) {
    if (widget.loading) return jovxL10n.homeSavingsUpdating;
    if (widget.unavailable) return jovxL10n.homeSavingsUpdateFailed;
    if (!widget.hasActivity) return jovxL10n.homeSavingsStartsWithPurchase;
    final personal = _scope == HomeSavingsScope.personal;
    if (progress >= 1) {
      return personal
          ? jovxL10n.homeCardValueRecovered
          : jovxL10n.homeFamilyRecoveredValue;
    }
    if (widget.stale && !_showTotals) return jovxL10n.homeSavingsLastAvailable;
    if (_showTotals) {
      return jovxL10n.homeSavingsOfTarget(JovxCurrency.formatSyp(_target), JovxCurrency.formatSyp(_price));
    }
    final remaining = math.max(0, _price - _target);
    return jovxL10n.homeSavingsRemaining(JovxCurrency.formatSyp(remaining), personal ? jovxL10n.homeRecoverCardValue : jovxL10n.homeRecoverFamilyValue);
  }

  @override
  Widget build(BuildContext context) {
    final personal = _scope == HomeSavingsScope.personal;
    final settledProgress = _hasValue
        ? homeSavingsPayback(_target, _price)
        : 0.0;
    final canToggleHint =
        _priced && _hasValue && widget.hasActivity && settledProgress < 1;
    // Without a price only the messages about the savings themselves remain.
    final showHint =
        _priced || !_hasValue || !widget.hasActivity || widget.stale;
    return Material(
      key: const Key('home-savings-card'),
      color: homeCardForest,
      borderRadius: widget.fullBleed
          ? const BorderRadius.vertical(bottom: Radius.circular(32))
          : BorderRadius.circular(26),
      clipBehavior: Clip.antiAlias,
      // The brand gradient and faint JOVX mark of the other green panels
      // (owner choice 2026-12-05, design 1).
      child: Ink(
        decoration: const BoxDecoration(gradient: jovxBrandGradient),
        child: Stack(
          children: [
            const Positioned.fill(child: JovxBrandArtwork()),
            Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                (widget.header == null ? 16 : 0) + widget.topInset,
                18,
                widget.fullBleed ? 12 : 8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.header != null) ...[
                    widget.header!,
                    const SizedBox(height: 6),
                  ],
                  if (widget.showFamilyScope) ...[
                    Center(
                      child: _ScopeSwitch(scope: _scope, onChanged: _select),
                    ),
                    const SizedBox(height: 18),
                  ],
                  InkWell(
                    onTap: widget.onSavingsTap,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            personal ? jovxL10n.savingsMyTotal : jovxL10n.homeFamilyTotalSavings,
                            style: JovxTypography.label.copyWith(
                              color: homeCardCream.withValues(alpha: .78),
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                AnimatedBuilder(
                                  animation: _count,
                                  builder: (context, _) => Text(
                                    _hasValue
                                        ? JovxCurrency.formatSyp(_shownAmount)
                                        : '—',
                                    key: const Key('home-savings-amount'),
                                    textDirection: TextDirection.ltr,
                                    style: JovxTypography.numericDisplay
                                        .copyWith(
                                          color: homeCardCream,
                                          fontSize: 40,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  jovxL10n.commonCurrencySyp,
                                  style: JovxTypography.label.copyWith(
                                    color: homeCardCream.withValues(alpha: .85),
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_priced) ...[
                    const SizedBox(height: 12),
                    RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _count,
                        builder: (context, _) => CustomPaint(
                          key: const Key('home-savings-progress'),
                          size: const Size(
                            double.infinity,
                            _CapsulePainter.height,
                          ),
                          painter: _CapsulePainter(
                            progress: _progress,
                            shimmer: _shimmer,
                            rtl:
                                Directionality.of(context) == TextDirection.rtl,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  if (showHint)
                    InkWell(
                      key: const Key('home-savings-hint'),
                      onTap: canToggleHint
                          ? () => setState(() => _showTotals = !_showTotals)
                          : null,
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  text: _hint(settledProgress),
                                  children: [
                                    if (canToggleHint)
                                      // Tells the member this line switches between
                                      // "left to go" and "saved of price" on tap.
                                      WidgetSpan(
                                        alignment: PlaceholderAlignment.middle,
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          margin:
                                              const EdgeInsetsDirectional.only(
                                                start: 6,
                                              ),
                                          decoration: BoxDecoration(
                                            color: homeCardCream.withValues(
                                              alpha: .14,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.swap_vert_rounded,
                                            color: homeCardGold,
                                            size: 14,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                style: JovxTypography.caption.copyWith(
                                  color: _hasValue
                                      ? homeCardCream.withValues(alpha: .92)
                                      : homeCardGold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_hasValue && _priced)
                              AnimatedBuilder(
                                animation: _count,
                                builder: (context, _) => Text(
                                  '${(_progress * 100).round()}%',
                                  textDirection: TextDirection.ltr,
                                  style: JovxTypography.label.copyWith(
                                    color: homeCardGold,
                                    fontSize: 13,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  // The points balance is a solid gold bar so it stands out from the
                  // forest panel; a band of light crosses it to show it is tappable.
                  Material(
                    key: const Key('home-savings-points-bar'),
                    color: homeCardGold,
                    borderRadius: BorderRadius.circular(999),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.onPointsTap,
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              8,
                              8,
                              10,
                              8,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: const BoxDecoration(
                                    color: homeCardForest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.stars_rounded,
                                    color: homeCardGold,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    jovxL10n.homeMyPointsBalance,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: JovxTypography.label.copyWith(
                                      color: _onGold,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                // Scales down instead of overflowing at large text
                                // sizes.
                                ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 160,
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        TweenAnimationBuilder<double>(
                                          tween: Tween(
                                            begin: 0,
                                            end: math
                                                .max(0, widget.pointsBalance)
                                                .toDouble(),
                                          ),
                                          duration: _reduceMotion
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 900,
                                                ),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, value, _) => Text(
                                            JovxCurrency.formatNumber(
                                              value.round(),
                                            ),
                                            key: const Key(
                                              'home-savings-points',
                                            ),
                                            textDirection: TextDirection.ltr,
                                            style: JovxTypography.numericDisplay
                                                .copyWith(
                                                  color: _onGold,
                                                  fontSize: 22,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          jovxL10n.commonPointUnit,
                                          style: JovxTypography.caption
                                              .copyWith(
                                                color: _onGold,
                                                fontSize: 12,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.chevron_right,
                                  color: _onGold,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            child: IgnorePointer(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: _SheenPainter(
                                    shimmer: _shimmer,
                                    rtl:
                                        Directionality.of(context) ==
                                        TextDirection.rtl,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.pointsOfHolder) ...[
                    const SizedBox(height: 6),
                    Center(
                      child: Text(
                        JovxFamilyStrings.pointsGoToHolder,
                        key: const Key('home-points-holder-note'),
                        style: JovxTypography.caption.copyWith(
                          color: homeCardCream.withValues(alpha: .78),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two equal halves with a thumb that slides to the selected one.
class _ScopeSwitch extends StatelessWidget {
  final HomeSavingsScope scope;
  final ValueChanged<HomeSavingsScope> onChanged;
  const _ScopeSwitch({required this.scope, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final personal = scope == HomeSavingsScope.personal;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 240),
      child: Container(
        height: 44,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: homeCardCream.withValues(alpha: .14),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              alignment: personal
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutCubic,
              child: FractionallySizedBox(
                widthFactor: .5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: homeCardCream,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                _segment(jovxL10n.homeMySavings, HomeSavingsScope.personal),
                _segment(jovxL10n.homeFamilySavings, HomeSavingsScope.family),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _segment(String label, HomeSavingsScope value) {
    final selected = scope == value;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          key: Key('home-savings-scope-${value.name}'),
          onTap: () => onChanged(value),
          borderRadius: BorderRadius.circular(999),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 250),
                style: JovxTypography.label.copyWith(
                  color: selected
                      ? const Color(0xFF063E2D)
                      : homeCardCream.withValues(alpha: .72),
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
                child: Text(label, maxLines: 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A soft band of light crossing its whole area in the reading direction, then
/// resting out of sight until the next pass.
class _SheenPainter extends CustomPainter {
  final Animation<double> shimmer;
  final bool rtl;

  _SheenPainter({required this.shimmer, required this.rtl})
    : super(repaint: shimmer);

  @override
  void paint(Canvas canvas, Size size) {
    if (shimmer.value == 0) return;
    final t = Curves.easeInOut.transform(shimmer.value);
    final band = size.width * .28;
    final centre = -band + (size.width + 2 * band) * t;
    double x(double distance) => rtl ? size.width - distance : distance;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x(centre - band), 0),
          Offset(x(centre + band), size.height),
          const [Color(0x00FFFFFF), Color(0x73FFFFFF), Color(0x00FFFFFF)],
          const [0, .5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_SheenPainter oldDelegate) => oldDelegate.rtl != rtl;
}

/// A rounded progress bar filling from the reading-direction start, with a soft
/// band of light that keeps travelling along the filled part.
class _CapsulePainter extends CustomPainter {
  static const height = 14.0;
  static const _goldDeep = Color(0xFFC99A35);
  static const _goldBright = Color(0xFFF6DC8C);

  final double progress;
  final Animation<double> shimmer;
  final bool rtl;

  _CapsulePainter({
    required this.progress,
    required this.shimmer,
    required this.rtl,
  }) : super(repaint: shimmer);

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = homeCardCream.withValues(alpha: .14),
    );
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return;

    // Even a tiny share stays visible as a full round dot.
    final width = math.min(size.width, math.max(height, size.width * p));
    // Canvas position of a distance measured from where the fill begins.
    Offset along(double distance) =>
        Offset(rtl ? size.width - distance : distance, height / 2);
    final fill = RRect.fromRectAndRadius(
      Rect.fromLTWH(rtl ? size.width - width : 0, 0, width, size.height),
      radius,
    );
    canvas.drawRRect(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(along(0), along(width), [
          _goldDeep,
          _goldBright,
        ]),
    );

    // The light starts just before the fill and leaves just past its end.
    final t = Curves.easeInOut.transform(shimmer.value);
    final centre = width * (2 * t - .5);
    canvas.drawRRect(
      fill,
      Paint()
        ..shader = ui.Gradient.linear(
          along(centre - width * .3),
          along(centre + width * .3),
          const [Color(0x00FFFFFF), Color(0xBFFFFFFF), Color(0x00FFFFFF)],
          const [0, .5, 1],
        ),
    );
  }

  @override
  bool shouldRepaint(_CapsulePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.rtl != rtl;
}
