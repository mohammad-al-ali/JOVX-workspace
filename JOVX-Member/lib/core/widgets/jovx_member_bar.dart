import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brand/jovx_mark.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_typography.dart';
import '../localization/jovx_shell_strings.dart';
import '../network/jovx_image_headers.dart';
import '../router/member_shell_scope.dart';
import 'jovx_brand_panel.dart';
import 'jovx_cached_network_image.dart';
import 'jovx_min_tap_target.dart';

/// The height of the member bar below the status bar. A green head reserves
/// the same height under the pinned bar.
const double jovxMemberBarHeight = 64;

/// Where the bar sits.
enum JovxBarTone {
  /// On a light page: cream bar, green marks.
  light,

  /// On the green head of a page: no background at rest, solid brand green
  /// once the page has scrolled under it; cream marks.
  onGreen,
}

/// The one top bar of every member page (owner request 2026-12-15).
///
/// Every member page shows the account button in the corner at the start (the
/// right one in Arabic, owner request 2026-12-16) and the notifications bell at
/// the end. Between them: on a tab the JOVX wordmark; on an inner page the back
/// button and the [title]; then the page-specific [actions] before the bell. The
/// two buttons come from [MemberShellScope]; a page outside the shell (sign-in,
/// partner mode, the PIN and account-deletion pages) finds none and shows none.
///
/// Use it as `Scaffold.appBar`, or pinned over a green head with
/// [JovxBarOverGreen]. It pads the status bar itself, so a page must not add a
/// top safe area under it.
class JovxMemberBar extends StatelessWidget implements PreferredSizeWidget {
  const JovxMemberBar({
    super.key,
    this.title,
    this.actions = const [],
    this.tone = JovxBarTone.light,
    this.solid = true,
    this.backgroundColor,
    this.showBack,
  });

  /// The page title; null shows the wordmark (the tabs).
  final String? title;

  /// Page-specific buttons, between the title and the bell.
  final List<Widget> actions;
  final JovxBarTone tone;

  /// For [JovxBarTone.onGreen]: whether the bar is solid green (page content
  /// is under it) or clear (the green head is under it).
  final bool solid;

  /// Overrides the light bar's cream background.
  final Color? backgroundColor;

  /// Overrides whether the back button shows; by default it shows when the
  /// page can be popped and has a title.
  final bool? showBack;

  @override
  Size get preferredSize => const Size.fromHeight(jovxMemberBarHeight);

  static const _gap = 0.0;

  @override
  Widget build(BuildContext context) {
    final onGreen = tone == JovxBarTone.onGreen;
    final inset = MediaQuery.paddingOf(context).top;
    final label = title;
    final back =
        showBack ??
        (label != null && (ModalRoute.of(context)?.canPop ?? false));
    final foreground = onGreen ? JovxColors.brandCream : JovxColors.evergreen;
    final background = onGreen
        ? (solid ? JovxColors.evergreen : Colors.transparent)
        : (backgroundColor ?? JovxColors.softWhite);
    final hasIcons = MemberShellScope.maybeOf(context) != null;

    final Widget heading;
    if (label == null) {
      heading = Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: JovxWordmark(symbolSize: 23, color: foreground),
        ),
      );
    } else {
      heading = Semantics(
        header: true,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: onGreen
              ? JovxTypography.title.copyWith(color: foreground, fontSize: 19)
              : (Theme.of(context).appBarTheme.titleTextStyle ??
                        JovxTypography.h3)
                    .copyWith(color: foreground),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: onGreen
          ? SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent,
            )
          : SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
            ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        color: background,
        height: inset + jovxMemberBarHeight,
        padding: EdgeInsets.only(top: inset),
        child: Padding(
          // The account button sits in the corner at the start; without it the
          // page keeps its own start padding.
          padding: EdgeInsetsDirectional.only(
            start: hasIcons ? 8 : (back ? (onGreen ? 8 : 4) : 16),
            end: 8,
          ),
          child: Row(
            children: [
              if (hasIcons) JovxMemberBarAccount(tone: tone),
              if (back) _BackButton(onGreen: onGreen),
              Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: back || hasIcons ? 4 : 0,
                  ),
                  child: heading,
                ),
              ),
              ...actions,
              if (hasIcons) ...[
                const SizedBox(width: _gap),
                JovxMemberBarBell(tone: tone),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onGreen});

  final bool onGreen;

  @override
  Widget build(BuildContext context) {
    void back() => Navigator.maybePop(context);
    if (onGreen) {
      return JovxBrandCircleButton(
        tooltip: JovxShellStrings.backTooltip,
        onPressed: back,
        child: const BackButtonIcon(),
      );
    }
    // The platform's own back button, as an app bar has.
    return BackButton(color: JovxColors.evergreen, onPressed: back);
  }
}

/// The account button: every member page shows it in the corner at the start
/// of its bar (the right one in Arabic). A circle of 40 with a touch area of 48;
/// the 4 px of touch area around it are inside the box so an ancestor hit-tests
/// them, and the circle sits 12 from the screen edge (8 bar padding and these
/// 4). Shows nothing outside [MemberShellScope].
class JovxMemberBarAccount extends StatelessWidget {
  const JovxMemberBarAccount({super.key, required this.tone});

  final JovxBarTone tone;

  @override
  Widget build(BuildContext context) {
    final scope = MemberShellScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    return SizedBox(
      height: 48,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 4),
          _AccountButton(scope: scope, tone: tone),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// The notifications bell: at the end of every member page's bar (the left one
/// in Arabic). Same sizes as [JovxMemberBarAccount]. Shows nothing outside
/// [MemberShellScope].
class JovxMemberBarBell extends StatelessWidget {
  const JovxMemberBarBell({super.key, required this.tone});

  final JovxBarTone tone;

  @override
  Widget build(BuildContext context) {
    final scope = MemberShellScope.maybeOf(context);
    if (scope == null) return const SizedBox.shrink();
    return SizedBox(
      height: 48,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 4),
          _BellButton(scope: scope, tone: tone),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Fill, ring and mark colour of the two circles.
({Color fill, Color ring, Color mark}) _circleColours(JovxBarTone tone) =>
    tone == JovxBarTone.onGreen
    ? (
        fill: JovxColors.brandCreamFill,
        ring: JovxColors.brandCreamRing,
        mark: JovxColors.brandCream,
      )
    : (
        fill: JovxColors.mintSoft,
        ring: JovxColors.lightGray,
        mark: JovxColors.evergreen,
      );

class _AccountButton extends StatelessWidget {
  const _AccountButton({required this.scope, required this.tone});

  final MemberShellScope scope;
  final JovxBarTone tone;

  @override
  Widget build(BuildContext context) {
    final colours = _circleColours(tone);
    // The circle stays 40; the touch area is 48. The tap target is outside the
    // tooltip: its own hit test would otherwise stop at the 40 box.
    return JovxMinTapTarget(
      child: Tooltip(
        message: JovxShellStrings.accountTooltip,
        child: Material(
          key: const Key('member-bar-account'),
          color: colours.fill,
          shape: CircleBorder(side: BorderSide(color: colours.ring)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: scope.openProfile,
            child: SizedBox.square(
              dimension: 40,
              child: Center(
                child: ValueListenableBuilder<String>(
                  valueListenable: scope.avatarUrl,
                  builder: (context, url, _) {
                    final person = Icon(
                      Icons.person_outline_rounded,
                      size: 23,
                      color: colours.mark,
                    );
                    if (url.isEmpty) return person;
                    return ClipOval(
                      child: JovxCachedNetworkImage(
                        url: url,
                        headers: jovxImageHeaders(url),
                        width: 40,
                        height: 40,
                        cacheWidth: 120,
                        cacheHeight: 120,
                        optimizeSupabase: false,
                        errorBuilder: () => person,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BellButton extends StatefulWidget {
  const _BellButton({required this.scope, required this.tone});

  final MemberShellScope scope;
  final JovxBarTone tone;

  @override
  State<_BellButton> createState() => _BellButtonState();
}

class _BellButtonState extends State<_BellButton>
    with SingleTickerProviderStateMixin {
  static const _forest = Color(0xFF07543B);

  /// One short swing of the bell every few seconds while there is news.
  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  late final Animation<double> _ringTurns = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(0), weight: 86),
    TweenSequenceItem(tween: Tween(begin: 0, end: .04), weight: 3),
    TweenSequenceItem(tween: Tween(begin: .04, end: -.033), weight: 4),
    TweenSequenceItem(tween: Tween(begin: -.033, end: .017), weight: 4),
    TweenSequenceItem(tween: Tween(begin: .017, end: 0), weight: 3),
  ]).animate(_ring);

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onGreen = widget.tone == JovxBarTone.onGreen;
    final colours = _circleColours(widget.tone);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder<int>(
      valueListenable: widget.scope.unreadCount,
      builder: (context, unread, _) {
        final ring = unread > 0 && !reduceMotion;
        if (ring && !_ring.isAnimating) {
          _ring.repeat();
        } else if (!ring && _ring.isAnimating) {
          _ring.reset();
        }
        final label = unread > 99 ? '99+' : '$unread';
        return JovxMinTapTarget(
          child: Tooltip(
            message: JovxShellStrings.notificationsTooltip,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Material(
                  key: const Key('member-bar-bell'),
                  color: colours.fill,
                  shape: CircleBorder(side: BorderSide(color: colours.ring)),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: widget.scope.openNotifications,
                    child: SizedBox.square(
                      dimension: 40,
                      child: Center(
                        child: RotationTransition(
                          turns: _ringTurns,
                          alignment: const Alignment(0, -.8),
                          child: Icon(
                            Icons.notifications_none_rounded,
                            size: 23,
                            color: colours.mark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (unread > 0)
                  PositionedDirectional(
                    end: -3,
                    top: -3,
                    child: IgnorePointer(
                      child: Container(
                        key: const Key('notification-bell-badge'),
                        constraints: const BoxConstraints(minWidth: 19),
                        height: 19,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          // The count stays red so it reads as news (owner,
                          // 2026-12-02).
                          color: JovxColors.error,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: onGreen ? _forest : JovxColors.softWhite,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          label,
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A page whose head is green: [child] (a scrolling page that starts with a
/// [JovxBrandTopPanel] or Home's savings card) fills the frame and a
/// [JovxMemberBar] of [JovxBarTone.onGreen] stays pinned over it.
///
/// At rest the bar is clear, so the green head shows through with no seam; once
/// the page has scrolled under it the bar turns solid brand green. Status bar
/// icons stay light. Put the page's loading and error states inside the frame
/// too, so they have the bar as well.
class JovxBarOverGreen extends StatefulWidget {
  const JovxBarOverGreen({
    super.key,
    this.title,
    this.actions = const [],
    required this.child,
  });

  /// The page title; null shows the wordmark (the tabs).
  final String? title;
  final List<Widget> actions;
  final Widget child;

  @override
  State<JovxBarOverGreen> createState() => _JovxBarOverGreenState();
}

class _JovxBarOverGreenState extends State<JovxBarOverGreen> {
  bool _solid = false;

  bool _scrolled(ScrollNotification notification) {
    // Only the page's own vertical scroll: a strip inside it has a deeper one.
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final solid = notification.metrics.pixels > 0.5;
    if (solid != _solid) setState(() => _solid = solid);
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: _scrolled,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            PositionedDirectional(
              top: 0,
              start: 0,
              end: 0,
              child: JovxMemberBar(
                title: widget.title,
                actions: widget.actions,
                tone: JovxBarTone.onGreen,
                solid: _solid,
              ),
            ),
          ],
        ),
      );
}
