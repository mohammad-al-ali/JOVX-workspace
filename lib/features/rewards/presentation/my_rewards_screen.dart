import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../data/rewards_repository.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class MyRewardsScreen extends StatefulWidget {
  const MyRewardsScreen({super.key});

  @override
  State<MyRewardsScreen> createState() => _MyRewardsScreenState();
}

class _MyRewardsScreenState extends State<MyRewardsScreen> {
  final repo = RewardsRepository();
  Map<String, dynamic>? data;
  String error = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = '';
      });
    }
    try {
      final fresh = await repo.load();
      if (mounted) data = fresh;
    } on JovxApiException catch (e) {
      if (mounted) error = e.code;
    } catch (_) {
      if (mounted) error = 'UNKNOWN';
    }
    if (mounted) setState(() => loading = false);
  }

  List<Map<String, dynamic>> get _rewards {
    final raw = data?['rewards'];
    if (raw is! List) return const <Map<String, dynamic>>[];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final rewards = _rewards;
    final degraded = data?['degraded'] == true ||
        data?['claim_tokens_degraded'] == true;

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: AppBar(
        title: const Text('جوائزي'),
        backgroundColor: JovxColors.softWhite,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: loading && data == null
            ? ListView(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  JovxSkeletonBar(height: 106, radius: 22),
                  SizedBox(height: 12),
                  JovxSkeletonBar(height: 168, radius: 22),
                  SizedBox(height: 12),
                  JovxSkeletonBar(height: 168, radius: 22),
                ],
              )
            : error.isNotEmpty && data == null
                ? _errorView()
                : rewards.isEmpty
                    ? _emptyView()
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                        children: [
                          _summaryHeader(rewards),
                          if (degraded) _degradedBanner(),
                          ...rewards.map(_rewardCard),
                        ],
                      ),
      ),
    );
  }

  Widget _summaryHeader(List<Map<String, dynamic>> rewards) {
    final claimed = rewards
        .where((r) => (r['claim_status'] ?? '').toString() == 'claimed')
        .length;
    final waiting = rewards.length - claimed;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(JovxSpacing.md),
      decoration: BoxDecoration(
        color: JovxColors.mintSoft,
        borderRadius: BorderRadius.circular(JovxRadii.xl),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: JovxColors.warmSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.emoji_events_outlined,
                color: JovxColors.evergreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'جوائزك في مكان واحد',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: JovxColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$waiting بانتظار الاستلام · $claimed تم استلامها',
                  style: const TextStyle(
                    fontSize: 13,
                    color: JovxColors.gray,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView() => ListView(
        padding: const EdgeInsets.all(JovxSpacing.lg),
        children: [
          const SizedBox(height: 90),
          const Icon(Icons.error_outline, size: 52),
          const SizedBox(height: 14),
          const Text(
            'تعذر تحميل الجوائز حالياً',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(_friendlyError(error), textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      );

  Widget _emptyView() => ListView(
        padding: const EdgeInsets.all(JovxSpacing.lg),
        children: const [
          SizedBox(height: 80),
          Icon(Icons.emoji_events_outlined, size: 64),
          SizedBox(height: 16),
          Text(
            'لا توجد جوائز بعد',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 8),
          Text(
            'عندما تربح في إحدى دورات JOVX ستظهر جائزتك هنا مع مكان الاستلام وحالتها.',
            textAlign: TextAlign.center,
          ),
        ],
      );

  Widget _degradedBanner() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(JovxSpacing.sm),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(JovxRadii.md),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'تم تحميل جوائزك. قد يتأخر رمز الاستلام مؤقتاً، لكن بيانات الجائزة محفوظة وآمنة.',
              ),
            ),
          ],
        ),
      );

  Widget _rewardCard(Map<String, dynamic> reward) {
    final image = (reward['image_url'] ?? '').toString();
    final status = (reward['claim_status'] ?? 'won').toString();
    final token = (reward['claim_token'] ?? '').toString();
    final suffix = (reward['claim_code_suffix'] ?? '').toString();
    final title = (reward['prize_name'] ?? 'جائزة JOVX').toString();
    final cycle = (reward['cycle_title'] ?? '').toString();
    final location =
        (reward['pickup_location'] ?? 'سيتم تحديد مكان الاستلام').toString();
    final isClaimed = status == 'claimed';
    final isClosed = isClaimed || status == 'expired' || status == 'forfeited';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 0,
      color: JovxColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JovxRadii.xl),
        side: const BorderSide(color: JovxColors.lightGray),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _rewardImage(image),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: JovxColors.ink,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _statusChip(status),
                        ],
                      ),
                      if (cycle.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          cycle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: JovxColors.gray,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      _compactInfo(Icons.location_on_outlined, location),
                      if (suffix.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _compactInfo(
                          Icons.qr_code_2,
                          'رمز الاستلام ينتهي بـ $suffix',
                        ),
                      ],
                      if (isClaimed &&
                          (reward['claimed_at'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _compactInfo(
                          Icons.check_circle_outline,
                          'تم الاستلام ${_formatDate(reward['claimed_at'])}',
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!isClosed && token.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showClaimSheet(reward),
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('عرض رمز الاستلام'),
                ),
              )
            else if (!isClosed)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('تحديث رمز الاستلام'),
                ),
              )
            else
              _closedState(status),
          ],
        ),
      ),
    );
  }

  Widget _rewardImage(String image) {
    if (image.isEmpty) {
      return Container(
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          color: JovxColors.mintSoft,
          borderRadius: BorderRadius.circular(JovxRadii.lg),
        ),
        child: const Icon(
          Icons.card_giftcard,
          size: 38,
          color: JovxColors.emerald,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(JovxRadii.lg),
      child: JovxCachedNetworkImage(
        url: image,
        width: 88,
        height: 88,
        fit: BoxFit.cover,
        cacheWidth: 176,
        cacheHeight: 176,
        networkWidth: 220,
        errorBuilder: () => Container(
          width: 88,
          height: 88,
          color: JovxColors.mintSoft,
          child: const Icon(
            Icons.card_giftcard,
            size: 38,
            color: JovxColors.emerald,
          ),
        ),
      ),
    );
  }

  Widget _statusChip(String status) {
    final style = _statusStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: style.$2,
        borderRadius: BorderRadius.circular(JovxRadii.pill),
      ),
      child: Text(
        style.$1,
        style: TextStyle(
          color: style.$3,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  (String, Color, Color) _statusStyle(String status) => switch (status) {
        'claimed' => ('تم الاستلام', JovxColors.mintSoft, JovxColors.success),
        'ready_to_claim' =>
          ('جاهزة للاستلام', JovxColors.warmSoft, JovxColors.evergreen),
        'notified' => ('بانتظار الاستلام', JovxColors.warmSoft, JovxColors.evergreen),
        'expired' =>
          ('انتهت المهلة', JovxColors.errorSoft, JovxColors.error),
        'forfeited' => ('ملغاة', JovxColors.errorSoft, JovxColors.error),
        _ => ('فائز', JovxColors.warmSoft, JovxColors.evergreen),
      };

  Widget _compactInfo(IconData icon, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: JovxColors.gray),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: JovxColors.gray,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );

  Widget _closedState(String status) {
    final claimed = status == 'claimed';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: claimed ? JovxColors.mintSoft : JovxColors.errorSoft,
        borderRadius: BorderRadius.circular(JovxRadii.md),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            claimed ? Icons.verified_outlined : Icons.block_outlined,
            size: 18,
            color: claimed ? JovxColors.success : JovxColors.error,
          ),
          const SizedBox(width: 7),
          Text(
            claimed ? 'تم استلام هذه الجائزة' : _status(status),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: claimed ? JovxColors.success : JovxColors.error,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showClaimSheet(Map<String, dynamic> reward) async {
    final token = (reward['claim_token'] ?? '').toString();
    if (token.isEmpty) return;
    final suffix = (reward['claim_code_suffix'] ?? '').toString();
    final title = (reward['prize_name'] ?? 'جائزة JOVX').toString();
    final location =
        (reward['pickup_location'] ?? 'سيتم تحديد مكان الاستلام').toString();
    final instructions = (reward['pickup_instructions'] ?? '').toString();
    final expires = (reward['claim_expires_at'] ?? '').toString();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            20 + MediaQuery.of(sheetContext).viewPadding.bottom,
          ),
          decoration: const BoxDecoration(
            color: JovxColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: JovxColors.lightGray,
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                  ),
                ),
                const SizedBox(height: 18),
                const Icon(
                  Icons.verified_user_outlined,
                  color: JovxColors.emerald,
                  size: 34,
                ),
                const SizedBox(height: 8),
                const Text(
                  'رمز الاستلام الآمن',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: JovxColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: JovxColors.evergreen,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(JovxRadii.xl),
                    border: Border.all(color: JovxColors.lightGray),
                  ),
                  child: QrImageView(data: token, size: 220),
                ),
                if (suffix.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'رمز الاستلام ينتهي بـ $suffix',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: JovxColors.gray,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                _sheetInfo(Icons.location_on_outlined, 'مكان الاستلام', location),
                if (expires.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _sheetInfo(
                    Icons.schedule_outlined,
                    'صلاحية الاستلام',
                    'حتى ${_formatDate(expires)}',
                  ),
                ],
                if (instructions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _sheetInfo(
                    Icons.info_outline,
                    'تعليمات الاستلام',
                    instructions,
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(JovxSpacing.sm),
                  decoration: BoxDecoration(
                    color: JovxColors.mintSoft,
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                  ),
                  child: const Text(
                    'أبرز هذا الرمز فقط عند استلام الجائزة. بعد تسجيل الاستلام يتوقف الرمز عن العمل.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontWeight: FontWeight.w700,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('تم'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetInfo(IconData icon, String title, String value) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(JovxSpacing.sm),
        decoration: BoxDecoration(
          color: JovxColors.softGray,
          borderRadius: BorderRadius.circular(JovxRadii.md),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: JovxColors.emerald),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      color: JovxColors.gray,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      color: JovxColors.ink,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  String _formatDate(dynamic raw) {
    final value = raw?.toString() ?? '';
    final dt = DateTime.tryParse(value)?.toLocal();
    if (dt == null) return value;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}';
  }

  String _friendlyError(String code) => switch (code) {
        'AUTH_REQUIRED' || 'INVALID_SESSION' || 'SESSION_REFRESH_FAILED' =>
          'انتهت جلسة الدخول. ارجع للشاشة الرئيسية وسجّل الدخول من جديد.',
        'NETWORK_TIMEOUT' || 'TIMEOUT' || 'REQUEST_TIMEOUT' =>
          'الاتصال بطيء حالياً. أعد المحاولة بعد لحظات.',
        _ =>
          'تعذر الاتصال بخدمة الجوائز. لم تفقد أي جائزة ويمكنك إعادة المحاولة.',
      };

  String _status(String s) => switch (s) {
        'claimed' => 'تم الاستلام',
        'ready_to_claim' => 'جاهزة للاستلام',
        'notified' => 'بانتظار الاستلام',
        'expired' => 'انتهت مهلة الاستلام',
        'forfeited' => 'ملغاة',
        _ => 'فائز',
      };
}
