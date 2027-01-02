import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/app/jovx_controller.dart';
import '../data/partner_repository.dart';

import 'partner_shell.dart';
import 'partner_visual.dart';
import '../services/partner_push_registration.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_partner_auth_strings.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/storage/member_session_identity.dart';
import '../domain/partner_auth_repository.dart';

class PartnerLoginScreen extends StatefulWidget {
  final PartnerRepository? repository;

  /// The app-wide controller: with it the app itself opens the partner area, as after
  /// the shared sign-in. Null only in tests.
  final JovxController? appController;

  const PartnerLoginScreen({super.key, this.repository, this.appController});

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
      if (!isSpringSession(session)) {
        // Left by a build that signed partners in through the old server: the new
        // server cannot use it, so the partner signs in again.
        await repo.sessions.clearPartner();
        return;
      }
      _openPartnerArea();
    } catch (_) {
      // Login remains available when no durable session can be restored.
    } finally { if (mounted) setState(() => busy = false); }
  }

  void _openPartnerArea() {
    final app = widget.appController;
    if (app != null && !app.loggedIn) {
      app.openPartnerArea();
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PartnerShell(appController: app)));
  }

  @override
  void dispose() {
    phone.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (busy) return;
    final cleanPhone = JovxDigitsInputFormatter.latin(phone.text).replaceAll(RegExp(r'[\s-]'), '');
    final cleanPin = JovxDigitsInputFormatter.latin(pin.text).trim();
    if (!JovxFieldRules.isPhone(cleanPhone)) {
      setState(() => error = JovxPartnerAuthStrings.invalidPhone);
      return;
    }
    if (!JovxFieldRules.isPin(cleanPin)) {
      setState(() => error = JovxPartnerAuthStrings.invalidPin);
      return;
    }

    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      await repo.auth.login(phone: cleanPhone, pin: cleanPin);
      unawaited(
        PartnerPushRegistration.instance.requestPermissionAndRegister(repo),
      );
      if (!mounted) return;
      _openPartnerArea();
    } on PartnerLoginFailure catch (failure) {
      if (mounted) setState(() => error = _failureText(failure));
    } catch (_) {
      if (mounted) setState(() => error = JovxPartnerAuthStrings.unknown);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  static String _failureText(PartnerLoginFailure failure) {
    final wait = failure.retryAfter;
    final minutes = wait == null ? null : (wait.inSeconds / 60).ceil().clamp(1, 1 << 20);
    return switch (failure.reason) {
      PartnerLoginFailureReason.invalidCredentials => JovxPartnerAuthStrings.invalidCredentials,
      PartnerLoginFailureReason.locked => JovxPartnerAuthStrings.locked(minutes),
      PartnerLoginFailureReason.rateLimited => JovxPartnerAuthStrings.rateLimited(minutes),
      PartnerLoginFailureReason.notAPartner => JovxPartnerAuthStrings.notAPartner,
      PartnerLoginFailureReason.network => JovxPartnerAuthStrings.network,
      PartnerLoginFailureReason.sessionChanged ||
      PartnerLoginFailureReason.unknown =>
        JovxPartnerAuthStrings.unknown,
    };
  }

  void _forgotPin() => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      key: const Key('partner-forgot-pin-dialog'),
      title: Text(JovxPartnerAuthStrings.forgotPin),
      content: Text(JovxPartnerAuthStrings.forgotPinBody),
      actions: [TextButton(onPressed: () => Navigator.pop(dialog), child: Text(JovxPartnerAuthStrings.close))],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(JovxPartnerAuthStrings.appBarTitle)),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(JovxSpacing.ml),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PartnerScreenIntro(
                    eyebrow: JovxPartnerAuthStrings.introEyebrow,
                    title: JovxPartnerAuthStrings.introTitle,
                    subtitle: JovxPartnerAuthStrings.introSubtitle,
                    icon: Icons.storefront_rounded,
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: JovxPartnerAuthStrings.phoneLabel,
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pin,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [JovxDigitsInputFormatter(maxDigits: 6)],
                    obscureText: true,
                    onSubmitted: (_) => _login(),
                    decoration: InputDecoration(
                      labelText: JovxPartnerAuthStrings.pinLabel,
                      border: const OutlineInputBorder(),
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
                    label: Text(busy ? JovxPartnerAuthStrings.signingIn : JovxPartnerAuthStrings.signIn),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    key: const Key('partner-forgot-pin'),
                    onPressed: _forgotPin,
                    child: Text(JovxPartnerAuthStrings.forgotPin),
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
