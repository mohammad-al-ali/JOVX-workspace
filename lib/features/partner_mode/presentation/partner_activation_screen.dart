import 'dart:async';

import 'package:flutter/material.dart';

import '../data/partner_repository.dart';
import '../domain/partner_models.dart';
import '../domain/partner_product_pricing.dart';
import '../services/partner_push_registration.dart';
import 'partner_dashboard_screen.dart';
import 'partner_visual.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerActivationScreen extends StatefulWidget {
  final PartnerRepository repository;

  const PartnerActivationScreen({
    super.key,
    required this.repository,
  });

  @override
  State<PartnerActivationScreen> createState() =>
      _PartnerActivationScreenState();
}

class _PartnerActivationScreenState extends State<PartnerActivationScreen> {
  final fullName = TextEditingController();
  final phone = TextEditingController();
  final activationCode = TextEditingController();
  final pin = TextEditingController();
  final pinConfirmation = TextEditingController();

  bool busy = false;
  String error = '';

  @override
  void dispose() {
    fullName.dispose();
    phone.dispose();
    activationCode.dispose();
    pin.dispose();
    pinConfirmation.dispose();
    super.dispose();
  }

  bool _weakPin(String value) {
    if (value.split('').toSet().length == 1) return true;
    return const {'123456', '654321', '012345', '987654'}.contains(value);
  }

  Future<void> _activate() async {
    if (busy) return;
    final cleanName = fullName.text.trim();
    final cleanPhone = PartnerProductPricing.normalizeDigits(phone.text)
        .replaceAll(RegExp(r'[\s-]'), '');
    final cleanCode = activationCode.text.trim().toUpperCase();
    final cleanPin = PartnerProductPricing.normalizeDigits(pin.text).trim();
    final confirmation = PartnerProductPricing.normalizeDigits(pinConfirmation.text).trim();

    String? validationError;
    if (cleanName.length < 2 || cleanName.length > 100) {
      validationError = 'أدخل الاسم الكامل كما سيظهر في حساب الشريك.';
    } else if (!RegExp(r'^(?:\+?963|0)?9\d{8}$').hasMatch(cleanPhone)) {
      validationError = 'أدخل رقم هاتف سوري صحيح، مثل 09XXXXXXXX.';
    } else if (!RegExp(r'^PS-[A-Z2-9]{5}-[A-Z2-9]{5}$')
        .hasMatch(cleanCode)) {
      validationError = 'أدخل كود التفعيل بالصيغة PS-XXXXX-XXXXX.';
    } else if (!RegExp(r'^\d{6}$').hasMatch(cleanPin)) {
      validationError = 'PIN الجديد يجب أن يكون 6 أرقام.';
    } else if (_weakPin(cleanPin)) {
      validationError = 'اختر PIN أقوى وتجنب الأرقام المتكررة أو المتسلسلة.';
    } else if (cleanPin != confirmation) {
      validationError = 'تأكيد PIN غير مطابق.';
    }

    if (validationError != null) {
      setState(() => error = validationError!);
      return;
    }

    setState(() {
      busy = true;
      error = '';
    });
    try {
      final signedIn = await widget.repository.activate(
        fullName: cleanName,
        phone: cleanPhone,
        activationCode: cleanCode,
        pin: cleanPin,
      );
      if (!mounted) return;
      if (!signedIn) {
        Navigator.pop(context, phone.text.trim());
        return;
      }

      unawaited(
        PartnerPushRegistration.instance
            .requestPermissionAndRegister(widget.repository),
      );
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => PartnerDashboardScreen(
            repository: widget.repository,
          ),
        ),
        (_) => false,
      );
    } catch (exception) {
      if (mounted) setState(() => error = partnerErrorText(exception));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تفعيل حساب شريك')),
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
                    eyebrow: 'FIRST ACTIVATION',
                    title: 'تفعيل حساب شريك لأول مرة',
                    subtitle:
                        'استخدم كود الدعوة مرة واحدة، ثم اختر PIN جديدًا لا تشاركه مع أحد.',
                    icon: Icons.how_to_reg_rounded,
                  ),
                  const SizedBox(height: 20),
                  _field(
                    controller: fullName,
                    label: 'الاسم الكامل',
                    action: TextInputAction.next,
                    key: const Key('partner-activation-full-name'),
                  ),
                  _field(
                    controller: phone,
                    label: 'رقم الهاتف',
                    type: TextInputType.phone,
                    action: TextInputAction.next,
                    key: const Key('partner-activation-phone'),
                  ),
                  _field(
                    controller: activationCode,
                    label: 'كود التفعيل',
                    hint: 'PS-XXXXX-XXXXX',
                    action: TextInputAction.next,
                    direction: TextDirection.ltr,
                    capitalization: TextCapitalization.characters,
                    key: const Key('partner-activation-code'),
                  ),
                  _field(
                    controller: pin,
                    label: 'PIN جديد (6 أرقام)',
                    type: TextInputType.number,
                    action: TextInputAction.next,
                    obscure: true,
                    direction: TextDirection.ltr,
                    key: const Key('partner-activation-pin'),
                  ),
                  _field(
                    controller: pinConfirmation,
                    label: 'تأكيد PIN',
                    type: TextInputType.number,
                    action: TextInputAction.done,
                    obscure: true,
                    direction: TextDirection.ltr,
                    onSubmitted: (_) => _activate(),
                    key: const Key('partner-activation-pin-confirmation'),
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      error,
                      key: const Key('partner-activation-error'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const Key('partner-activation-submit'),
                    onPressed: busy ? null : _activate,
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.verified_user_outlined),
                    label: Text(busy ? 'جاري التفعيل...' : 'تفعيل الحساب'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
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

  Widget _field({
    required TextEditingController controller,
    required String label,
    required TextInputAction action,
    Key? key,
    String? hint,
    TextInputType type = TextInputType.text,
    TextDirection? direction,
    TextCapitalization capitalization = TextCapitalization.none,
    bool obscure = false,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: key,
        controller: controller,
        keyboardType: type,
        textInputAction: action,
        textDirection: direction,
        textCapitalization: capitalization,
        obscureText: obscure,
        autocorrect: !obscure,
        enableSuggestions: !obscure,
        onSubmitted: onSubmitted,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
