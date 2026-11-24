import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/design/jovx_colors.dart';

import '../../../core/network/jovx_api.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/presentation/pin_recovery_screen.dart';
import 'legal_document_screen.dart';
import 'account_deletion_screen.dart';
import '../../../core/design/jovx_spacing.dart';

class AccountSecurityScreen extends StatefulWidget {
  final String identifier;

  const AccountSecurityScreen({
    super.key,
    this.identifier = '',
  });

  @override
  State<AccountSecurityScreen> createState() =>
      _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  final AuthRepository repository = AuthRepository();

  bool busy = false;
  String error = '';

  Future<void> rotateRecovery() async {
    final currentPin = await showDialog<String>(
      context: context,
      builder: (_) => const _CurrentPinDialog(),
    );

    if (!mounted || currentPin == null) return;

    if (!RegExp(r'^\d{6}$').hasMatch(currentPin)) {
      setState(() {
        error = 'رمز PIN الحالي يجب أن يكون 6 أرقام.';
      });
      return;
    }

    setState(() {
      busy = true;
      error = '';
    });

    try {
      final result = await repository.rotateRecoveryCode(
        currentPin: currentPin,
      );

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _RecoveryCodeDialog(
          code: result.recoveryCode,
        ),
      );
    } on JovxApiException catch (e) {
      if (!mounted) return;
      setState(() {
        error = pinRecoveryErrorText(e);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        error = 'تعذر إنشاء رمز استرداد جديد.';
      });
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Future<void> _openLegal(String type) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LegalDocumentScreen(privacy: type == 'privacy'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: AppBar(
        title: const Text('الأمان والخصوصية'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.key_outlined),
              title: const Text('إنشاء رمز استرداد جديد'),
              subtitle: const Text(
                'أنشئ رمزًا جديدًا بعد التحقق من رمز PIN الحالي.',
              ),
              trailing: busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_left),
              onTap: busy ? null : rotateRecovery,
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lock_reset),
              title: const Text('إعادة تعيين رمز PIN'),
              subtitle: const Text(
                'استخدم رمز الاسترداد إذا نسيت رمز PIN.',
              ),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PinRecoveryScreen(
                    initialIdentifier: widget.identifier,
                  ),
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
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.policy_outlined),
                  title: const Text('سياسة الخصوصية'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _openLegal('privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('الشروط والأحكام'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => _openLegal('terms'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    'حذف الحساب والبيانات',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AccountDeletionScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(JovxSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.security_outlined),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'لا تشارك رمز PIN أو رمز الاسترداد مع أي شخص. فريق JOVX لن يطلب منك هذه الرموز عبر الرسائل أو المكالمات.',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentPinDialog extends StatefulWidget {
  const _CurrentPinDialog();

  @override
  State<_CurrentPinDialog> createState() => _CurrentPinDialogState();
}

class _CurrentPinDialogState extends State<_CurrentPinDialog> {
  final TextEditingController controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void submit() {
    Navigator.of(context).pop(controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('إنشاء رمز استرداد جديد'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'سيصبح رمز الاسترداد القديم غير صالح فور نجاح العملية.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            obscureText: true,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            maxLength: 6,
            autofocus: true,
            onSubmitted: (_) => submit(),
            decoration: const InputDecoration(
              labelText: 'رمز PIN الحالي',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: submit,
          child: const Text('متابعة'),
        ),
      ],
    );
  }
}

class _RecoveryCodeDialog extends StatefulWidget {
  final String code;

  const _RecoveryCodeDialog({
    required this.code,
  });

  @override
  State<_RecoveryCodeDialog> createState() =>
      _RecoveryCodeDialogState();
}

class _RecoveryCodeDialogState extends State<_RecoveryCodeDialog> {
  bool saved = false;
  bool copied = false;

  Future<void> copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() {
      copied = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        title: const Text('رمز الاسترداد الجديد'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'أصبح الرمز القديم غير صالح. احفظ الرمز الجديد الآن.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            SelectableText(
              widget.code,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: copyCode,
              icon: Icon(copied ? Icons.check : Icons.copy),
              label: Text(copied ? 'تم النسخ' : 'نسخ الرمز'),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: saved,
              onChanged: (value) {
                setState(() => saved = value == true);
              },
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('حفظت الرمز في مكان آمن.'),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: saved ? () => Navigator.of(context).pop() : null,
            child: const Text('تم الحفظ'),
          ),
        ],
      ),
    );
  }
}

