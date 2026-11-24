import 'dart:async';
import '../data/card_access_request_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/design/jovx_colors.dart';

import '../../../core/app/jovx_controller.dart';
import '../../../core/localization/jovx_locale.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../data/card_repository.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/widgets/jovx_snack.dart';

enum _CardStep { scan, profile, createPin, recovery, pin }

class CardActivationScreen extends StatefulWidget {
  final JovxController controller;
  const CardActivationScreen({super.key, required this.controller});

  @override
  State<CardActivationScreen> createState() => _CardActivationScreenState();
}

class _CardActivationScreenState extends State<CardActivationScreen> {
  final repo = CardRepository();
  final scanner = MobileScannerController(
    formats: const [],
    detectionSpeed: DetectionSpeed.normal,
    detectionTimeoutMs: 120,
    cameraResolution: const Size(1280, 720),
    lensType: CameraLensType.normal,
    autoZoom: true,
  );

  final fullName = TextEditingController();
  final phone = TextEditingController();
  final pin = TextEditingController();
  final pinConfirm = TextEditingController();

  _CardStep step = _CardStep.scan;
  CardCheck? check;
  ActivationDraft? draft;
  bool busy = false;
  bool scanLocked = false;
  bool responsibility = false;
  String error = '';
  String lastScan = '';
  DateTime? lastAttemptAt;
  String recoveryCode = '';
  StoredSession? pendingSession;
  bool recoveryConfirmed = false;
  final requestStore = const CardAccessRequestStore();
  @override
  void initState() {
    super.initState();
    // Never resume the retired customer-submitted request workflow after an upgrade.
    unawaited(requestStore.clear().catchError((Object _) {}));
  }

  @override
  void dispose() {
    scanner.dispose();
    fullName.dispose();
    phone.dispose();
    pin.dispose();
    pinConfirm.dispose();
    super.dispose();
  }

  Future<void> _scanValue(String raw, {bool retry = false}) async {
    if (busy || scanLocked || step != _CardStep.scan || raw.trim().isEmpty)
      return;
    if (!retry &&
        raw == lastScan &&
        lastAttemptAt != null &&
        DateTime.now().difference(lastAttemptAt!) < const Duration(seconds: 2))
      return;
    lastAttemptAt = DateTime.now();
    lastScan = raw;
    scanLocked = true;
    setState(() {
      busy = true;
      error = '';
    });

    Future<void>? stopping;
    try {
      stopping = scanner.stop().catchError((Object _) {});
      final result = await repo.checkRaw(raw);
      await stopping;
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      check = result;
      draft = null;
      pin.clear();
      pinConfirm.clear();

      if (result.readyForActivation) {
        step = _CardStep.profile;
      } else if (result.firstTime) {
        step = _CardStep.createPin;
      } else {
        step = _CardStep.pin;
      }
    } on JovxApiException catch (e) {
      await stopping;
      if (!mounted) return;
      _resetForScan(message: _errorText(e.code, e.data));
    } catch (_) {
      await stopping;
      if (!mounted) return;
      _resetForScan(
        message: 'تعذر التحقق من البطاقة. تحقق من الاتصال وحاول مجدداً.',
      );
    } finally {
      if (mounted) setState(() => busy = false);

      scanLocked = false;
    }
  }

  void _resetForScan({String message = ''}) {
    check = null;
    draft = null;
    pendingSession = null;
    recoveryCode = '';
    recoveryConfirmed = false;
    step = _CardStep.scan;
    error = message;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted && step == _CardStep.scan) {
        try {
          await scanner.start();
        } catch (_) {}
      }
    });
  }

  Future<void> _prepareProfile() async {
    final c = check;
    if (c == null || busy) return;

    final name = fullName.text.trim();
    final mobile = phone.text.trim();

    if (name.length < 2) {
      setState(() => error = 'اكتب الاسم الكامل بشكل صحيح.');
      return;
    }
    if (mobile.isEmpty) {
      setState(() => error = 'أدخل رقم الهاتف.');
      return;
    }
    if (!responsibility) {
      setState(() => error = 'أكد مسؤوليتك عن صحة الاسم ورقم الهاتف.');
      return;
    }

    setState(() {
      busy = true;
      error = '';
    });

    try {
      draft = await repo.prepareActivation(
        credential: c.credential,
        fullName: name,
        phone: mobile,
      );
      if (!mounted) return;
      setState(() => step = _CardStep.createPin);
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = _errorText(e.code, e.data));
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر تجهيز التفعيل. حاول مرة ثانية.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  bool _weakPin(String value) {
    const weak = {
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
    };
    return weak.contains(value) || RegExp(r'^(\d)\1{5}$').hasMatch(value);
  }

  Future<void> _createPin() async {
    final c = check;
    if (c == null || busy) return;

    final value = pin.text.trim();
    final confirm = pinConfirm.text.trim();
    final needsProfile = c.readyForActivation;
    final relink = needsProfile && draft?.existingAccount == true;

    if (!RegExp(r'^\d{6}$').hasMatch(value)) {
      setState(() => error = 'PIN يجب أن يكون 6 أرقام.');
      return;
    }
    if (!relink && value != confirm) {
      setState(() => error = 'تأكيد PIN غير مطابق.');
      return;
    }
    if (!relink && _weakPin(value)) {
      setState(
        () => error = 'اختر PIN أقوى ولا تستخدم 123456 أو أرقاماً مكررة.',
      );
      return;
    }

    setState(() {
      busy = true;
      error = '';
    });

    try {
      CardAuthCompletion completion;

      if (needsProfile) {
        final d = draft;
        if (d == null) {
          setState(() {
            step = _CardStep.profile;
            error = 'أعد إدخال بيانات التفعيل.';
          });
          return;
        }

        completion = await repo.activateNewCard(
          credential: c.credential,
          fullName: d.fullName,
          phone: d.phone,
          pin: value,
        );
      } else {
        completion = await repo.setPin(credential: c.credential, pin: value);
      }

      if (!mounted) return;

      if (needsProfile) {
        if (completion.memberNumber.isNotEmpty) {
          check = CardCheck.fromResponse(c.credential, {
            'card_state': 'active',
            'first_time': false,
            'member': {'member_number': completion.memberNumber},
          });
        } else if (completion.session == null) {
          check = await repo.checkRaw(lastScan);
        }
      }
      if (!mounted) return;
      if (completion.hasRecoveryCode) {
        setState(() {
          pendingSession = completion.session;
          recoveryCode = completion.recoveryCode;
          recoveryConfirmed = false;
          step = _CardStep.recovery;
          error = '';
        });
        return;
      }

      final session = completion.session;
      if (session == null) {
        setState(() {
          step = _CardStep.pin;
          pin.clear();
          pinConfirm.clear();
          error = 'تم إنشاء PIN. أدخله الآن للدخول.';
        });
        return;
      }

      await _finishSession(session);
    } on JovxApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'existing_account_pin_invalid' && draft != null) {
        draft = ActivationDraft(
          fullName: draft!.fullName,
          phone: draft!.phone,
          existingAccount: true,
        );
      }
      setState(() => error = _errorText(e.code, e.data));
    } catch (_) {
      if (mounted) {
        setState(() => error = 'تعذر إنشاء PIN حالياً. حاول مرة ثانية.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _finishRecoveryStep() async {
    if (!recoveryConfirmed) {
      setState(() {
        error = 'أكد أنك حفظت Recovery Code قبل المتابعة.';
      });
      return;
    }

    final session = pendingSession;

    recoveryCode = '';
    pendingSession = null;
    recoveryConfirmed = false;
    error = '';

    if (session != null) {
      await _finishSession(session);
      return;
    }

    if (!mounted) return;

    setState(() {
      step = _CardStep.pin;
      pin.clear();
      pinConfirm.clear();
      error = 'تم التفعيل. أدخل PIN الجديد للدخول.';
    });
  }

  Future<void> _loginWithPin() async {
    final c = check;
    if (c == null || busy) return;

    final value = pin.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(value)) {
      setState(() => error = 'PIN يجب أن يكون 6 أرقام.');
      return;
    }

    setState(() {
      busy = true;
      error = '';
    });

    try {
      final session = await repo.loginExisting(
        memberNumber: c.memberNumber,
        pin: value,
      );
      await _finishSession(session);
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = _errorText(e.code, e.data));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تسجيل الدخول. حاول مرة ثانية.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _finishSession(StoredSession session) async {
    try {
      await widget.controller.acceptMemberSession(session);
    } on JovxApiException catch (e) {
      if (e.code != memberSignInUnavailableCode) rethrow;
      // The card flow produced a session this version cannot use: stay signed
      // out, on the PIN step, and say so.
      if (!mounted) return;
      setState(() {
        step = _CardStep.pin;
        error = JovxEntryStrings(widget.controller.appLanguage).signInMethodUnavailable;
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  String _errorText(String code, Map<String, dynamic> data) {
    final retry = data['retry_after_minutes'] ?? 15;
    final map = <String, String>{
      'CARD_REGISTRATION_ADMIN_ONLY':
          'إضافة بطاقة جديدة تتم حصراً من تطبيق الإدارة. راجع الإدارة لتسجيل بطاقتك.',
      'CARD_LOOKUP_UNAVAILABLE': 'تعذر التحقق من تسجيل البطاقة. حاول مجددًا.',
      'CARD_ACTIVATION_UNAVAILABLE':
          'تعذر تأكيد التفعيل. أعد مسح البطاقة للتحقق من حالتها.',
      'CARD_TOKEN_TOO_SHORT': 'الباركود غير مكتمل. أعد مسح البطاقة.',
      'CARD_REVIEW_REQUIRED': 'يجب تسجيل البطاقة أولًا من تطبيق الإدارة.',
      'MEMBERSHIP_REVIEW_REQUIRED': 'عضويتك بانتظار مراجعة الإدارة.',
      'PHONE_ALREADY_REGISTERED':
          'رقم الهاتف مرتبط بحساب آخر. استخدم بيانات ذلك الحساب أو راجع الإدارة.',
      'CARD_UNAVAILABLE': 'البطاقة موقوفة أو مرتبطة بحساب آخر.',
      'EMPTY_CARD_VALUE': 'تمت قراءة الباركود، لكن لم نجد محتوى صالحاً داخله.',
      'unknown_card': 'البطاقة غير مسجّلة. راجع الإدارة لإضافتها أولًا.',
      'invalid_card': 'البطاقة غير مسجّلة. راجع الإدارة لإضافتها أولًا.',
      'card_inactive': 'هذه البطاقة موجودة لكنها موقوفة حالياً.',
      'card_expired': 'انتهت صلاحية هذه البطاقة.',
      'card_blocked': 'هذه البطاقة محظورة ولا يمكن تفعيلها.',
      'card_already_claimed': 'تم تفعيل هذه البطاقة مسبقاً.',
      'activation_required': 'هذه البطاقة جديدة وتحتاج إكمال التفعيل.',
      'membership_unavailable': 'هذه العضوية غير متاحة حالياً.',
      'too_many_attempts': 'محاولات كثيرة. حاول بعد $retry دقيقة.',
      'already_initialized':
          'تم تفعيل هذه البطاقة مسبقاً. أعد المسح ثم أدخل PIN.',
      'member_profile_incomplete': 'بيانات العضو غير مكتملة. راجع إدارة JOVX.',
      'member_auth_missing': 'تعذر ربط البطاقة بالحساب. راجع إدارة JOVX.',
      'pin_setup_failed': 'تعذر إنشاء PIN حالياً. حاول مرة ثانية.',
      'pin_must_be_6_digits': 'PIN يجب أن يكون 6 أرقام.',
      'pin_too_weak': 'اختر PIN أقوى ولا تستخدم 123456 أو أرقاماً مكررة.',
      'existing_account_pin_invalid':
          'هذا الرقم مرتبط بحساب سابق. أدخل PIN الحالي لذلك الحساب.',
      'account_has_active_card':
          'هذا الحساب مرتبط ببطاقة أخرى حالياً. أوقف البطاقة الأخرى من الإدارة أولاً.',
      'existing_membership_unavailable':
          'الحساب موجود لكن عضويته غير فعالة حالياً.',
      'existing_account_not_initialized':
          'الحساب القديم لم يكتمل إعداد دخوله. راجع الإدارة لإعادة ضبط PIN.',
      'card_relink_failed': 'تعذر إعادة ربط البطاقة بالحساب السابق.',
      'invalid_credentials': 'PIN غير صحيح.',
      'account_locked': 'تم قفل الدخول مؤقتاً. حاول بعد $retry دقيقة.',
      'account_unavailable': 'هذا الحساب غير متاح حالياً.',
      'CARD_RESPONSE_INVALID': 'استجاب الخادم لكن بيانات البطاقة ناقصة.',
      'SESSION_MISSING': 'تمت العملية لكن لم يتم إنشاء جلسة دخول.',
      'SESSION_SAVE_FAILED': 'تعذر حفظ جلسة الدخول بأمان على الجهاز.',
      'NETWORK_TIMEOUT':
          'استغرق الاتصال وقتاً أطول من المتوقع. حاول مرة ثانية.',
      'NETWORK_ERROR': 'تعذر الاتصال بالخادم. تحقق من الإنترنت وحاول مجدداً.',
      'INTERNAL_ERROR': 'حدث خطأ بالخادم. حاول مرة ثانية.',
    };
    return map[code] ??
        map[code.toLowerCase()] ??
        map[code.toUpperCase()] ??
        'تعذر إكمال العملية. تحقق من الاتصال وحاول مجدداً.';
  }

  String get _appBarTitle =>
      step == _CardStep.pin ? 'تسجيل الدخول ببطاقة JOVX' : 'تفعيل بطاقة JOVX';

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: step != _CardStep.recovery,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && step == _CardStep.recovery) {
          showJovxSnack(context, 'احفظ Recovery Code وأكد الحفظ قبل مغادرة هذه الخطوة.');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: FittedBox(fit: BoxFit.scaleDown, child: Text(_appBarTitle)),
          actions: [
            if (step != _CardStep.scan && step != _CardStep.recovery)
              IconButton(
                tooltip: 'إعادة المسح',
                onPressed: busy
                    ? null
                    : () => setState(() {
                        _resetForScan();
                        pin.clear();
                        pinConfirm.clear();
                      }),
                icon: const Icon(Icons.qr_code_scanner),
              ),
          ],
        ),
        body: switch (step) {
          _CardStep.scan => _scanView(),
          _CardStep.profile => _profileView(),
          _CardStep.createPin => _createPinView(),
          _CardStep.recovery => _recoveryView(),
          _CardStep.pin => _pinView(),
        },
      ),
    );
  }

  Widget _scanView() {
    const jovxGold = JovxColors.warmAccent;

    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          tapToFocus: true,
          controller: scanner,
          onDetect: (capture) {
            if (capture.barcodes.isEmpty) return;
            for (final barcode in capture.barcodes) {
              final value = barcode.rawValue;
              if (value != null && value.trim().isNotEmpty) {
                _scanValue(value);
                break;
              }
            }
          },
          errorBuilder: (context, cameraError) => Container(
            color: JovxColors.evergreen,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.no_photography_outlined,
                  color: Colors.white,
                  size: 42,
                ),
                const SizedBox(height: 14),
                const Text(
                  'تعذر فتح الكاميرا',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'تفعيل البطاقة يعتمد على المسح. امنح JOVX إذن استخدام الكاميرا من إعدادات الهاتف ثم أعد المحاولة.\n${cameraError.errorCode.name}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, height: 1.5),
                ),
              ],
            ),
          ),
          placeholderBuilder: (_) => const ColoredBox(
            color: JovxColors.evergreen,
            child: Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          ),
        ),
        Container(color: Colors.black.withValues(alpha: 0.10)),
        Positioned(
          top: 20,
          left: 18,
          right: 18,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _scannerActionButton(
                icon: Icons.flash_on_rounded,
                tooltip: 'تشغيل أو إيقاف الفلاش',
                onTap: busy ? null : scanner.toggleTorch,
              ),
              _scannerActionButton(
                icon: Icons.cameraswitch_rounded,
                tooltip: 'تبديل الكاميرا',
                onTap: busy ? null : scanner.switchCamera,
              ),
            ],
          ),
        ),
        Center(
          child: IgnorePointer(
            child: Container(
              width: 300,
              height: 182,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.94),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.20),
                    blurRadius: 22,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Stack(
                children: [
                  _ScanCorner(alignment: Alignment.topLeft),
                  _ScanCorner(alignment: Alignment.topRight),
                  _ScanCorner(alignment: Alignment.bottomLeft),
                  _ScanCorner(alignment: Alignment.bottomRight),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 22,
          right: 22,
          bottom: 0,
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (error.isNotEmpty) ...[
                  TextButton(
                    onPressed: busy || lastScan.isEmpty
                        ? null
                        : () => _scanValue(lastScan, retry: true),
                    child: const Text(
                      'إعادة التحقق من البطاقة',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF5D211F).withValues(alpha: 0.90),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            error,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                IgnorePointer(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.42),
                      borderRadius: BorderRadius.circular(JovxRadii.lg),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text(
                          'ضع باركود البطاقة داخل الإطار',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 15,
                              color: jovxGold,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'سيتم التحقق تلقائيًا بعد المسح',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (busy)
          Container(
            color: Colors.black45,
            alignment: Alignment.center,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: JovxColors.evergreen.withValues(alpha: 0.94),
                borderRadius: BorderRadius.circular(JovxRadii.lg),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'جاري التحقق من البطاقة...',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _scannerActionButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.38),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(
              icon,
              color: onTap == null ? Colors.white38 : Colors.white,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileView() {
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const Icon(Icons.credit_card, size: 72),
        const SizedBox(height: 14),
        const Text(
          'أكمل بيانات بطاقتك المسجّلة',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: fullName,
          decoration: const InputDecoration(
            labelText: 'الاسم الكامل',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: phone,
          keyboardType: TextInputType.phone,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'رقم الهاتف',
            border: OutlineInputBorder(),
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: responsibility,
          onChanged: busy
              ? null
              : (v) => setState(() => responsibility = v == true),
          title: const Text('أؤكد مسؤوليتي عن صحة الاسم ورقم الهاتف.'),
        ),
        if (error.isNotEmpty) _error(),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : _prepareProfile,
          child: Text(busy ? 'جارٍ التحقق...' : 'متابعة إلى PIN'),
        ),
      ],
    );
  }

  Widget _createPinView() {
    final relink =
        check?.readyForActivation == true && draft?.existingAccount == true;
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        Icon(relink ? Icons.link : Icons.lock_outline, size: 72),
        const SizedBox(height: 14),
        Text(
          relink ? 'ربط البطاقة بحسابك السابق' : 'أنشئ PIN للبطاقة',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          relink
              ? 'رقم الهاتف مرتبط بحساب موجود. أدخل PIN الحالي لذلك الحساب.'
              : 'PIN مكوّن من 6 أرقام وسيُستخدم للدخول لاحقاً.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: pin,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          decoration: InputDecoration(
            labelText: relink ? 'PIN الحالي' : 'PIN جديد',
            border: const OutlineInputBorder(),
            counterText: '',
          ),
        ),
        if (!relink) ...[
          const SizedBox(height: 12),
          TextField(
            controller: pinConfirm,
            keyboardType: TextInputType.number,
            obscureText: true,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'تأكيد PIN',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ],
        if (error.isNotEmpty) _error(),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: busy ? null : _createPin,
          child: Text(busy ? 'جاري التفعيل...' : 'تأكيد'),
        ),
      ],
    );
  }

  Widget _recoveryView() {
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const Icon(Icons.shield_outlined, size: 72),
        const SizedBox(height: 14),
        const Text(
          'احفظ Recovery Code',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'سيظهر هذا الكود الآن فقط. تحتاجه إذا نسيت PIN. لا ترسله لأي شخص.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 22),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: SelectableText(
              recoveryCode,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: recoveryCode));
            if (!mounted) return;
            showJovxSnack(context, 'تم نسخ Recovery Code.');
          },
          icon: const Icon(Icons.copy),
          label: const Text('نسخ الكود'),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: recoveryConfirmed,
          onChanged: (value) {
            setState(() {
              recoveryConfirmed = value == true;
              error = '';
            });
          },
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('حفظت Recovery Code في مكان آمن.'),
        ),
        if (error.isNotEmpty) _error(),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _finishRecoveryStep,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(
            pendingSession == null
                ? 'حفظته، العودة للدخول'
                : 'حفظته، دخول إلى JOVX',
          ),
        ),
      ],
    );
  }

  Widget _pinView() {
    final name = check?.fullName.trim();
    return ListView(
      padding: const EdgeInsets.all(JovxSpacing.ml),
      children: [
        const Icon(Icons.verified_user_outlined, size: 72),
        const SizedBox(height: 14),
        Text(
          (name != null && name.isNotEmpty) ? 'أهلاً $name' : 'بطاقتك معروفة',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        const Text(
          'البطاقة معروفة. أدخل PIN الخاص بعضويتك لإكمال تسجيل الدخول.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: pin,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 6,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'PIN',
            border: OutlineInputBorder(),
            counterText: '',
          ),
        ),
        if (error.isNotEmpty) _error(),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: busy ? null : _loginWithPin,
          child: Text(busy ? 'جاري الدخول...' : 'دخول'),
        ),
      ],
    );
  }

  Widget _error() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      error,
      textAlign: TextAlign.center,
      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
    ),
  );
}

class _ScanCorner extends StatelessWidget {
  final Alignment alignment;
  const _ScanCorner({required this.alignment});

  @override
  Widget build(BuildContext context) {
    const size = 30.0;
    const thickness = 4.0;
    const color = JovxColors.warmAccent;

    final isLeft = alignment.x < 0;
    final isTop = alignment.y < 0;

    return Align(
      alignment: alignment,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            Positioned(
              top: isTop ? 0 : null,
              bottom: isTop ? null : 0,
              left: 0,
              right: 0,
              child: Container(
                height: thickness,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                ),
              ),
            ),
            Positioned(
              top: 0,
              bottom: 0,
              left: isLeft ? 0 : null,
              right: isLeft ? null : 0,
              child: Container(
                width: thickness,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(JovxRadii.pill),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
