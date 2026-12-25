import 'package:flutter/material.dart';

import '../../core/brand/admin_brand_mark.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_numbers.dart';
import '../../widgets/admin_widgets.dart';
import '../../data/admin_repository.dart';
import 'data/admin_auth_repository.dart';

class AdminLoginScreen extends StatefulWidget {
  final AdminAuthRepository auth;
  final ValueChanged<AdminLoginResult> onLoggedIn;
  const AdminLoginScreen({
    super.key,
    required this.auth,
    required this.onLoggedIn,
  });

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final identifier = TextEditingController();
  final pin = TextEditingController();
  bool busy = false;
  bool obscure = true;
  String error = '';

  @override
  void dispose() {
    identifier.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (busy) return;
    final normalizedIdentifier = identifier.text.trim();
    final normalizedPin = pin.text.trim();
    if (normalizedIdentifier.isEmpty ||
        !RegExp(r'^\d{6}$').hasMatch(normalizedPin)) {
      setState(
        () => error = 'أدخل اسم المستخدم والرمز السري (6 أرقام).',
      );
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final identity = await widget.auth.signIn(
        username: normalizedIdentifier,
        pin: normalizedPin,
      );
      if (!mounted) return;
      // The dashboard overview still comes from the legacy console: empty.
      widget.onLoggedIn(
        AdminLoginResult(identity: identity, overview: const {}),
      );
    } on AdminSignInFailure catch (e) {
      if (mounted) setState(() => error = signInErrorText(e.reason));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تسجيل الدخول.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static String signInErrorText(AdminSignInFailureReason reason) =>
      switch (reason) {
        AdminSignInFailureReason.invalidCredentials =>
          'بيانات الدخول غير صحيحة.',
        AdminSignInFailureReason.notStaff =>
          'هذا الحساب ليس حساب إدارة.',
        AdminSignInFailureReason.locked =>
          'الحساب مقفل مؤقتًا بسبب محاولات دخول متكررة.',
        AdminSignInFailureReason.rateLimited =>
          'محاولات كثيرة. انتظر قليلًا ثم حاول مرة أخرى.',
        AdminSignInFailureReason.network => 'تعذر الاتصال بالشبكة.',
        AdminSignInFailureReason.unknown => 'تعذر تسجيل الدخول.',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  const AdminBrandPanel(
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          AdminBrandMark(size: 72),
                          SizedBox(height: 14),
                          Text(
                            'JOVX Admin',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: AdminPalette.surface,
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'مركز التحكم — مسؤولا الإدارة',
                            style: TextStyle(
                              color: AdminPalette.mint,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  TextField(
                    controller: identifier,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.text,
                    decoration: const InputDecoration(
                      labelText: 'اسم المستخدم',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pin,
                    textDirection: TextDirection.ltr,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [AdminDigitsInputFormatter()],
                    obscureText: obscure,
                    maxLength: 6,
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => login(),
                    decoration: InputDecoration(
                      labelText: 'الرمز السري',
                      prefixIcon: const Icon(Icons.lock_outline),
                      counterText: '',
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: busy ? null : login,
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: const Text('دخول الإدارة'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'دخول مسؤولي JOVX.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
