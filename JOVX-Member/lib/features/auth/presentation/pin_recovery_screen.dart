import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_motion.dart';
import '../../../core/design/jovx_shadows.dart';
import '../data/auth_repository.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

class PinRecoveryScreen extends StatefulWidget {
  final String initialIdentifier;

  const PinRecoveryScreen({
    super.key,
    this.initialIdentifier = '',
  });

  @override
  State<PinRecoveryScreen> createState() => _PinRecoveryScreenState();
}

class _PinRecoveryScreenState extends State<PinRecoveryScreen> {
  final AuthRepository repository = AuthRepository();

  late final TextEditingController identifier;
  final recoveryCode = TextEditingController();
  final newPin = TextEditingController();
  final confirmPin = TextEditingController();

  final identifierFocus = FocusNode();
  final recoveryFocus = FocusNode();
  final newPinFocus = FocusNode();
  final confirmPinFocus = FocusNode();
  final actionKey = GlobalKey();

  int step = 0;
  bool busy = false;
  bool obscureNewPin = true;
  bool obscureConfirmPin = true;
  String error = '';
  String nextRecoveryCode = '';
  bool confirmedSaved = false;

  @override
  void initState() {
    super.initState();
    identifier = TextEditingController(text: widget.initialIdentifier);
    for (final node in [
      identifierFocus,
      recoveryFocus,
      newPinFocus,
      confirmPinFocus,
    ]) {
      node.addListener(_handleCredentialFocus);
    }
  }

  void _handleCredentialFocus() {
    if (!identifierFocus.hasFocus &&
        !recoveryFocus.hasFocus &&
        !newPinFocus.hasFocus &&
        !confirmPinFocus.hasFocus) {
      return;
    }
    _scheduleActionReveal();
  }

  void _scheduleActionReveal() {
    Future<void>.delayed(const Duration(milliseconds: 320), () async {
      if (!mounted) return;
      final targetContext = actionKey.currentContext;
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
    identifier.dispose();
    recoveryCode.dispose();
    newPin.dispose();
    confirmPin.dispose();
    for (final node in [
      identifierFocus,
      recoveryFocus,
      newPinFocus,
      confirmPinFocus,
    ]) {
      node.removeListener(_handleCredentialFocus);
      node.dispose();
    }
    super.dispose();
  }

  void _continueToPin() {
    if (busy) return;

    final id = identifier.text.trim();
    final recovery = _normalizedRecoveryCode(recoveryCode.text);

    if (id.isEmpty) {
      setState(() => error = 'أدخل رقم العضوية أو رقم الهاتف.');
      identifierFocus.requestFocus();
      return;
    }

    if (!RegExp(r'^RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$')
        .hasMatch(recovery)) {
      setState(() {
        error = 'أدخل رمز الاسترداد بالصيغة RC-XXXX-XXXX-XXXX.';
      });
      recoveryFocus.requestFocus();
      return;
    }

    recoveryCode.text = recovery;
    FocusScope.of(context).unfocus();
    setState(() {
      error = '';
      step = 1;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      newPinFocus.requestFocus();
      _scheduleActionReveal();
    });
  }

  Future<void> submit() async {
    if (busy) return;

    final id = identifier.text.trim();
    final recovery = _normalizedRecoveryCode(recoveryCode.text);
    final pin = newPin.text.trim();
    final confirm = confirmPin.text.trim();

    if (id.isEmpty || recovery.isEmpty) {
      setState(() {
        step = 0;
        error = 'أدخل رقم العضوية أو الهاتف ورمز الاسترداد.';
      });
      return;
    }

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() => error = 'رمز PIN الجديد يجب أن يكون 6 أرقام.');
      newPinFocus.requestFocus();
      return;
    }

    if (pin != confirm) {
      setState(() => error = 'تأكيد رمز PIN غير مطابق.');
      confirmPinFocus.requestFocus();
      return;
    }

    if (_weakPin(pin)) {
      setState(() {
        error = 'اختر رمز PIN أقوى وتجنب الأرقام المتكررة أو 123456.';
      });
      newPinFocus.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = '';
    });

    try {
      final result = await repository.resetPin(
        identifier: id,
        recoveryCode: recovery,
        newPin: pin,
      );

      nextRecoveryCode = result.recoveryCode;
      confirmedSaved = false;
      recoveryCode.clear();
      newPin.clear();
      confirmPin.clear();
    } on JovxApiException catch (e) {
      if (e.code == 'invalid_recovery') {
        step = 0;
      }
      error = pinRecoveryErrorText(e);
    } catch (_) {
      error = 'تعذر تغيير رمز PIN حالياً.';
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  void finish() {
    if (!confirmedSaved) {
      setState(() => error = 'أكد أنك حفظت رمز الاسترداد الجديد.');
      return;
    }
    Navigator.pop(context);
  }

  void _backToRecoveryData() {
    FocusScope.of(context).unfocus();
    setState(() {
      step = 0;
      error = '';
      newPin.clear();
      confirmPin.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: nextRecoveryCode.isEmpty && step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (nextRecoveryCode.isNotEmpty) {
          showJovxSnack(context, 'احفظ رمز الاسترداد الجديد قبل مغادرة الصفحة.');
          return;
        }
        if (step == 1) _backToRecoveryData();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: JovxColors.softWhite,
        appBar: AppBar(
          title: const Text('استرجاع رمز PIN'),
          backgroundColor: JovxColors.softWhite,
          surfaceTintColor: Colors.transparent,
        ),
        body: SafeArea(
          top: false,
          child: nextRecoveryCode.isNotEmpty
              ? _successView(context)
              : _formView(context),
        ),
      ),
    );
  }

  Widget _formView(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + bottomInset),
      children: [
        _introCard(),
        const SizedBox(height: 16),
        _progressHeader(),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: JovxMotionSpec.normal,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: step == 0 ? _recoveryDataCard() : _newPinCard(),
        ),
        const SizedBox(height: 12),
        _lostRecoveryHelp(),
      ],
    );
  }

  Widget _introCard() {
    return Container(
      padding: const EdgeInsets.all(JovxSpacing.md),
      decoration: BoxDecoration(
        color: JovxColors.white,
        borderRadius: BorderRadius.circular(JovxRadii.xl),
        border: Border.all(color: JovxColors.lightGray),
        boxShadow: JovxShadows.softLift,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: JovxColors.mintSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_reset_rounded,
              color: JovxColors.emerald,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'استعد حسابك بأمان',
                  style: TextStyle(
                    color: JovxColors.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'استخدم رمز الاسترداد الذي حفظته سابقًا لتعيين PIN جديد.',
                  style: TextStyle(
                    color: JovxColors.gray,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _progressHeader() {
    final isPinStep = step == 1;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: JovxColors.softWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: JovxColors.lightGray),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _stepDot(number: '1', active: !isPinStep, done: isPinStep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isPinStep ? 'تعيين PIN جديد' : 'بيانات الاسترداد',
                  style: const TextStyle(
                    color: JovxColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                isPinStep ? '2 من 2' : '1 من 2',
                style: const TextStyle(
                  color: JovxColors.gray,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              _stepDot(number: '2', active: isPinStep, done: false),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(JovxRadii.pill),
            child: LinearProgressIndicator(
              minHeight: 5,
              value: isPinStep ? 1 : .5,
              backgroundColor: JovxColors.lightGray,
              valueColor: const AlwaysStoppedAnimation(JovxColors.emerald),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepDot({
    required String number,
    required bool active,
    required bool done,
  }) {
    return Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active || done ? JovxColors.emerald : JovxColors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: active || done ? JovxColors.emerald : JovxColors.lightGray,
        ),
      ),
      child: done
          ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
          : Text(
              number,
              style: TextStyle(
                color: active ? Colors.white : JovxColors.gray,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
    );
  }

  Widget _recoveryDataCard() {
    return Container(
      key: const ValueKey('recovery-data-step'),
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'أدخل بيانات الاسترداد',
            style: TextStyle(
              color: JovxColors.ink,
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'أدخل رقم العضوية أو الهاتف، ثم رمز الاسترداد المحفوظ لديك.',
            style: TextStyle(
              color: JovxColors.gray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: identifier,
            focusNode: identifierFocus,
            enabled: !busy,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => recoveryFocus.requestFocus(),
            decoration: _inputDecoration(
              label: 'رقم الهاتف أو العضوية',
              hint: 'JVX-000001 أو 09xxxxxxxx',
              icon: Icons.person_outline_rounded,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: recoveryCode,
            focusNode: recoveryFocus,
            enabled: !busy,
            textCapitalization: TextCapitalization.characters,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _continueToPin(),
            decoration: _inputDecoration(
              label: 'رمز الاسترداد',
              hint: 'RC-XXXX-XXXX-XXXX',
              icon: Icons.key_rounded,
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            _errorBanner(error),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            key: actionKey,
            onPressed: busy ? null : _continueToPin,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('متابعة'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: JovxColors.evergreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'لن يتم تغيير رمز PIN في هذه الخطوة.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: JovxColors.gray,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _newPinCard() {
    return Container(
      key: const ValueKey('new-pin-step'),
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'اختر PIN جديد',
            style: TextStyle(
              color: JovxColors.ink,
              fontSize: 21,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'استخدم 6 أرقام يصعب تخمينها. سيتم التحقق من بيانات الاسترداد عند تأكيد التغيير.',
            style: TextStyle(
              color: JovxColors.gray,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: JovxColors.mintSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.shield_outlined,
                  color: JovxColors.emerald,
                  size: 19,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'سيُستبدل رمز الاسترداد القديم فقط بعد نجاح العملية.',
                    style: TextStyle(
                      color: JovxColors.evergreen,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: newPin,
            focusNode: newPinFocus,
            enabled: !busy,
            obscureText: obscureNewPin,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            maxLength: 6,
            onSubmitted: (_) => confirmPinFocus.requestFocus(),
            decoration: _inputDecoration(
              label: 'PIN الجديد',
              icon: Icons.lock_outline_rounded,
              counterText: '',
              suffix: IconButton(
                tooltip: obscureNewPin ? 'إظهار PIN' : 'إخفاء PIN',
                onPressed: () {
                  setState(() => obscureNewPin = !obscureNewPin);
                },
                icon: Icon(
                  obscureNewPin
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmPin,
            focusNode: confirmPinFocus,
            enabled: !busy,
            obscureText: obscureConfirmPin,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            maxLength: 6,
            onSubmitted: (_) => submit(),
            decoration: _inputDecoration(
              label: 'تأكيد PIN الجديد',
              icon: Icons.verified_user_outlined,
              counterText: '',
              suffix: IconButton(
                tooltip: obscureConfirmPin ? 'إظهار PIN' : 'إخفاء PIN',
                onPressed: () {
                  setState(() => obscureConfirmPin = !obscureConfirmPin);
                },
                icon: Icon(
                  obscureConfirmPin
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
          ),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 12),
            _errorBanner(error),
          ],
          const SizedBox(height: 18),
          FilledButton.icon(
            key: actionKey,
            onPressed: busy ? null : submit,
            icon: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.lock_reset_rounded),
            label: Text(busy ? 'جارٍ التحقق...' : 'تعيين PIN الجديد'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              backgroundColor: JovxColors.evergreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: busy ? null : _backToRecoveryData,
            child: const Text('العودة لتعديل بيانات الاسترداد'),
          ),
        ],
      ),
    );
  }

  BoxDecoration _panelDecoration() {
    return BoxDecoration(
      color: JovxColors.white,
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: JovxColors.lightGray),
      boxShadow: JovxShadows.softLift,
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    required IconData icon,
    String? counterText,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      counterText: counterText,
      prefixIcon: Icon(icon, color: JovxColors.gray),
      suffixIcon: suffix,
      filled: true,
      fillColor: JovxColors.softWhite,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: JovxColors.lightGray),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(
          color: JovxColors.emerald,
          width: 1.6,
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: JovxColors.lightGray),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
    );
  }

  Widget _errorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: JovxColors.error.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: JovxColors.error.withValues(alpha: .22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: JovxColors.error,
            size: 19,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: JovxColors.error,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lostRecoveryHelp() {
    return TextButton.icon(
      onPressed: () {
        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            icon: const Icon(Icons.support_agent_rounded),
            title: const Text('فقدت رمز الاسترداد؟'),
            content: const Text(
              'إذا فقدت PIN ورمز الاسترداد معًا، يلزم التحقق من هويتك يدويًا عبر إدارة JOVX قبل استعادة الحساب.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('حسنًا'),
              ),
            ],
          ),
        );
      },
      icon: const Icon(Icons.help_outline_rounded, size: 19),
      label: const Text('فقدت رمز الاسترداد؟ تواصل مع إدارة JOVX'),
      style: TextButton.styleFrom(foregroundColor: JovxColors.emerald),
    );
  }

  Widget _successView(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      children: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: JovxColors.mintSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_user_rounded,
              size: 46,
              color: JovxColors.emerald,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'تم تعيين PIN الجديد',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: JovxColors.ink,
            fontSize: 25,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        const Text(
          'رمز الاسترداد السابق لم يعد صالحًا. احفظ الرمز الجديد الآن.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: JovxColors.gray,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: JovxColors.white,
            borderRadius: BorderRadius.circular(JovxRadii.xl),
            border: Border.all(color: JovxColors.lightGray),
            boxShadow: JovxShadows.softLift,
          ),
          child: Column(
            children: [
              const Text(
                'رمز الاسترداد الجديد',
                style: TextStyle(
                  color: JovxColors.gray,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              SelectableText(
                nextRecoveryCode,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: JovxColors.ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: nextRecoveryCode),
                  );
                  if (!mounted) return;
                  showJovxSnack(context, 'تم نسخ رمز الاسترداد الجديد.');
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('نسخ الرمز'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: JovxColors.softWhite,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: JovxColors.lightGray),
          ),
          child: CheckboxListTile(
            value: confirmedSaved,
            onChanged: (value) {
              setState(() {
                confirmedSaved = value == true;
                error = '';
              });
            },
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: JovxColors.emerald,
            title: const Text(
              'حفظت رمز الاسترداد في مكان آمن.',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: const Text('ستحتاجه إذا نسيت PIN مستقبلًا.'),
          ),
        ),
        if (error.isNotEmpty) ...[
          const SizedBox(height: 12),
          _errorBanner(error),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: finish,
          icon: const Icon(Icons.login_rounded),
          label: const Text('العودة لتسجيل الدخول'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            backgroundColor: JovxColors.evergreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ],
    );
  }
}

String _normalizedRecoveryCode(String value) {
  final raw = value.trim().toUpperCase().replaceAll(RegExp(r'\s+'), '');
  if (RegExp(r'^RC-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$')
      .hasMatch(raw)) {
    return raw;
  }

  final compact = raw.replaceAll('-', '');
  final payload = compact.startsWith('RC') ? compact.substring(2) : compact;
  if (RegExp(r'^[A-Z0-9]{12}$').hasMatch(payload)) {
    return 'RC-${payload.substring(0, 4)}-${payload.substring(4, 8)}-${payload.substring(8, 12)}';
  }
  return raw;
}

bool _weakPin(String pin) {
  if (RegExp(r'^(\d)\1{5}$').hasMatch(pin)) return true;
  return const {
    '123456',
    '654321',
    '000000',
    '111111',
    '222222',
    '333333',
    '444444',
    '555555',
    '666666',
    '777777',
    '888888',
    '999999',
  }.contains(pin);
}
