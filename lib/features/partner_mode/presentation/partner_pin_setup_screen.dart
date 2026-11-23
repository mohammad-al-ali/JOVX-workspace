import 'dart:async';

import 'package:flutter/material.dart';

import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import 'partner_dashboard_screen.dart';
import 'partner_store_orders_screen.dart';
import 'partner_visual.dart';
import '../services/partner_push_registration.dart';
import '../services/partner_push_signal.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerPinSetupScreen extends StatefulWidget {
  final PartnerRepository repository;
  final String phone;

  const PartnerPinSetupScreen({
    super.key,
    required this.repository,
    required this.phone,
  });

  @override
  State<PartnerPinSetupScreen> createState() => _PartnerPinSetupScreenState();
}

class _PartnerPinSetupScreenState extends State<PartnerPinSetupScreen> {
  final pin = TextEditingController();
  final confirm = TextEditingController();
  bool busy = false;
  String error = '';

  @override
  void dispose() {
    pin.dispose();
    confirm.dispose();
    super.dispose();
  }

  bool _weak(String value) {
    if (RegExp(r'^(\d)\1{5}$').hasMatch(value)) return true;
    return const {
      '123456', '654321', '000000', '111111', '222222', '333333',
      '444444', '555555', '666666', '777777', '888888', '999999',
    }.contains(value);
  }

  Future<void> _save() async {
    if (busy) return;
    final value = pin.text.trim();
    final again = confirm.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(value)) {
      setState(() => error = 'PIN الدائم يجب أن يكون 6 أرقام.');
      return;
    }
    if (value != again) {
      setState(() => error = 'تأكيد PIN غير مطابق.');
      return;
    }
    if (_weak(value)) {
      setState(() => error = 'اختر PIN أقوى وتجنب الأرقام المتكررة أو المتسلسلة.');
      return;
    }
    setState(() { busy = true; error = ''; });
    try {
      await widget.repository.setPermanentPin(value);
      await widget.repository.login(widget.phone, value);
      unawaited(
        PartnerPushRegistration.instance
            .requestPermissionAndRegister(widget.repository),
      );
      if (!mounted) return;
      final openOrders = PartnerPushSignal.takePendingOrdersOpen();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => openOrders
              ? PartnerStoreOrdersScreen(repository: widget.repository)
              : PartnerDashboardScreen(repository: widget.repository),
        ),
        (_) => false,
      );
    } catch (e) {
      if (mounted) setState(() => error = partnerErrorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('تأمين PIN الشريك'),
        ),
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
                      eyebrow: 'SECURITY SETUP',
                      title: 'أنشئ PIN دائمًا وآمنًا',
                      subtitle: 'تم التحقق من PIN الحالي. اختر الآن PIN دائمًا جديدًا لا يعرفه إلا أنت؛ لن يبدأ وضع الشريك قبل إكمال هذه الخطوة.',
                      icon: Icons.lock_reset_rounded,
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: pin,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'PIN دائم جديد',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirm,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      onSubmitted: (_) => _save(),
                      decoration: const InputDecoration(
                        labelText: 'تأكيد PIN الدائم',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (error.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(error, textAlign: TextAlign.center,
                        style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: busy ? null : _save,
                      icon: busy
                          ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.verified_user_outlined),
                      label: Text(busy ? 'جاري الحفظ...' : 'اعتماد PIN الدائم'),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
