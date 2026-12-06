import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/sponsored_ads_admin.dart';
import 'sponsored_ad_texts.dart';

/// The state of one campaign page: a new campaign, or an existing one.
class AdCampaignEditorController extends ChangeNotifier {
  final SponsoredAdsAdminRepository repository;
  final DateTime Function() clock;

  AdCampaign? campaign;
  String title;
  String subtitle;
  Set<AdPlace> places;
  AdTarget target;
  String targetId;

  /// The chosen partner or product name; empty for an existing choice.
  String targetName = '';
  DateTime startDay;
  DateTime endDay;
  int priority;

  /// A picked file not uploaded yet.
  String imagePath = '';
  AdStats? stats;
  bool busy = false;

  /// Local check or server failure text of the last save.
  String? error;

  /// Sent with the create call, so a retry cannot make a second campaign.
  final String requestId = _uuid();
  bool _disposed = false;

  AdCampaignEditorController(
    this.repository, {
    this.campaign,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now,
       title = campaign?.title ?? '',
       subtitle = campaign?.subtitle ?? '',
       places = {...?campaign?.places},
       target = campaign?.target ?? AdTarget.partner,
       targetId = campaign?.targetId ?? '',
       startDay = _day(campaign?.startsAt.toLocal() ?? (clock ?? DateTime.now)()),
       endDay = _day(
         campaign?.endsAt.toLocal() ??
             (clock ?? DateTime.now)().add(const Duration(days: 30)),
       ),
       priority = campaign?.priority ?? 50;

  bool get isNew => campaign == null;
  bool get readOnly => campaign?.state == AdCampaignState.archived;
  DateTime get today => _day(clock());

  Future<void> loadStats() async {
    final id = campaign?.id;
    if (id == null) return;
    try {
      stats = await repository.stats(id);
      _notify();
    } catch (_) {
      // Counts are a hint.
    }
  }

  void update(void Function() change) {
    change();
    error = null;
    _notify();
  }

  void chooseTarget(AdTarget value) => update(() {
    if (value != target) {
      target = value;
      targetId = '';
      targetName = '';
    }
  });

  void chooseStart(DateTime day) => update(() {
    startDay = _day(day);
    if (endDay.isBefore(startDay)) endDay = startDay;
  });

  /// The local check before calling the server; null when it can be sent.
  String? check() {
    final hasImage = imagePath.isNotEmpty || (campaign?.imageUrl ?? '').isNotEmpty;
    if (!hasImage) return 'اختر صورة للإعلان.';
    if (title.trim().isEmpty) return adFailureText(AdAdminFailure.invalidTitle);
    if (places.isEmpty) return adFailureText(AdAdminFailure.invalidPlacement);
    if (target != AdTarget.none && targetId.isEmpty) {
      return target == AdTarget.partner ? 'اختر الشريك.' : 'اختر المنتج.';
    }
    if (endDay.isBefore(today)) return adFailureText(AdAdminFailure.windowEnded);
    if (priority < 1 || priority > 100) return 'الأولوية من 1 إلى 100.';
    return null;
  }

  AdCampaignDraft draft() {
    final now = clock();
    final original = campaign?.startsAt;
    // An unchanged start day keeps the saved moment; today starts now.
    final DateTime startsAt;
    if (original != null && _day(original.toLocal()) == startDay) {
      startsAt = original;
    } else if (startDay == _day(now)) {
      startsAt = now;
    } else {
      startsAt = startDay;
    }
    return AdCampaignDraft(
      title: title,
      subtitle: subtitle,
      target: target,
      targetId: targetId,
      places: places,
      startsAt: startsAt,
      endsAt: DateTime(endDay.year, endDay.month, endDay.day, 23, 59, 59),
      priority: priority,
    );
  }

  /// Creates or updates, then uploads a picked image. True when all worked.
  Future<bool> save() async {
    final local = check();
    if (local != null) {
      error = local;
      _notify();
      return false;
    }
    return _run(() async {
      final saved = campaign;
      campaign = saved == null
          ? await repository.create(draft(), requestId: requestId)
          : await repository.update(saved.id, draft());
      _notify();
      if (imagePath.isNotEmpty) {
        campaign = await repository.uploadImage(campaign!.id, imagePath);
        imagePath = '';
      }
    });
  }

  Future<bool> setState(AdCampaignState state) => _run(() async {
    campaign = await repository.setState(campaign!.id, state);
  });

  Future<bool> _run(Future<void> Function() body) async {
    busy = true;
    error = null;
    _notify();
    try {
      await body();
      return true;
    } on AdAdminException catch (failure) {
      error = adFailureText(failure.failure);
      return false;
    } catch (_) {
      error = adFailureText(AdAdminFailure.unknown);
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static DateTime _day(DateTime moment) =>
      DateTime(moment.year, moment.month, moment.day);

  static final _random = Random.secure();

  static String _uuid() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
