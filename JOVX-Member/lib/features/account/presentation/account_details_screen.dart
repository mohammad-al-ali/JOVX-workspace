import '../../../core/localization/jovx_birth_date_strings.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../../../core/widgets/jovx_snack.dart';
import '../../../core/storage/session_store.dart';
import 'package:flutter/material.dart';
import '../../membership/renewal_screen.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/utils/jovx_member_presentation.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/widgets/jovx_skeleton.dart';
import '../../support/presentation/support_screen.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../../../core/design/jovx_spacing.dart';

class AccountDetailsScreen extends StatefulWidget {
  final JovxController controller;

  const AccountDetailsScreen({super.key, required this.controller});

  @override
  State<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends State<AccountDetailsScreen> {
  final AccountRepository repository = AccountRepository();
  bool savingBirthDate = false;

  AccountDetails? details;
  bool loading = true;
  bool refreshing = false;
  String error = '';
  int _requestGeneration = 0;

  @override
  void initState() {
    super.initState();
    SessionManager.instance.addMemberIdentityListener(_identityChanged);
    load();
    Future<void>.microtask(() => widget.controller.refreshSavings());
  }

  void _identityChanged() {
    _requestGeneration++;
    if (!mounted) return;
    setState(() {
      details = null;
    });
    load();
  }

  @override
  void dispose() {
    _requestGeneration++;
    SessionManager.instance.removeMemberIdentityListener(_identityChanged);
    super.dispose();
  }

  Future<void> load({bool refresh = false}) async {
    final generation = ++_requestGeneration;
    if (refresh) {
      refreshing = true;
    } else {
      loading = true;
    }

    error = '';
    if (mounted) setState(() {});

    try {
      final result = await repository.loadDetails();
      if (!mounted || generation != _requestGeneration) return;
      details = result;
    } on JovxApiException catch (e) {
      if (!mounted || generation != _requestGeneration) return;
      error = accountErrorText(e);
    } catch (_) {
      if (!mounted || generation != _requestGeneration) return;
      error = 'تعذر تحميل تفاصيل الحساب.';
    } finally {
      if (mounted && generation == _requestGeneration) {
        loading = false;
        refreshing = false;
        setState(() {});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = details;

    return Scaffold(
      appBar: JovxMemberBar(
        title: 'بياناتي الشخصية',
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
                  JovxSkeletonBar(height: 190, radius: 26),
                  SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: JovxSkeletonBar(height: 86, radius: 18)),
                      SizedBox(width: 10),
                      Expanded(child: JovxSkeletonBar(height: 86, radius: 18)),
                      SizedBox(width: 10),
                      Expanded(child: JovxSkeletonBar(height: 86, radius: 18)),
                    ],
                  ),
                  SizedBox(height: 18),
                  JovxSkeletonBar(height: 210, radius: 22),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => load(refresh: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                children: [
                  if (error.isNotEmpty) ...[
                    _errorCard(),
                    const SizedBox(height: 12),
                  ],
                  if (data != null) ...[
                    Card(
                      child: Column(
                        children: [
                          _row(
                            'الاسم والكنية',
                            data.name.trim().isEmpty ? 'غير مسجّل' : data.name,
                            icon: Icons.person_outline_rounded,
                          ),
                          const Divider(height: 1),
                          _row(
                            'رقم الهاتف',
                            data.phone.trim().isEmpty
                                ? 'غير مسجّل'
                                : data.phone,
                            icon: Icons.phone_outlined,
                            ltrValue: data.phone.isNotEmpty,
                          ),
                          const Divider(height: 1),
                          _row(
                            'تاريخ الميلاد',
                            data.birthDate == null
                                ? 'غير مسجّل'
                                : _date(data.birthDate),
                            icon: Icons.cake_outlined,
                            ltrValue: data.birthDate != null,
                            tileKey: const Key('account-birth-date'),
                            onEdit: savingBirthDate ? null : () => editBirthDate(data.birthDate),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Text(
                        'بيانات حسابك. لتصحيحها تواصل مع خدمة العملاء.',
                        style: TextStyle(
                          color: JovxColors.gray,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _sectionTitle(
                      'العضوية',
                      'الخطة والصلاحية',
                      Icons.workspace_premium_outlined,
                    ),
                    const SizedBox(height: 9),
                    _membershipCard(data),
                    if (widget.controller.member?.isFamily != true)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RenewalScreen(
                                  controller: widget.controller,
                                ),
                              ),
                            );
                            if (!mounted) return;
                            await load(refresh: true);
                            await widget.controller.refreshMember();
                          },
                          icon: const Icon(Icons.event_repeat),
                          label: const Text('تجديد العضوية'),
                        ),
                      ),
                    const SizedBox(height: 20),
                    _supportNote(),
                  ],
                ],
              ),
            ),
    );
  }

  String _membershipStatusFor(AccountDetails data) {
    final raw = data.membershipStatus.trim().toLowerCase();
    if (raw == 'pending') return 'قيد المراجعة';
    if (raw == 'cancelled' || raw == 'canceled') return 'ملغاة';
    return JovxMemberPresentation.stateLabel(
      JovxMemberPresentation.state(
        status: data.membershipStatus,
        expiresAt: data.expiresAt,
        fallbackDays: data.daysRemaining,
      ),
    );
  }

  Widget _membershipCard(AccountDetails data) {
    return Card(
      child: Column(
        children: [
          _row(
            'الخطة',
            data.planName.isNotEmpty
                ? data.planName
                : data.planCode.isEmpty
                ? '—'
                : data.planCode,
            icon: Icons.workspace_premium_outlined,
          ),
          const Divider(height: 1),
          _row(
            'حالة العضوية',
            _membershipStatusFor(data),
            icon: Icons.verified_user_outlined,
          ),
          const Divider(height: 1),
          _row(
            'بداية العضوية',
            _date(data.startsAt),
            icon: Icons.play_circle_outline,
          ),
          const Divider(height: 1),
          _row(
            'انتهاء العضوية',
            _date(data.expiresAt),
            icon: Icons.event_outlined,
          ),
        ],
      ),
    );
  }

  /// The value, with a pencil beside it when the row can be edited.
  Widget _editable(bool editable, Widget value) => editable
      ? Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: value),
            const SizedBox(width: 6),
            const Icon(Icons.edit_outlined, size: 16, color: JovxColors.emerald),
          ],
        )
      : value;

  Future<void> editBirthDate(DateTime? current) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // The server accepts a day before today and at most 120 years back.
    final first = DateTime(today.year - 120, today.month, today.day + 1);
    final last = today.subtract(const Duration(days: 1));
    var initial = current ?? DateTime(today.year - 25, today.month, today.day);
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      initialDatePickerMode: current == null ? DatePickerMode.year : DatePickerMode.day,
      helpText: JovxBirthDateStrings.title,
      confirmText: JovxBirthDateStrings.save,
      cancelText: JovxBirthDateStrings.back,
    );
    if (picked == null || !mounted) return;
    setState(() => savingBirthDate = true);
    try {
      await repository.updateBirthDate(picked);
      if (!mounted) return;
      showJovxSnack(context, JovxBirthDateStrings.saved);
      await load(refresh: true);
    } on JovxApiException catch (e) {
      if (mounted) showJovxSnack(context, accountErrorText(e));
    } finally {
      if (mounted) setState(() => savingBirthDate = false);
    }
  }

  Widget _row(
    String label,
    String value, {
    required IconData icon,
    bool ltrValue = false,
    Key? tileKey,
    VoidCallback? onEdit,
  }) {
    return ListTile(
      key: tileKey,
      onTap: onEdit,
      leading: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: JovxColors.mintSoft,
          borderRadius: BorderRadius.circular(JovxRadii.sm),
        ),
        child: Icon(icon, color: JovxColors.emerald, size: 18),
      ),
      title: Text(
        label,
        style: const TextStyle(
          color: JovxColors.gray,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      trailing: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .42,
        ),
        child: _editable(onEdit != null, Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textDirection: ltrValue ? TextDirection.ltr : TextDirection.rtl,
          textAlign: TextAlign.end,
          style: const TextStyle(
            color: JovxColors.evergreen,
            fontWeight: FontWeight.w700,
          ),
        )),
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle, IconData icon) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: JovxColors.mintSoft,
            borderRadius: BorderRadius.circular(JovxRadii.sm),
          ),
          child: Icon(icon, color: JovxColors.emerald, size: 20),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: JovxColors.evergreen,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: JovxColors.gray, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _supportNote() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, color: JovxColors.emerald),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'الاسم ورقم الهاتف وبيانات العضوية الحساسة للقراءة فقط.',
                    style: TextStyle(color: JovxColors.ink, height: 1.35),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SupportScreen()),
              ),
              icon: const Icon(Icons.support_agent),
              label: const Text('التواصل مع خدمة العملاء'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          children: [
            const Icon(Icons.cloud_off, color: JovxColors.error, size: 34),
            const SizedBox(height: 8),
            Text(error, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: load,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}

String _date(DateTime? date) {
  if (date == null) return '—';

  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');

  return '$day/$month/${date.year}';
}
