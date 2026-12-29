import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/sponsored_ads.dart';
import 'sponsored_ads_controller.dart';
import '../../../core/localization/jovx_l10n.dart';

/// Design 1 (owner choice 2026-12-04): a full-width picture with the title on
/// a dark band and an "ad" label. Several ads can be swiped and turn by
/// themselves, with dots; this is the same on every place (Home, Store and the
/// partners list). One ad shows alone, without dots. Nothing at all while the
/// place has no ad.
///
/// A view is counted when the shown ad's picture has loaded and at least half
/// of the banner is on screen, in a tab that is showing; once per ad and
/// visit of the tab (see [SponsoredAdsController.newVisit]). A click is
/// counted when [onOpen] opened a page, or for an ad without a destination.
class SponsoredAdBanner extends StatefulWidget {
  final SponsoredAdsController controller;

  /// Opens the ad's destination; returns whether a page was opened.
  final Future<bool> Function(SponsoredAd ad) onOpen;
  final double aspectRatio;
  final EdgeInsetsGeometry padding;

  /// Time between two ads of the carousel.
  final Duration interval;

  /// Draws an ad's picture and calls `loaded` once it shows. Tests replace it;
  /// by default the picture comes from the network.
  final AdImageBuilder imageBuilder;

  const SponsoredAdBanner({
    super.key,
    required this.controller,
    required this.onOpen,
    this.aspectRatio = 16 / 7,
    this.padding = EdgeInsets.zero,
    this.interval = const Duration(seconds: 6),
    this.imageBuilder = networkAdImage,
  });

  @override
  State<SponsoredAdBanner> createState() => _SponsoredAdBannerState();
}

class _SponsoredAdBannerState extends State<SponsoredAdBanner> {
  /// Taps on the same banner closer than this count once.
  static const _tapGuard = Duration(seconds: 1);

  final pages = PageController();
  final _loaded = <String>{};
  Timer? timer;
  int page = 0;
  bool _active = false;
  bool _checkScheduled = false;
  DateTime? _lastTap;
  bool _opening = false;
  ScrollPosition? _scroll;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.of(context);
    if (active != _active) {
      _active = active;
      // The tab is shown again: a new visit, whose views count again.
      if (active) widget.controller.newVisit();
      _restartTimer();
      _scheduleViewCheck();
    }
    final scroll = Scrollable.maybeOf(context)?.position;
    if (!identical(scroll, _scroll)) {
      _scroll?.removeListener(_scheduleViewCheck);
      _scroll = scroll?..addListener(_scheduleViewCheck);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _scroll?.removeListener(_scheduleViewCheck);
    timer?.cancel();
    pages.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() => page = 0);
    if (pages.hasClients) pages.jumpToPage(0);
    _restartTimer();
    _scheduleViewCheck();
  }

  List<SponsoredAd> get _ads => widget.controller.ads;

  SponsoredAd? get _shown {
    final ads = _ads;
    return ads.isEmpty ? null : ads[page.clamp(0, ads.length - 1)];
  }

  /// Turns only while the tab shows and screen readers are off, and starts
  /// over after every page change so a hand swipe gets a full interval.
  void _restartTimer() {
    timer?.cancel();
    timer = null;
    if (!_active || _ads.length < 2) return;
    if (mounted && MediaQuery.maybeOf(context)?.accessibleNavigation == true) {
      return;
    }
    timer = Timer.periodic(widget.interval, (_) {
      if (!mounted || !pages.hasClients) return;
      final next = (page + 1) % _ads.length;
      pages.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _scheduleViewCheck() {
    if (_checkScheduled || !mounted) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      _checkView();
    });
  }

  void _checkView() {
    final ad = _shown;
    if (!mounted || !_active || ad == null || !_loaded.contains(ad.id)) return;
    if (_visibleShare() < 0.5) return;
    widget.controller.viewed(ad);
  }

  /// The share of the banner's height inside the screen.
  double _visibleShare() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return 0;
    final height = box.size.height;
    if (height <= 0) return 0;
    final top = box.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;
    final visible = (top + height).clamp(0, screen) - top.clamp(0, screen);
    return visible / height;
  }

  void _imageLoaded(SponsoredAd ad) {
    if (_loaded.add(ad.id)) _scheduleViewCheck();
  }

  @override
  Widget build(BuildContext context) {
    final ads = _ads;
    if (ads.isEmpty) return const SizedBox.shrink();
    return Padding(
      key: ValueKey('sponsored-${widget.controller.slot.wire}'),
      padding: widget.padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: ads.length == 1
                  ? _AdTile(
                      ad: ads.single,
                      onTap: _open,
                      onImageLoaded: _imageLoaded,
                      imageBuilder: widget.imageBuilder,
                    )
                  : PageView.builder(
                      controller: pages,
                      itemCount: ads.length,
                      onPageChanged: (value) {
                        setState(() => page = value);
                        _restartTimer();
                        _scheduleViewCheck();
                      },
                      itemBuilder: (_, i) => _AdTile(
                        ad: ads[i],
                        onTap: _open,
                        onImageLoaded: _imageLoaded,
                        imageBuilder: widget.imageBuilder,
                      ),
                    ),
            ),
          ),
          if (ads.length > 1) ...[
            const SizedBox(height: 8),
            _Dots(count: ads.length, current: page),
          ],
        ],
      ),
    );
  }

  Future<void> _open(SponsoredAd ad) async {
    // A tap during a lookup that is still running starts nothing.
    if (_opening) return;
    final now = DateTime.now();
    final last = _lastTap;
    if (last != null && now.difference(last) < _tapGuard) return;
    _lastTap = now;
    _opening = true;
    var opened = false;
    try {
      if (ad.destination != AdDestination.none)
        opened = await widget.onOpen(ad);
    } catch (_) {
      opened = false;
    } finally {
      _opening = false;
    }
    // An ad without a destination is counted as it is; any other only when
    // its page opened.
    if (!mounted) return;
    if (ad.destination == AdDestination.none || opened) {
      widget.controller.clicked(ad);
    }
  }
}

typedef AdImageBuilder = Widget Function(SponsoredAd ad, VoidCallback loaded);

/// The ad's picture from the network; `loaded` once its first frame shows
/// (never when it fails, so a broken picture is not counted as seen).
Widget networkAdImage(SponsoredAd ad, VoidCallback loaded) => Image.network(
  ad.imageUrl,
  fit: BoxFit.cover,
  frameBuilder: (_, child, frame, _) {
    if (frame != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => loaded());
    }
    return child;
  },
  errorBuilder: (_, _, _) =>
      const Center(child: Icon(Icons.image_outlined, color: Color(0xFF0F3D32))),
);

class _AdTile extends StatelessWidget {
  final SponsoredAd ad;
  final ValueChanged<SponsoredAd> onTap;
  final ValueChanged<SponsoredAd> onImageLoaded;
  final AdImageBuilder imageBuilder;
  const _AdTile({
    required this.ad,
    required this.onTap,
    required this.onImageLoaded,
    required this.imageBuilder,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: ad.subtitle.isEmpty
        ? '$adLabel: ${ad.title}'
        : jovxL10n.adSemantics(adLabel, ad.title, ad.subtitle),
    excludeSemantics: true,
    onTap: () => onTap(ad),
    child: Material(
      color: const Color(0xFFC9F1E6),
      child: InkWell(
        key: ValueKey('sponsored-ad-${ad.id}'),
        onTap: () => onTap(ad),
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageBuilder(ad, () => onImageLoaded(ad)),
            const PositionedDirectional(top: 10, start: 10, child: _AdLabel()),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              child: Container(
                color: const Color(0x8C0D1110),
                padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      ad.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (ad.subtitle.isNotEmpty)
                      Text(
                        ad.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The "ad" mark on every banner. Inline like the other member screens: the
/// app's localization layer covers only the entry screens so far.
String get adLabel => jovxL10n.adLabel;

class _AdLabel extends StatelessWidget {
  const _AdLabel();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0x990D1110),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      adLabel,
      style: TextStyle(color: Colors.white, fontSize: 11),
    ),
  );
}

class _Dots extends StatelessWidget {
  final int count;
  final int current;
  const _Dots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < count; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: i == current ? 14 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: i == current
                ? const Color(0xFF0F3D32)
                : const Color(0xFFD3D1C7),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
    ],
  );
}
