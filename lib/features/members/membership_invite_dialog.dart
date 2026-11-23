import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/network/admin_api.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';

String normalizeMemberPhone(String raw) {
  var value = raw
      .trim()
      .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
        final c = match[0]!;
        const arabic = '٠١٢٣٤٥٦٧٨٩', persian = '۰۱۲۳۴۵۶۷۸۹';
        return (arabic.contains(c) ? arabic.indexOf(c) : persian.indexOf(c))
            .toString();
      })
      .replaceAll(RegExp(r'[\s()-]'), '');
  if (value.startsWith('00')) value = '+${value.substring(2)}';
  if (RegExp(r'^09\d{8}$').hasMatch(value)) {
    value = '+963${value.substring(1)}';
  } else if (RegExp(r'^9\d{8}$').hasMatch(value)) {
    value = '+963$value';
  } else if (RegExp(r'^9639\d{8}$').hasMatch(value)) {
    value = '+$value';
  }
  return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(value) ? value : '';
}

Future<void> showMembershipInvite(
  BuildContext context,
  AdminRepository repository, {
  String? membershipId,
}) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      _InviteDialog(repository: repository, membershipId: membershipId),
);

class _InviteDialog extends StatefulWidget {
  const _InviteDialog({required this.repository, this.membershipId});
  final AdminRepository repository;
  final String? membershipId;
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

class _InviteDialogState extends State<_InviteDialog> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      phone = TextEditingController(),
      relation = TextEditingController();
  bool busy = false;
  String error = '', code = '', expires = '';
  bool get family => widget.membershipId != null;
  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    relation.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final result = family
          ? await widget.repository.inviteFamilyMember(
              widget.membershipId!,
              name: name.text.trim(),
              phone: normalizeMemberPhone(phone.text),
              relation: relation.text.trim(),
            )
          : await widget.repository.createActivationCode(
              phone: normalizeMemberPhone(phone.text),
              note: 'إضافة عضو: ${name.text.trim()}',
            );
      if (!mounted) return;
      setState(() {
        code = s(result['activation_code']);
        expires = s(result['activation_expires_at'], s(result['expires_at']));
      });
    } on AdminApiException catch (e) {
      if (mounted) setState(() => error = adminErrorText(e));
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'تعذر تأكيد إنشاء الرمز. راجع الطلب قبل إعادة المحاولة.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: AlertDialog(
      title: Text(
        code.isNotEmpty
            ? 'رمز التفعيل جاهز'
            : family
            ? 'إضافة فرد للعائلة'
            : 'إضافة عضو',
      ),
      content: SingleChildScrollView(
        child: code.isNotEmpty
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SelectableText(
                    code,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('الهاتف: ${phone.text}'),
                  if (expires.isNotEmpty)
                    Text('الصلاحية: ${dateTimeText(expires)}'),
                  const Text(
                    'انسخ الرمز قبل الإغلاق. يستخدمه صاحبه في تطبيق الزبون لإكمال التفعيل واختيار رمز دخوله.',
                  ),
                ],
              )
            : Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      family
                          ? 'تُرسل دعوة مرتبطة بهذه العضوية. يكتمل انضمام الفرد بعد تفعيلها في تطبيق الزبون.'
                          : 'أصدر رمزًا مرتبطًا برقم الهاتف. تظهر العضوية ضمن الأعضاء بعد أن يكمل صاحبها التفعيل في تطبيق الزبون.',
                    ),
                    TextFormField(
                      controller: name,
                      enabled: !busy,
                      maxLength: 120,
                      decoration: const InputDecoration(
                        labelText: 'الاسم الكامل',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().length < 2 ? 'أدخل الاسم' : null,
                    ),
                    TextFormField(
                      controller: phone,
                      enabled: !busy,
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'رقم الهاتف',
                      ),
                      validator: (v) => normalizeMemberPhone(v ?? '').isEmpty
                          ? 'أدخل رقم هاتف صحيحًا'
                          : null,
                    ),
                    if (family)
                      TextFormField(
                        controller: relation,
                        enabled: !busy,
                        maxLength: 50,
                        decoration: const InputDecoration(
                          labelText: 'صلة القرابة',
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'أدخل صلة القرابة'
                            : null,
                      ),
                    if (error.isNotEmpty)
                      Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    if (busy) const LinearProgressIndicator(),
                  ],
                ),
              ),
      ),
      actions: code.isNotEmpty
          ? [
              TextButton.icon(
                onPressed: () => Clipboard.setData(ClipboardData(text: code)),
                icon: const Icon(Icons.copy),
                label: const Text('نسخ الرمز'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('تم الحفظ'),
              ),
            ]
          : [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const Text('رجوع'),
              ),
              FilledButton(
                onPressed: busy ? null : save,
                child: Text(family ? 'إنشاء دعوة' : 'إصدار رمز التفعيل'),
              ),
            ],
    ),
  );
}
