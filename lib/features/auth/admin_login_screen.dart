import 'package:flutter/material.dart';

import '../../core/brand/admin_brand_mark.dart';
import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../widgets/admin_widgets.dart';
import '../../data/admin_repository.dart';

class AdminLoginScreen extends StatefulWidget {
  final AdminRepository repository;
  final ValueChanged<AdminLoginResult> onLoggedIn;
  const AdminLoginScreen({
    super.key,
    required this.repository,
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
        !(RegExp(r'^[A-Za-z][A-Za-z0-9_]{2,19}$').hasMatch(normalizedIdentifier)
            ? normalizedPin.length >= 12 && normalizedPin.length <= 128
            : RegExp(r'^\d{6}$').hasMatch(normalizedPin))) {
      setState(
        () => error = 'أدخل اسم المستخدم وكلمة المرور (12 حرفًا على الأقل).',
      );
      return;
    }
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final result = await widget.repository.login(
        identifier: normalizedIdentifier,
        pin: normalizedPin,
      );
      if (!mounted) return;
      widget.onLoggedIn(result);
    } on AdminApiException catch (e) {
      if (mounted) setState(() => error = adminErrorText(e));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تسجيل الدخول.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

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
                    keyboardType: TextInputType.visiblePassword,
                    obscureText: obscure,
                    maxLength: 128,
                    autocorrect: false,
                    enableSuggestions: false,
                    onSubmitted: (_) => login(),
                    decoration: InputDecoration(
                      labelText: 'كلمة المرور',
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
