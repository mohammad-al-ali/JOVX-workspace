import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/sponsored_ads.dart';
import 'sponsored_ads_controller.dart';

/// Design 1 (owner choice 2026-12-04): a full-width picture with the title on
/// a dark band and an "ad" label. Several ads turn by themselves with dots
/// when [carousel] is set; otherwise only the first is shown. Nothing at all
/// while the place has no ad.
class SponsoredAdBanner extends StatefulWidget {
  final SponsoredAdsController controller;
  final ValueChanged<SponsoredAd> onOpen;
  final bool carousel;
  final double aspectRatio;
  final EdgeInsetsGeometry padding;

  /// Time between two ads of the carousel.
  final Duration interval;

  const SponsoredAdBanner({
    super.key,
    required this.controller,
    required this.onOpen,
    this.carousel = false,
    this.aspectRatio = 16 / 7,
    this.padding = EdgeInsets.zero,
    this.interval = const Duration(seconds: 6),
  });

  @override
  State<SponsoredAdBanner> createState() => _SponsoredAdBannerState();
}

class _SponsoredAdBannerState extends State<SponsoredAdBanner> {
  final pages = PageController();
  Timer? timer;
  int page = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _restartTimer();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    timer?.cancel();
    pages.dispose();
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() => page = 0);
    if (pages.hasClients) pages.jumpToPage(0);
    _restartTimer();
  }

  List<SponsoredAd> get _ads {
    final ads = widget.controller.ads;
    return widget.carousel || ads.isEmpty ? ads : [ads.first];
  }

  void _restartTimer() {
    timer?.cancel();
    if (_ads.length < 2) return;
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

  @override
  Widget build(BuildContext context) {
    final ads = _ads;
    if (ads.isEmpty) return const SizedBox.shrink();
    widget.controller.viewed(ads[page.clamp(0, ads.length - 1)]);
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
                  ? _AdTile(ad: ads.single, onTap: _open)
                  : PageView.builder(
                      controller: pages,
                      itemCount: ads.length,
                      onPageChanged: (value) => setState(() => page = value),
                      itemBuilder: (_, i) => _AdTile(ad: ads[i], onTap: _open),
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

  void _open(SponsoredAd ad) {
    widget.controller.clicked(ad);
    if (ad.destination != AdDestination.none) widget.onOpen(ad);
  }
}

class _AdTile extends StatelessWidget {
  final SponsoredAd ad;
  final ValueChanged<SponsoredAd> onTap;
  const _AdTile({required this.ad, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFC9F1E6),
    child: InkWell(
      key: ValueKey('sponsored-ad-${ad.id}'),
      onTap: () => onTap(ad),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            ad.imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(Icons.image_outlined, color: Color(0xFF0F3D32)),
            ),
          ),
          const PositionedDirectional(
            top: 10,
            start: 10,
            child: _AdLabel(),
          ),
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
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AdLabel extends StatelessWidget {
  const _AdLabel();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0x990D1110),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      'إعلان',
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
