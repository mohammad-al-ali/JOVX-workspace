import '../../../core/widgets/jovx_brand_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../data/family_repository.dart';
import 'package:jovx_flutter_clean/core/utils/jovx_currency.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  final FamilyRepository repository = FamilyRepository();

  Map<String, dynamic>? data;
  bool loading = true;
  bool refreshing = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load({bool refresh = false}) async {
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }
    error = '';
    if (mounted) setState(() {});
    try {
      data = await repository.load();
    } on JovxApiException catch (e) {
      error = familyErrorText(e);
    } catch (_) {
      error = 'تعذر تحميل بيانات العائلة.';
    } finally {
      loading = false;
      refreshing = false;
      if (mounted) setState(() {});
    }
  }

  int _int(dynamic value) => (value as num?)?.toInt() ?? 0;

  String _money(dynamic value) => JovxCurrency.formatSyp(_int(value));

  DateTime? _date(dynamic value) {
    final raw = (value ?? '').toString();
    if (raw.isEmpty || raw == '-infinity') return null;
    return DateTime.tryParse(raw)?.toLocal();
  }

  String _shortDate(dynamic value) {
    final d = _date(value);
    if (d == null) return 'لا يوجد استخدام بعد';
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final current = data;
    final rows = (current?['rows'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final wallet = Map<String, dynamic>.from(
      current?['wallet'] as Map? ?? const {},
    );
    final currentMember = Map<String, dynamic>.from(
      current?['current_member'] as Map? ?? const {},
    );
    final primary = Map<String, dynamic>.from(
      current?['primary'] as Map? ?? const {},
    );
    final isPrimary = current?['is_primary'] == true;
    final slots = _int(current?['slots']);
    final used = _int(current?['used']);

    return Scaffold(
      appBar: AppBar(
        title: const Text('العائلة'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: refreshing ? null : () => load(refresh: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: Column(
                children: [
                  JovxSkeletonBar(height: 178, radius: 24),
                  SizedBox(height: 16),
                  JovxSkeletonBar(height: 94, radius: 20),
                  SizedBox(height: 10),
                  JovxSkeletonBar(height: 94, radius: 20),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                children: [
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  if (current != null) ...[
                    _walletHero(
                      wallet: wallet,
                      currentMember: currentMember,
                      primary: primary,
                      isPrimary: isPrimary,
                      used: used,
                      slots: slots,
                    ),
                    const SizedBox(height: 18),
                  ],
                  if (isPrimary) ...[
                    const Text(
                      'تفاصيل أفراد العائلة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'التوفير والمساهمة بالنقاط محفوظان باسم الشخص الذي استخدم بطاقته، بينما الرصيد النهائي يعود للمحفظة الأساسية.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (rows.isEmpty)
                      _emptyPrimary()
                    else
                      ...rows.map(_memberCard),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: slots <= 0 || used >= slots ? null : () => _openInvite(),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: Text(
                        used >= slots && slots > 0
                            ? 'اكتملت مقاعد العائلة'
                            : 'إضافة فرد للعائلة',
                      ),
                    ),
                  ] else ...[
                    _familyMemberPolicyCard(primary),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _walletHero({
    required Map<String, dynamic> wallet,
    required Map<String, dynamic> currentMember,
    required Map<String, dynamic> primary,
    required bool isPrimary,
    required int used,
    required int slots,
  }) {
    final walletSavings = _int(wallet['savings_syp']);
    final walletPoints = _int(wallet['points_balance']);
    final personalSavings = _int(currentMember['savings_syp']);
    final personalPoints = _int(currentMember['points_contributed']);
    final ownerName = (primary['name'] ?? 'صاحب البطاقة الأساسية').toString();

    return JovxBrandPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.family_restroom_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isPrimary ? 'محفظة العائلة' : 'محفظة العائلة المشتركة',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isPrimary
                          ? 'أنت المالك الأساسي للقيمة والجوائز'
                          : 'المالك الأساسي: $ownerName',
                      style: const TextStyle(
                        color: JovxColors.mintSoft,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isPrimary)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: JovxColors.mintSoft,
                    borderRadius: BorderRadius.circular(JovxRadii.pill),
                  ),
                  child: const Text(
                    'أساسية',
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _heroMetric(
                  isPrimary ? 'توفير العائلة' : 'توفيرك أنت',
                  '${_money(isPrimary ? walletSavings : personalSavings)} SYP',
                  Icons.account_balance_wallet_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _heroMetric(
                  isPrimary ? 'نقاط العائلة' : 'مساهمتك بالنقاط',
                  isPrimary ? JovxCurrency.formatNumber(walletPoints) : '+${JovxCurrency.formatNumber(personalPoints)}',
                  Icons.stars_rounded,
                ),
              ),
            ],
          ),
          if (!isPrimary) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(JovxSpacing.sm),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .09),
                borderRadius: BorderRadius.circular(JovxRadii.md),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet_outlined, color: JovxColors.warmAccent),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'رصيد العائلة: ${JovxCurrency.formatNumber(walletPoints)} نقطة • ${_money(walletSavings)} SYP توفير',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(Icons.credit_card_rounded, color: JovxColors.lightGray, size: 18),
              const SizedBox(width: 6),
              Text(
                JovxMemberPresentation.memberNumber((wallet['member_number'] ?? '').toString()),
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: JovxColors.mintSoft, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                slots > 0 ? '$used/$slots أفراد' : '$used أفراد',
                style: const TextStyle(color: JovxColors.mintSoft, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: JovxColors.mintSoft, size: 20),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(color: JovxColors.mintSoft, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _memberCard(Map<String, dynamic> member) {
    final id = (member['id'] ?? '').toString();
    final name = (member['name'] ?? 'فرد العائلة').toString();
    final relation = (member['relation'] ?? '').toString();
    final status = (member['status'] ?? '').toString();
    final number = JovxMemberPresentation.memberNumber(
      (member['member_number'] ?? '').toString(),
    );
    final saving = _int(member['savings_syp']);
    final points = _int(member['points_contributed']);
    final uses = _int(member['activity_count']);

    return Card(
      margin: const EdgeInsets.only(bottom: 11),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 13),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: status == 'active'
                      ? JovxColors.emerald.withValues(alpha: .12)
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Icon(status == 'active' ? Icons.person_rounded : Icons.hourglass_top_rounded, color: JovxColors.evergreen),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 2),
                      Text(
                        [if (relation.isNotEmpty) relation, if (number != '—') number].join(' • '),
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (id.isNotEmpty)
                  IconButton(
                    tooltip: 'إزالة الفرد',
                    onPressed: () => _confirmRemove(id, name),
                    icon: const Icon(Icons.more_vert_rounded),
                  ),
              ],
            ),
            if (status == 'pending') ...[
              const SizedBox(height: 8),
              Text(member['invite_status'] == 'expired'
                  ? 'انتهت الدعوة — لا تحجز مقعداً'
                  : member['invite_status'] == 'processing' ? 'جارٍ تفعيل الدعوة' : 'بانتظار تفعيل الدعوة'),
              TextButton.icon(
                onPressed: member['invite_status'] == 'processing' ? null : () => _openInvite(member: member),
                icon: const Icon(Icons.refresh),
                label: const Text('إصدار كود جديد'),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _memberMetric('التوفير', '${_money(saving)} SYP', Icons.account_balance_wallet_outlined)),
                const SizedBox(width: 8),
                Expanded(child: _memberMetric('ساهم بنقاط', '+${JovxCurrency.formatNumber(points)}', Icons.stars_rounded)),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Icon(Icons.receipt_long_outlined, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 5),
                Text('$uses استخدام', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('آخر استخدام: ${_shortDate(member['last_activity_at'])}', style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _memberMetric(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: JovxColors.softWhite,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: JovxColors.evergreen),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: JovxColors.gray)),
                Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _familyMemberPolicyCard(Map<String, dynamic> primary) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.shield_outlined, color: JovxColors.evergreen),
                SizedBox(width: 9),
                Expanded(child: Text('كيف تعمل عضويتك العائلية؟', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
              ],
            ),
            const SizedBox(height: 12),
            _policyLine(Icons.discount_outlined, 'تستخدم خصومات JOVX ببطاقتك بشكل طبيعي.'),
            _policyLine(Icons.account_balance_wallet_outlined, 'توفيرك ونقاطك يضافان مباشرة إلى محفظة العائلة.'),
            _policyLine(Icons.emoji_events_outlined, 'السحوبات والجوائز مخصصة للبطاقة الأساسية فقط.'),
            _policyLine(Icons.stars_rounded, 'صرف النقاط متاح لصاحب البطاقة الأساسية فقط.'),
          ],
        ),
      ),
    );
  }

  Widget _policyLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: JovxColors.emerald),
          const SizedBox(width: 9),
          Expanded(child: Text(text, style: const TextStyle(height: 1.4, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _emptyPrimary() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            const Icon(Icons.group_add_outlined, size: 38, color: JovxColors.emerald),
            const SizedBox(height: 9),
            const Text('لم تضف أفراداً للعائلة بعد', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('أضف أفرادك، وكل استخدام منهم سيظهر هنا بتوفيره ومساهمته.', textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            const Icon(Icons.error_outline),
            const SizedBox(height: 6),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: load, icon: const Icon(Icons.refresh), label: const Text('إعادة المحاولة')),
          ],
        ),
      ),
    );
  }

  Future<void> _openInvite({Map<String, dynamic>? member}) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => FamilyInviteDialog(initial: member),
    );
    if (result == null) return;
    await load();
    if (!mounted) return;
    final code = (result['activation_code'] ?? '').toString();
    final expiresAt = DateTime.tryParse((result['activation_expires_at'] ?? '').toString())?.toLocal();
    if (code.isNotEmpty) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => ActivationCodeDialog(code: code, expiresAt: expiresAt),
      );
    }
  }

  Future<void> _confirmRemove(String id, String name) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('إزالة $name من العائلة؟'),
        content: const Text('سيتم إلغاء العضوية العائلية والبطاقة الرقمية لهذا الفرد. سجل استخدامه السابق يبقى محفوظاً ضمن تقارير العائلة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete_outline),
            label: const Text('إزالة الفرد'),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Theme.of(context).colorScheme.onError),
          ),
        ],
      ),
    );
    if (approved != true) return;
    try {
      await repository.remove(id);
      await load();
    } on JovxApiException catch (e) {
      if (!mounted) return;
      showJovxSnack(context, familyErrorText(e));
    }
  }
}

class FamilyInviteDialog extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const FamilyInviteDialog({super.key, this.initial});

  @override
  State<FamilyInviteDialog> createState() =>
      _FamilyInviteDialogState();
}

class _FamilyInviteDialogState
    extends State<FamilyInviteDialog> {
  final FamilyRepository repository = FamilyRepository();

  final name = TextEditingController();
  final phone = TextEditingController();
  final relation = TextEditingController();

  bool busy = false;
  String error = '';

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    relation.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    name.text=(widget.initial?['name']??'').toString();
    phone.text=(widget.initial?['phone']??'').toString();
    relation.text=(widget.initial?['relation']??'').toString();
  }

  Future<void> submit() async {
    if (busy) return;

    if (name.text.trim().isEmpty ||
        phone.text.trim().isEmpty ||
        relation.text.trim().isEmpty) {
      setState(() {
        error = 'أكمل الاسم والهاتف وصلة القرابة.';
      });
      return;
    }

    busy = true;
    error = '';
    setState(() {});

    try {
      final data = await repository.invite(
        name.text.trim(),
        phone.text.trim(),
        relation.text.trim(),
      );

      if (!mounted) return;
      Navigator.pop(context, data);
    } on JovxApiException catch (e) {
      error = familyErrorText(e);
      busy = false;
      if (mounted) setState(() {});
    } catch (_) {
      error = 'تعذر إنشاء دعوة العائلة.';
      busy = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('دعوة فرد من العائلة'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              enabled: !busy,
              decoration: const InputDecoration(
                labelText: 'الاسم',
              ),
            ),
            TextField(
              controller: phone,
              enabled: !busy,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'الهاتف',
              ),
            ),
            TextField(
              controller: relation,
              enabled: !busy,
              decoration: const InputDecoration(
                labelText: 'صلة القرابة',
              ),
            ),
            if (error.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: busy ? null : submit,
          child: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('إنشاء الدعوة'),
        ),
      ],
    );
  }
}

class ActivationCodeDialog extends StatelessWidget {
  final String code;
  final DateTime? expiresAt;

  const ActivationCodeDialog({
    super.key,
    required this.code,
    required this.expiresAt,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('كود تفعيل فرد العائلة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'أرسل هذا الكود للشخص المدعو. يمكنك إصدار كود جديد من بطاقة الدعوة إذا فقدته؛ عندها يُلغى الكود السابق.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          SelectableText(
            code,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (expiresAt != null) ...[
            const SizedBox(height: 10),
            Text(
              'صالح حتى ${_dateTime(expiresAt!)}',
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(
                ClipboardData(text: code),
              );
              if (!context.mounted) return;
              showJovxSnack(context, 'تم نسخ كود التفعيل.');
            },
            icon: const Icon(Icons.copy),
            label: const Text('نسخ الكود'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('تم الحفظ'),
        ),
      ],
    );
  }
}

String familyErrorText(JovxApiException error) {
  switch (error.code) {
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
      return 'انتهت جلسة الدخول.';
    case 'FAMILY_ONLY_PRIMARY_CAN_MANAGE':
      return 'إدارة العائلة متاحة لصاحب العضوية الأساسية فقط.';
    case 'FAMILY_SLOTS_FULL':
      return 'اكتملت جميع مقاعد العائلة.';
    case 'FAMILY_INVITE_BUSY':
      return 'يجري تفعيل هذه الدعوة. انتظر ثم حدّث الصفحة.';
    case 'FAMILY_INVITE_EXISTS':
      return 'يوجد بالفعل دعوة أو عضوية لهذا الرقم.';
    case 'FAMILY_PHONE_ALREADY_REGISTERED':
      return 'رقم الهاتف مسجل مسبقاً في JOVX.';
    case 'FAMILY_INVITE_FIELDS_REQUIRED':
      return 'أكمل الاسم والهاتف وصلة القرابة.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال بطيء. حاول مرة أخرى.';
    case 'NETWORK_ERROR':
      return 'تعذر الاتصال بالسيرفر.';
    default:
      return 'تعذر إكمال عملية العائلة.';
  }
}


String _dateTime(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$day/$month/${value.year} $hour:$minute';
}
