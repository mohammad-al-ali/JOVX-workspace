import 'package:flutter/material.dart';

import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/utils/jovx_phone_input.dart';

/// Sign-in of a family account: the phone and the six-digit PIN the card holder
/// chose when adding the family member. There is no activation step.
class FamilyAccessScreen extends StatefulWidget {
  final JovxController controller;
  const FamilyAccessScreen({super.key, required this.controller});

  @override
  State<FamilyAccessScreen> createState() => _FamilyAccessScreenState();
}

class _FamilyAccessScreenState extends State<FamilyAccessScreen> {
  final phone = TextEditingController();
  final pin = TextEditingController();
  bool obscure = true;

  /// A form problem found before anything is sent; server failures come from the controller.
  String formError = '';

  /// The controller's error is shown only once this screen has tried to sign in;
  /// before that it may belong to another screen.
  bool attempted = false;

  JovxController get controller => widget.controller;

  @override
  void dispose() {
    phone.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (controller.busy) return;
    final text = JovxEntryStrings(controller.appLanguage);
    if (phone.text.trim().isEmpty || !RegExp(r'^\d{6}$').hasMatch(pin.text.trim())) {
      setState(() => formError = text.familySignInIncomplete);
      return;
    }
    if (!JovxFieldRules.isPhone(phone.text)) {
      setState(() => formError = JovxFieldStrings.phoneInvalid);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      formError = '';
      attempted = true;
    });
    final signedIn = await controller.familyLogin(phone.text.trim(), pin.text.trim());
    if (!mounted) return;
    if (signedIn) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = JovxEntryStrings(controller.appLanguage);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final busy = controller.busy;
        final error = formError.isNotEmpty ? formError : attempted ? controller.error : '';
        return Scaffold(
          appBar: AppBar(title: Text(text.familySignInTitle)),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(JovxSpacing.ml),
              children: [
                const Icon(Icons.family_restroom_rounded, size: 56),
                const SizedBox(height: 16),
                Text(text.familySignInHeading, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(text.familySignInBody),
                const SizedBox(height: 20),
                TextField(
                  key: const Key('family-sign-in-phone'),
                  controller: phone,
                  enabled: !busy,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: [jovxPhoneInput],
                  decoration: InputDecoration(
                    labelText: text.familySignInPhone,
                    hintText: text.familySignInPhoneExample,
                    hintTextDirection: TextDirection.ltr,
                    helperText: text.familySignInPhoneHelp,
                    helperMaxLines: 2,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('family-sign-in-pin'),
                  controller: pin,
                  enabled: !busy,
                  obscureText: obscure,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  maxLength: 6,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  inputFormatters: [const JovxDigitsInputFormatter()],
                  onSubmitted: (_) => submit(),
                  decoration: InputDecoration(
                    labelText: text.familySignInPin,
                    counterText: '',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: obscure ? text.showPin : text.hidePin,
                      onPressed: () => setState(() => obscure = !obscure),
                      icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    ),
                  ),
                ),
                if (error.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      error,
                      key: const Key('family-sign-in-error'),
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('family-sign-in-submit'),
                  onPressed: busy ? null : submit,
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Text(text.familySignInSubmit),
                ),
                const SizedBox(height: 12),
                Text(
                  text.familySignInForgotPin,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
