import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/network/jovx_api.dart';
import '../data/auth_repository.dart';
import '../../../core/design/jovx_spacing.dart';

class FamilyAccessScreen extends StatefulWidget {
  final JovxController controller;
  const FamilyAccessScreen({super.key, required this.controller});
  @override
  State<FamilyAccessScreen> createState() => _FamilyAccessScreenState();
}
class _FamilyAccessScreenState extends State<FamilyAccessScreen> {
  final repository = AuthRepository();
  final code = TextEditingController();
  final phone = TextEditingController();
  final pin = TextEditingController();
  bool firstTime = true, busy = false, obscure = true;
  String error = '';
  @override
  void dispose() { code.dispose(); phone.dispose(); pin.dispose(); super.dispose(); }
  Future<void> submit() async {
    if (busy) return;
    if (phone.text.trim().isEmpty || !RegExp(r'^\d{6}$').hasMatch(pin.text.trim()) ||
        (firstTime && code.text.trim().isEmpty)) {
      setState(() => error = 'أدخل رقم الهاتف وPIN من 6 أرقام، وكود التفعيل لأول دخول.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() { busy = true; error = ''; });
    try {
      final result = firstTime
          ? await repository.familyActivateAndLogin(onActivated: () { if (mounted) setState(() => firstTime = false); }, activationCode: code.text.trim().toUpperCase(), phone: phone.text.trim(), pin: pin.text.trim())
          : await repository.familyLogin(phone: phone.text.trim(), pin: pin.text.trim());
      await widget.controller.acceptMemberSession(result.session);
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on JovxApiException catch (e) {
      if (mounted) {
        setState(() => error = e.code == memberSignInUnavailableCode
            ? JovxEntryStrings(widget.controller.appLanguage).signInMethodUnavailable
            : familyAccessErrorText(e));
      }
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر الدخول. تحقق من الاتصال وحاول مجدداً.');
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('دخول فرد العائلة')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(JovxSpacing.ml), children: [
      const Icon(Icons.family_restroom_rounded, size: 56),
      const SizedBox(height: 16),
      Text(firstTime ? 'فعّل حسابك بخطوة واحدة' : 'أهلاً بعودتك', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      const Text('يُحفظ دخولك على هذا الجهاز. يمكنك التصفح وكسب نقاط مشاهدة الفيديو، والشراء بالنقاط متاح لصاحب العضوية فقط.'),
      const SizedBox(height: 20),
      if (firstTime) ...[
        TextField(controller: code, enabled: !busy, textDirection: TextDirection.ltr,
          textCapitalization: TextCapitalization.characters, textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'كود التفعيل', prefixIcon: Icon(Icons.key))),
        const SizedBox(height: 12),
      ],
      TextField(controller: phone, enabled: !busy, keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr, textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.telephoneNumber],
        decoration: const InputDecoration(labelText: 'رقم الهاتف المسجل في الدعوة', prefixIcon: Icon(Icons.phone_outlined))),
      const SizedBox(height: 12),
      TextField(controller: pin, enabled: !busy, obscureText: obscure, keyboardType: TextInputType.number,
        textDirection: TextDirection.ltr, maxLength: 6, textInputAction: TextInputAction.done,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly], onSubmitted: (_) => submit(),
        decoration: InputDecoration(labelText: firstTime ? 'اختر PIN من 6 أرقام' : 'PIN', counterText: '',
          prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(
            onPressed: () => setState(() => obscure = !obscure),
            icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined)))),
      if (error.isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(error, style: TextStyle(color: Theme.of(context).colorScheme.error))),
      const SizedBox(height: 20),
      FilledButton(onPressed: busy ? null : submit,
        child: Text(busy ? 'جارٍ الدخول...' : firstTime ? 'تفعيل الحساب والدخول' : 'تسجيل الدخول')),
      TextButton(onPressed: busy ? null : () => setState(() { firstTime = !firstTime; error = ''; }),
        child: Text(firstTime ? 'فعّلت حسابي سابقاً' : 'لدي كود تفعيل جديد')),
    ])),
  );
}
