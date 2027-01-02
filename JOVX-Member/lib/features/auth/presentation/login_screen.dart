import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/utils/jovx_digits_input.dart';
import '../../../core/localization/jovx_l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_shadows.dart';
import '../../../core/brand/jovx_mark.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_language_selector.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../card/presentation/card_sign_in_screen.dart';
import '../../partner_mode/presentation/partner_login_screen.dart';
import 'family_access_screen.dart';
import 'pin_recovery_screen.dart';
import '../../../core/design/jovx_radius.dart';

class LoginScreen extends StatelessWidget {
  final JovxController controller;
  const LoginScreen({super.key, required this.controller});

  Widget _arabicOnlyRoute(Widget child) {
    return Directionality(
      textDirection: jovxTextDirection,
      child: child,
    );
  }

  Future<void> _openCardScanner(BuildContext context) async {
    final navigator = Navigator.of(context);
    final usePhone = await navigator.push<bool>(
      MaterialPageRoute(
        builder: (_) => _arabicOnlyRoute(CardSignInScreen(app: controller)),
      ),
    );
    if (usePhone == true && navigator.mounted) {
      await navigator.push<void>(
        MaterialPageRoute(builder: (_) => _MemberPhoneLoginScreen(controller: controller)),
      );
    }
  }

  void _openOtherMethods(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _OtherLoginMethodsScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = JovxEntryStrings(controller.appLanguage);
    final size = MediaQuery.sizeOf(context);
    final compact = size.height < 720;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: JovxColors.darkCanvas,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: JovxColors.darkCanvas,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: JovxColors.darkCanvas,
        extendBody: true,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              switch (controller.appLanguage) {
                JovxAppLanguage.ar => 'assets/auth/login_hero_family_card.jpg',
                JovxAppLanguage.en => 'assets/auth/login_hero_family_card_en.webp',
                JovxAppLanguage.ku => 'assets/auth/login_hero_family_card_ku.webp',
              },
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .14, .34, .60, 1],
                  colors: [
                    Color(0xEE06211B),
                    Color(0xB806211B),
                    Color(0x1006211B),
                    Color(0xC207211C),
                    JovxColors.darkCanvas,
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(22, compact ? 8 : 12, 22, 18),
                child: Column(
                  children: [
                    SizedBox(height: compact ? 0 : 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      decoration: BoxDecoration(
                        color: JovxColors.evergreen.withValues(alpha: .64),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white.withValues(alpha: .14)),
                      ),
                      child: JovxWordmark(
                        color: Colors.white,
                        symbolSize: compact ? 29 : 34,
                      ),
                    ),
                    SizedBox(height: compact ? 2 : 6),
                    Text.rich(
                      TextSpan(
                        children: _headlineSpans(controller.appLanguage),
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 23.5 : 27.5,
                        height: 1.32,
                        fontWeight: FontWeight.w500,
                        shadows: const [
                          Shadow(
                            blurRadius: 16,
                            color: Color(0x77000000),
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    _HeroButton(
                      primary: true,
                      icon: Icons.qr_code_scanner_rounded,
                      label: text.scanCard,
                      onPressed: () => _openCardScanner(context),
                    ),
                    const SizedBox(height: 12),
                    _HeroButton(
                      primary: false,
                      icon: Icons.apps_rounded,
                      label: text.otherLoginOptions,
                      onPressed: () => _openOtherMethods(context),
                    ),
                    SizedBox(height: compact ? 0 : 4),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<InlineSpan> _headlineSpans(JovxAppLanguage language) {
    final text = JovxEntryStrings(language);
    return [
      TextSpan(text: text.headlineStart),
      TextSpan(
        text: text.headlineHighlight,
        style: const TextStyle(
          color: JovxColors.warmAccent,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];
  }
}

class _HeroButton extends StatelessWidget {
  final bool primary;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _HeroButton({
    required this.primary,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    const gold = JovxColors.warmAccent;
    final radius = BorderRadius.circular(26);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: Ink(
          height: 62,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: primary
                ? const LinearGradient(
                    colors: [JovxColors.emerald, JovxColors.evergreen],
                  )
                : null,
            color: primary ? null : const Color(0x26031411),
            border: Border.all(
              color: gold.withValues(alpha: primary ? .92 : .76),
              width: 1.25,
            ),
            boxShadow: primary
                ? const [
                    BoxShadow(
                      color: Color(0x36000000),
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: primary ? gold : JovxColors.warmAccent,
                size: 25,
              ),
              const SizedBox(width: 13),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtherLoginMethodsScreen extends StatelessWidget {
  final JovxController controller;
  const _OtherLoginMethodsScreen({required this.controller});

  Widget _arabicOnlyRoute(Widget child) {
    return Directionality(
      textDirection: jovxTextDirection,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = JovxEntryStrings(controller.appLanguage);

    void open(Widget child) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => child),
      );
    }

    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: AppBar(
        title: Text(text.otherLoginOptions),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: JovxLanguageSelector(
                      selected: controller.appLanguage,
                      onChanged: controller.setAppLanguage,
                      compact: true,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    text.chooseLoginType,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: JovxColors.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text.otherLoginHint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: JovxColors.gray,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _LoginMethodTile(
                    icon: Icons.phone_android_rounded,
                    title: text.phoneLogin,
                    emphasized: true,
                    onTap: () => open(
                      _MemberPhoneLoginScreen(controller: controller),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _LoginMethodTile(
                    icon: Icons.family_restroom_rounded,
                    title: text.familyMember,
                    subtitle: text.familyMemberHint,
                    onTap: () => open(
                      FamilyAccessScreen(controller: controller),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _LoginMethodTile(
                    icon: Icons.person_outline_rounded,
                    title: text.guest,
                    subtitle: text.guestHint,
                    onTap: () {
                      controller.continueAsGuest();
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                  ),
                  const SizedBox(height: 12),
                  _LoginMethodTile(
                    icon: Icons.storefront_rounded,
                    title: text.partner,
                    subtitle: text.partnerHint,
                    onTap: () => open(
                      _arabicOnlyRoute(PartnerLoginScreen(appController: controller)),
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

class _LoginMethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool emphasized;
  final VoidCallback onTap;

  const _LoginMethodTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: emphasized ? JovxColors.evergreen : JovxColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: emphasized
                  ? JovxColors.warmAccent.withValues(alpha: .46)
                  : JovxColors.lightGray,
            ),
            boxShadow: emphasized ? JovxShadows.softLift : null,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: emphasized
                      ? Colors.white.withValues(alpha: .10)
                      : JovxColors.mintSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: emphasized ? JovxColors.warmAccent : JovxColors.emerald,
                  size: 23,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: emphasized ? Colors.white : JovxColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 15.5,
                      ),
                    ),
                    if (subtitle case final subtitle?) ...[
                      const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: emphasized
                            ? Colors.white.withValues(alpha: .72)
                            : JovxColors.gray,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: emphasized
                    ? Colors.white.withValues(alpha: .65)
                    : JovxColors.gray,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberPhoneLoginScreen extends StatefulWidget {
  final JovxController controller;
  const _MemberPhoneLoginScreen({required this.controller});

  @override
  State<_MemberPhoneLoginScreen> createState() =>
      _MemberPhoneLoginScreenState();
}

class _MemberPhoneLoginScreenState extends State<_MemberPhoneLoginScreen> {
  final id = TextEditingController();
  final pin = TextEditingController();
  final idFocus = FocusNode();
  final pinFocus = FocusNode();
  final scrollController = ScrollController();
  final loginButtonKey = GlobalKey();
  bool obscurePin = true;

  /// The controller's error is shown only once this screen has tried to sign in;
  /// before that it may belong to another screen, such as the scanned card's.
  bool attempted = false;

  /// What this form itself refuses, before asking the server.
  String formError = '';

  @override
  void initState() {
    super.initState();
    idFocus.addListener(_handleCredentialFocus);
    pinFocus.addListener(_handleCredentialFocus);
  }

  void _handleCredentialFocus() {
    if (!idFocus.hasFocus && !pinFocus.hasFocus) return;
    Future<void>.delayed(const Duration(milliseconds: 320), () async {
      if (!mounted) return;
      final targetContext = loginButtonKey.currentContext;
      if (targetContext == null) return;
      await Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: .92,
      );
    });
  }

  @override
  void dispose() {
    id.dispose();
    pin.dispose();
    idFocus.removeListener(_handleCredentialFocus);
    pinFocus.removeListener(_handleCredentialFocus);
    idFocus.dispose();
    pinFocus.dispose();
    scrollController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final c = widget.controller;
    if (c.busy) return;
    FocusScope.of(context).unfocus();
    final text = JovxEntryStrings(c.appLanguage);
    final typedPin = JovxDigitsInputFormatter.latin(pin.text.trim());
    if (id.text.trim().isEmpty || !JovxFieldRules.isPin(typedPin)) {
      setState(() => formError = text.signInIncomplete);
      return;
    }
    setState(() {
      formError = '';
      attempted = true;
    });
    await c.login(id.text.trim(), typedPin);
    if (!mounted) return;
    if (c.loggedIn || c.partnerLoggedIn) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    setState(() {});
  }

  Widget _loginActionButton(JovxController c, {Key? key}) {
    final text = JovxEntryStrings(c.appLanguage);
    return FilledButton(
      key: key,
      onPressed: c.busy ? null : _login,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      child: c.busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Colors.white,
              ),
            )
          : Text(text.memberLogin),
    );
  }

  Widget _arabicOnlyRoute(Widget child) {
    return Directionality(
      textDirection: jovxTextDirection,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final text = JovxEntryStrings(c.appLanguage);
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(text.phoneLogin),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                      decoration: BoxDecoration(
                        color: JovxColors.white,
                        borderRadius: BorderRadius.circular(JovxRadii.xl),
                        border: Border.all(color: JovxColors.lightGray),
                        boxShadow: JovxShadows.softLift,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            text.phoneLogin,
                            style: const TextStyle(
                              color: JovxColors.ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 20,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: id,
                            focusNode: idFocus,
                            // A phone or a membership number (letters and dashes): the server decides.
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.username],
                            onSubmitted: (_) => pinFocus.requestFocus(),
                            decoration: InputDecoration(
                              labelText: text.identifier,
                              prefixIcon: const Icon(Icons.phone_android_rounded),
                            ),
                          ),
                          const SizedBox(height: 11),
                          TextField(
                            controller: pin,
                            focusNode: pinFocus,
                            obscureText: obscurePin,
                            keyboardType: TextInputType.number,
                            inputFormatters: const [JovxDigitsInputFormatter(maxDigits: 6)],
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onSubmitted: (_) => _login(),
                            decoration: InputDecoration(
                              labelText: text.pin,
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                tooltip: obscurePin ? text.showPin : text.hidePin,
                                onPressed: () =>
                                    setState(() => obscurePin = !obscurePin),
                                icon: Icon(
                                  obscurePin
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => _arabicOnlyRoute(
                                    PinRecoveryScreen(
                                      initialIdentifier: id.text.trim(),
                                    ),
                                  ),
                                ),
                              ),
                              child: Text(text.forgotPin),
                            ),
                          ),
                          if (formError.isNotEmpty || (attempted && c.error.isNotEmpty)) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: JovxColors.error.withValues(alpha: .07),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: JovxColors.error.withValues(alpha: .18),
                                ),
                              ),
                              child: Text(
                                formError.isNotEmpty ? formError : c.error,
                                style: const TextStyle(
                                  color: JovxColors.error,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                          if (!keyboardVisible) ...[
                            const SizedBox(height: 14),
                            _loginActionButton(c, key: loginButtonKey),
                          ] else
                            const SizedBox(height: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Inside the body, which ends above the keyboard; a bottom bar would sit behind it.
            if (keyboardVisible)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: _loginActionButton(c),
              ),
          ],
        ),
      ),
    );
  }
}

