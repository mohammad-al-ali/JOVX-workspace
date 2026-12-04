import '../../notifications/presentation/notification_bell.dart';
import '../../../core/widgets/jovx_v3_chrome.dart';
import '../../../core/widgets/jovx_brand_panel.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../../../core/design/jovx_colors.dart';
import '../data/ads_repository.dart';
import '../domain/ad_models.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class RewardedAdsScreen extends StatefulWidget {
  final JovxController? controller;
  final VoidCallback? onProfileTap;

  const RewardedAdsScreen({
    super.key,
    this.controller,
    this.onProfileTap,
  });

  @override
  State<RewardedAdsScreen> createState() => _RewardedAdsScreenState();
}

class _RewardedAdsScreenState extends State<RewardedAdsScreen> {
  late final AdsRepository repository;
  List<JovxAd> ads = const [];
  bool loading = true;
  String error = '';
  int _loadEpoch = 0;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    repository = AdsRepository(sessions: widget.controller?.sessions);
    SessionManager.instance.addMemberIdentityListener(_accountChanged);
    _load();
  }

  @override
  void dispose() {
    _loadEpoch++;
    SessionManager.instance.removeMemberIdentityListener(_accountChanged);
    super.dispose();
  }

  void _accountChanged() {
    ads = const [];
    if (mounted) unawaited(_load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final epoch = ++_loadEpoch;
    final owner = repository.sessions.memberIdentity;
    bool current() => mounted && epoch == _loadEpoch &&
        repository.sessions.memberIdentity == owner;
    setState(() { loading = true; error = ''; });
    try {
      repository.invalidate(placement: 'rewarded_watch');
      final fresh = await repository.rewardedAds(force: true)
          .timeout(const Duration(seconds: 15));
      if (current()) ads = fresh;
    } on JovxApiException catch (e) {
      if (current()) error = _rewardedError(e.code);
    } catch (_) {
      if (current()) error = 'تعذر تحميل فيديوهات شاهد واربح. اسحب لإعادة المحاولة.';
    } finally {
      if (current()) setState(() => loading = false);
    }
  }

  Future<void> _open(JovxAd ad) async {
    if (_opening || !mounted || !(widget.controller?.loggedIn ?? false)) return;
    _opening = true;
    try {
      final rewarded = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => _RewardedVideoScreen(
          ad: ad, repository: repository, controller: widget.controller)),
      );
      if (mounted && rewarded == true) await _load();
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final loggedIn = widget.controller?.loggedIn ?? false;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: 64,
        titleSpacing: 16,
        title: JovxV3BrandRow(
          start: widget.onProfileTap == null ? null : JovxV3CircleAction(
            tooltip: 'حسابي', onPressed: widget.onProfileTap,
            child: const Icon(Icons.person_outline_rounded)),
          end: widget.controller == null ? null : NotificationBell(controller: widget.controller!),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          children: [
            _hero(),
            const SizedBox(height: 14),
            if (!loggedIn)
              _message(
                'سجّل دخولك بحساب JOVX حتى تشاهد الفيديوهات وتستلم النقاط.',
                Icons.lock_outline_rounded,
              )
            else if (loading)
              const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (error.isNotEmpty)
              _message(error, Icons.error_outline_rounded)
            else if (ads.isEmpty)
              _message(
                'لا توجد فيديوهات متاحة حالياً. ارجع لاحقاً.',
                Icons.ondemand_video_outlined,
              )
            else ...[
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'فيديوهات متاحة',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    '${ads.length}',
                    style: const TextStyle(
                      color: JovxColors.gray,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...ads.map(_card),
            ],
          ],
        ),
      ),
    );
  }

  Widget _hero() {
    final points = widget.controller?.pointsBalance ?? 0;
    return JovxBrandPanel(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 32),
          SizedBox(width: 12),
          Expanded(child: Text('شاهد واربح', style: TextStyle(
            color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 12),
        const Text('شاهد الفيديو كاملاً. لكل شخص في العائلة مشاهدة مستقلة ومكافأة واحدة لكل فيديو، وتُجمع النقاط في محفظة صاحب العضوية.',
          style: TextStyle(color: Colors.white70, height: 1.5, fontSize: 12)),
        const SizedBox(height: 14),
        Row(children: [
          const Icon(Icons.stars_rounded, color: JovxColors.warmAccent, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text('رصيد نقاطي: $points', style: const TextStyle(
            color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700))),
        ]),
      ]));
  }

  Widget _card(JovxAd ad) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        onTap: () => _open(ad),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: JovxColors.mintSoft,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: JovxColors.emerald,
                  size: 34,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ad.title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    if (ad.advertiserName.isNotEmpty)
                      Text(
                        ad.advertiserName,
                        style: const TextStyle(
                          fontSize: 11,
                          color: JovxColors.gray,
                        ),
                      ),
                    if (ad.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        ad.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: JovxColors.gray,
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      '${ad.videoDurationSeconds} ثانية',
                      style: const TextStyle(
                        fontSize: 11,
                        color: JovxColors.gray,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: JovxColors.warmSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '+${ad.rewardPoints}',
                  style: const TextStyle(
                    color: JovxColors.warning,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 46, color: JovxColors.gray),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: JovxColors.gray, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _RewardedVideoScreen extends StatefulWidget {
  final JovxAd ad;
  final AdsRepository repository;
  final JovxController? controller;

  const _RewardedVideoScreen({
    required this.ad,
    required this.repository,
    this.controller,
  });

  @override
  State<_RewardedVideoScreen> createState() => _RewardedVideoScreenState();
}

class _RewardedVideoScreenState extends State<_RewardedVideoScreen>
    with WidgetsBindingObserver {
  VideoPlayerController? player;
  RewardedAdStart? watch;
  bool preparing = true;
  bool completing = false;
  bool completed = false;
  bool foreground = true;
  int lastProgressSecond = 0;
  String error = '';
  Timer? heartbeat;
  Future<void>? _progressInFlight;
  late final String? owner;
  late final int ownerEpoch;

  bool get _current => mounted &&
      widget.repository.sessions.memberIdentity == owner &&
      SessionManager.instance.memberIdentityEpoch == ownerEpoch;

  bool get _atEnd {
    final value = player?.value;
    return value != null && value.isInitialized &&
        value.duration.inMilliseconds > 0 &&
        value.position.inMilliseconds >= value.duration.inMilliseconds - 250;
  }

  @override
  void initState() {
    super.initState();
    owner = widget.repository.sessions.memberIdentity;
    ownerEpoch = SessionManager.instance.memberIdentityEpoch;
    foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    SessionManager.instance.addMemberIdentityListener(_accountChanged);
    _prepare();
  }

  void _accountChanged() {
    heartbeat?.cancel();
    unawaited(player?.pause());
    if (mounted) setState(() => error = 'تغيّر الحساب. ارجع إلى قائمة الفيديوهات.');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    foreground = state == AppLifecycleState.resumed;
    if (!foreground) {
      unawaited(player?.pause());
    } else if (_current && !preparing && !completed && !completing && error.isEmpty) {
      if (_atEnd) { unawaited(_finish()); }
      else { unawaited(player?.play()); }
    }
  }

  Future<void> _prepare() async {
    if (!_current) return;
    setState(() { preparing = true; error = ''; });
    try {
      final controller = VideoPlayerController.networkUrl(Uri.parse(widget.ad.videoUrl));
      player = controller;
      await controller.initialize().timeout(const Duration(seconds: 15));
      if (!_current) return;
      final started = await widget.repository.startRewarded(widget.ad)
          .timeout(const Duration(seconds: 15));
      if (!_current) return;
      watch = started;
      if (started.alreadyRewarded) {
        completed = true;
        return;
      }
      if (started.viewId.isEmpty) throw JovxApiException('REWARDED_VIEW_MISSING');
      controller.addListener(_listen);
      heartbeat = Timer.periodic(const Duration(seconds: 4),
        (_) => unawaited(_syncProgress()));
      if (foreground) await controller.play();
    } on JovxApiException catch (e) {
      if (_current) error = _rewardedError(e.code);
    } catch (_) {
      if (_current) error = 'تعذر تشغيل الفيديو. تحقق من الاتصال وأعد المحاولة.';
    } finally {
      if (mounted) setState(() => preparing = false);
    }
  }

  void _listen() {
    if (!_current || !foreground || preparing || completed || completing || error.isNotEmpty) return;
    if (player?.value.hasError == true) {
      setState(() => error = 'تعذر متابعة الفيديو. أعد المحاولة.');
      heartbeat?.cancel();
      return;
    }
    if (_atEnd) unawaited(_finish());
  }

  Future<void> _syncProgress({bool force = false}) async {
    // Completion waits for any heartbeat, then sends the final position.
    final pending = _progressInFlight;
    if (pending != null) {
      if (!force) return;
      try { await pending; } catch (_) {}
    }
    final p = player;
    final currentWatch = watch;
    if (!_current || completed || currentWatch == null ||
        currentWatch.viewId.isEmpty || p == null || !p.value.isInitialized) return;
    if (!force && (!foreground || !p.value.isPlaying)) return;
    final duration = currentWatch.durationSeconds > 0
        ? currentWatch.durationSeconds : widget.ad.videoDurationSeconds;
    final second = p.value.position.inSeconds.clamp(0, duration).toInt();
    if (!force && second <= lastProgressSecond) return;
    final operation = widget.repository.progressRewarded(currentWatch.viewId, second)
        .timeout(const Duration(seconds: 12));
    _progressInFlight = operation;
    try {
      await operation;
      if (_current) lastProgressSecond = second;
    } catch (_) {
      if (force) rethrow;
    } finally {
      if (identical(_progressInFlight, operation)) _progressInFlight = null;
    }
  }

  Future<void> _finish() async {
    if (!_current || !foreground || completing || completed || !_atEnd ||
        watch == null || watch!.viewId.isEmpty) return;
    setState(() { completing = true; error = ''; });
    heartbeat?.cancel();
    try {
      await player?.pause();
      await _syncProgress(force: true);
      if (!_current) return;
      final result = await widget.repository.completeRewarded(watch!.viewId)
          .timeout(const Duration(seconds: 15));
      if (!_current) return;
      widget.controller?.acceptAuthoritativePointsBalance(result.balance);
      completed = true;
      setState(() {});
      await showDialog<void>(context: context, barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.stars_rounded, color: JovxColors.emerald, size: 44),
          title: const Text('تمت المشاهدة'),
          content: Text(result.alreadyRewarded
              ? 'أُضيفت مكافأة هذا الفيديو سابقاً؛ لم تُخصّص مكافأة جديدة.'
              : '+${result.pointsAwarded} نقطة أضيفت إلى رصيدك.'),
          actions: [FilledButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('تمام'))],
        ));
      if (_current) Navigator.pop(context, true);
    } on JovxApiException catch (e) {
      if (_current) error = _rewardedError(e.code);
    } catch (_) {
      if (_current) error = 'تعذر تأكيد النقاط. أعد المحاولة؛ سنستخدم المشاهدة نفسها.';
    } finally {
      if (mounted) setState(() => completing = false);
    }
  }

  Future<void> _retry() async {
    if (!_current || preparing || completing) return;
    if (_atEnd && watch != null && watch!.viewId.isNotEmpty) {
      await _finish();
      return;
    }
    setState(() => preparing = true);
    heartbeat?.cancel();
    final previous = player;
    player = null;
    previous?.removeListener(_listen);
    await previous?.dispose();
    watch = null;
    lastProgressSecond = 0;
    if (_current) await _prepare();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SessionManager.instance.removeMemberIdentityListener(_accountChanged);
    heartbeat?.cancel();
    player?.removeListener(_listen);
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = player;
    return PopScope(
      canPop: !completing,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(widget.ad.title),
          leading: completing ? const SizedBox.shrink() : null,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: preparing
                      ? const CircularProgressIndicator(color: Colors.white)
                      : error.isNotEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(JovxSpacing.lg),
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                Text(error, textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white)),
                                const SizedBox(height: 16),
                                if (_current) FilledButton.icon(
                                  onPressed: completing || preparing ? null : _retry,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: Text(_atEnd ? 'إعادة تأكيد النقاط' : 'إعادة تشغيل الفيديو')),
                              ]),
                            )
                          : completed
                              ? Column(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.check_circle, color: JovxColors.emerald, size: 76),
                                  const SizedBox(height: 14),
                                  const Text('تم احتساب مكافأة هذا الفيديو.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.white)),
                                  const SizedBox(height: 14),
                                  FilledButton(onPressed: () => Navigator.pop(context, true),
                                    child: const Text('العودة للفيديوهات')),
                                ])
                              : p != null && p.value.isInitialized
                                  ? AspectRatio(
                                      aspectRatio: p.value.aspectRatio,
                                      child: VideoPlayer(p),
                                    )
                                  : const Text(
                                      'تعذر عرض الفيديو',
                                      style: TextStyle(color: Colors.white),
                                    ),
                ),
              ),
              if (p != null && p.value.isInitialized && !completed) ...[
                VideoProgressIndicator(
                  p,
                  allowScrubbing: false,
                  colors: const VideoProgressColors(
                    playedColor: JovxColors.warmAccent,
                    bufferedColor: Colors.white38,
                    backgroundColor: Colors.white12,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_clock,
                        color: Colors.white70,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          completing
                              ? 'جارٍ التحقق وإضافة النقاط...'
                              : 'شاهد للنهاية لتحصل على +${widget.ad.rewardPoints} نقطة',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (completing)
                        const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _rewardedError(String code) => switch (code) {
      'JOVX_REWARDED_TOO_EARLY' || 'JOVX_REWARDED_PROGRESS_INCOMPLETE' =>
        'لازم تكمل مشاهدة الفيديو للنهاية.',
      'JOVX_REWARDED_CAMPAIGN_FULL' =>
        'اكتمل العدد المطلوب لهذه الحملة.',
      'JOVX_REWARDED_CAMPAIGN_EXPIRED' || 'JOVX_AD_DECISION_EXPIRED' =>
        'انتهت صلاحية هذا الفيديو. حدّث القائمة.',
      'JOVX_MEMBERSHIP_NOT_ACTIVE' => 'عضويتك غير فعّالة حالياً.',
      'JOVX_REWARDED_POINTS_NOT_ISSUED' || 'JOVX_REWARDED_DISABLED' =>
          'تعذر اعتماد المكافأة من الخادم. حاول مجدداً؛ لن تُكرر النقاط.',
      'REWARDED_RESPONSE_INVALID' => 'تعذر التحقق من إضافة النقاط. أعد المحاولة.',
      'JOVX_REWARDED_VIDEO_REQUIRED' => 'فيديو الإعلان غير جاهز.',
      _ => 'تعذر إكمال مشاهدة الفيديو. جرّب مرة ثانية.',
    };
