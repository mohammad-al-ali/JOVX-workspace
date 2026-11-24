import 'dart:async';

import 'package:flutter/material.dart';
import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import '../domain/partner_product_pricing.dart';
import 'partner_dashboard_screen.dart';
import 'partner_activation_screen.dart';
import 'partner_pin_setup_screen.dart';
import 'partner_store_orders_screen.dart';
import 'partner_visual.dart';
import '../services/partner_push_registration.dart';
import '../services/partner_push_signal.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerLoginScreen extends StatefulWidget {
  final PartnerRepository? repository;

  const PartnerLoginScreen({super.key, this.repository});

  @override
  State<PartnerLoginScreen> createState() => _PartnerLoginScreenState();
}

class _PartnerLoginScreenState extends State<PartnerLoginScreen> {
  final phone = TextEditingController();
  final pin = TextEditingController();
  late final PartnerRepository repo;
  bool busy = false;
  String error = '';
  String notice = '';

  @override
  void initState() {
    super.initState();
    repo = widget.repository ?? PartnerRepository();
    unawaited(_restoreSession());
  }

  Future<void> _restoreSession() async {
    setState(() => busy = true);
    try {
      final session = await repo.sessions.readPartner().timeout(const Duration(seconds: 3));
      if (session == null || !mounted) return;
      final openOrders = PartnerPushSignal.takePendingOrdersOpen();
      final focusOrderId = openOrders ? PartnerPushSignal.takePendingOrderId() : null;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => openOrders
          ? PartnerStoreOrdersScreen(repository: repo, focusOrderId: focusOrderId)
          : PartnerDashboardScreen(repository: repo)));
    } catch (_) {
      // Login remains available when no durable session can be restored.
    } finally { if (mounted) setState(() => busy = false); }
  }

  @override
  void dispose() {
    phone.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (busy) return;
    final cleanPhone = PartnerProductPricing.normalizeDigits(phone.text).replaceAll(RegExp(r'[\s-]'), '');
    final cleanPin = PartnerProductPricing.normalizeDigits(pin.text).trim();
    if (!RegExp(r'^(?:\+?963|0)?9\d{8}$').hasMatch(cleanPhone)) {
      setState(() => error = 'أدخل رقم هاتف سوري صحيح، مثل 09XXXXXXXX.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(cleanPin)) {
      setState(() => error = 'PIN يجب أن يكون 6 أرقام.');
      return;
    }

    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      final loginPhone = cleanPhone;
      final firstLogin = await repo.login(loginPhone, cleanPin);
      if (!firstLogin) {
        unawaited(
          PartnerPushRegistration.instance.requestPermissionAndRegister(repo),
        );
      }
      if (!mounted) return;
      final openOrders =
          !firstLogin && PartnerPushSignal.takePendingOrdersOpen();
      final focusOrderId = openOrders ? PartnerPushSignal.takePendingOrderId() : null;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => firstLogin
              ? PartnerPinSetupScreen(repository: repo, phone: loginPhone)
              : openOrders
                  ? PartnerStoreOrdersScreen(repository: repo, focusOrderId: focusOrderId)
                  : PartnerDashboardScreen(repository: repo),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => error = partnerErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _openActivation() async {
    if (busy) return;
    final activatedPhone = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerActivationScreen(repository: repo),
      ),
    );
    if (!mounted || activatedPhone == null) return;
    phone.text = activatedPhone;
    setState(() {
      error = '';
      notice = 'تم تفعيل الحساب. أدخل PIN الجديد لتسجيل الدخول.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('دخول الشريك')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(JovxSpacing.ml),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const PartnerScreenIntro(
                    eyebrow: 'دخول الشريك',
                    title: 'بوابة شريك JOVX',
                    subtitle: 'أدخل رقم الهاتف ورمز الدخول. للحساب الجديد استخدم تفعيل الحساب أولًا.',
                    icon: Icons.storefront_rounded,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    onSubmitted: (_) => _login(),
                    decoration: const InputDecoration(
                      labelText: 'PIN',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      error,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  if (notice.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      notice,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: busy ? null : _login,
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.login),
                    label: Text(busy ? 'جاري الدخول...' : 'دخول'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    key: const Key('partner-first-activation-button'),
                    onPressed: busy ? null : _openActivation,
                    icon: const Icon(Icons.how_to_reg_outlined),
                    label: const Text('تفعيل حساب شريك لأول مرة'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                    ),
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
