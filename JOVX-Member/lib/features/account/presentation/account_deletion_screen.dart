import 'package:flutter/material.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import 'legal_document_screen.dart';

import '../../../core/network/jovx_api.dart';
import '../data/account_repository.dart';
import '../domain/account_models.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/utils/jovx_digits_input.dart';

class AccountDeletionScreen extends StatefulWidget {
  const AccountDeletionScreen({super.key});

  @override
  State<AccountDeletionScreen> createState() =>
      _AccountDeletionScreenState();
}

class _AccountDeletionScreenState
    extends State<AccountDeletionScreen> {
  final AccountRepository repository = AccountRepository();
  final TextEditingController pinController =
      TextEditingController();

  AccountDeletionRequest? request;
  bool loading = true;
  bool busy = false;
  bool understood = false;
  String error = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    pinController.dispose();
    super.dispose();
  }

  Future<void> load() async {
    loading = true;
    error = '';
    if (mounted) setState(() {});

    try {
      request = await repository.deletionStatus();
    } on JovxApiException catch (e) {
      error = accountErrorText(e);
    } catch (_) {
      error = 'تعذر تحميل حالة طلب الحذف.';
    } finally {
      loading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> submit() async {
    if (busy) return;

    final pin = pinController.text.trim();
    if (!understood || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() {
        error = 'أدخل رمز PIN من 6 أرقام وفعّل مربع التأكيد.';
      });
      return;
    }

    final approved = await showJovxConfirm(context, title: 'إرسال طلب حذف الحساب؟', body: 'هذا يرسل طلب حذف للإدارة. لن يتم الحذف النهائي فوراً، ويمكن إلغاء الطلب ما دام بحالة «قيد الانتظار».', confirmText: 'إرسال الطلب', cancelText: 'رجوع', icon: Icons.person_remove_outlined, destructive: true);

    if (approved != true) return;

    busy = true;
    error = '';
    setState(() {});

    try {
      request = await repository.requestDeletion(currentPin: pin);
      understood = false;
    } on JovxApiException catch (e) {
      error = accountErrorText(e);
    } catch (_) {
      error = 'تعذر إنشاء طلب الحذف.';
    } finally {
      // The PIN never stays on screen after an attempt.
      if (mounted) pinController.clear();
      busy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> cancel() async {
    if (busy) return;

    final approved = await showJovxConfirm(context, title: 'إلغاء طلب الحذف؟', body: 'سيبقى حسابك فعالاً ولن يتم حذف البيانات بسبب هذا الطلب.', confirmText: 'إلغاء الطلب', cancelText: 'رجوع');

    if (approved != true) return;

    busy = true;
    error = '';
    setState(() {});

    try {
      await repository.cancelDeletion();
      request = null;
    } on JovxApiException catch (e) {
      error = accountErrorText(e);
    } catch (_) {
      error = 'تعذر إلغاء طلب الحذف.';
    } finally {
      busy = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: JovxMemberBar(
        title: 'حذف الحساب والبيانات',
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: busy ? null : load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
              children: [
                if (error.isNotEmpty) ...[
                  _errorCard(),
                  const SizedBox(height: 12),
                ],
                _warningCard(context),
                const SizedBox(height: 12),
                _retentionCard(context),
                const SizedBox(height: 14),
                if (request != null)
                  _requestCard(context, request!)
                else
                  _requestForm(context),
              ],
            ),
    );
  }

  Widget _warningCard(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: errorColor,
              size: 30,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'هذا إجراء حساس',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'بعد تنفيذ الحذف النهائي تُزال بيانات الحساب الشخصية والجلسات والبطاقات والصورة ورسائل الدعم والبيانات الشخصية المرتبطة بالخدمة.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _retentionCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'ما الذي قد يبقى؟',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'قد تبقى سجلات مالية أو أمنية محدودة بعد نزع الهوية عندما تكون لازمة للتدقيق، تسوية المعاملات أو مكافحة الاحتيال.',
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _openPrivacy(context),
              icon: const Icon(Icons.policy_outlined),
              label: const Text('قراءة سياسة الخصوصية'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestCard(
    BuildContext context,
    AccountDeletionRequest item,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      Theme.of(context).colorScheme.primaryContainer,
                  child: const Icon(Icons.receipt_long_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _statusTitle(item.status),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _detailRow(
              'رقم الطلب',
              item.requestRef.isEmpty ? '—' : item.requestRef,
              ltr: true,
            ),
            _detailRow(
              'تاريخ الطلب',
              _dateTime(item.requestedAt),
            ),
            _detailRow(
              'الحالة',
              _statusLabel(item.status),
            ),
            if (item.isFailed && item.errorCode.isNotEmpty)
              _detailRow(
                'رمز الخطأ',
                item.errorCode,
                ltr: true,
              ),
            const SizedBox(height: 12),
            if (item.isPending)
              OutlinedButton.icon(
                onPressed: busy ? null : cancel,
                icon: const Icon(Icons.undo),
                label: const Text('إلغاء طلب الحذف'),
              ),
            if (item.isProcessing)
              const Text(
                'بدأت الإدارة معالجة الطلب، لذلك لم يعد قابلاً للإلغاء من التطبيق.',
                textAlign: TextAlign.center,
              ),
            if (item.isFailed)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        request = null;
                        error = '';
                        setState(() {});
                      },
                icon: const Icon(Icons.refresh),
                label: const Text('إنشاء طلب جديد'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _requestForm(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'طلب حذف الحساب',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: understood,
              onChanged: busy
                  ? null
                  : (value) {
                      setState(() {
                        understood = value == true;
                      });
                    },
              title: const Text(
                'أفهم أنني أطلب حذف حسابي والبيانات المرتبطة به.',
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('deletion-pin'),
              controller: pinController,
              enabled: !busy,
              maxLength: 6,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [const JovxDigitsInputFormatter()],
              enableSuggestions: false,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'رمز PIN الحالي',
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor:
                    Theme.of(context).colorScheme.error,
                foregroundColor:
                    Theme.of(context).colorScheme.onError,
              ),
              onPressed: busy ? null : submit,
              icon: busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.delete_forever_outlined),
              label: const Text('إرسال طلب الحذف'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.error_outline),
            const SizedBox(width: 10),
            Expanded(child: Text(error)),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    String label,
    String value, {
    bool ltr = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textDirection:
                  ltr ? TextDirection.ltr : TextDirection.rtl,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPrivacy(BuildContext context) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const LegalDocumentScreen(privacy: true),
    ));
  }

}

String _statusTitle(String status) {
  switch (status) {
    case 'pending':
      return 'طلب الحذف مسجل';
    case 'processing':
      return 'جاري معالجة طلب الحذف';
    case 'failed':
      return 'تعذرت معالجة الطلب';
    default:
      return 'طلب حذف الحساب';
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'pending':
      return 'قيد الانتظار';
    case 'processing':
      return 'قيد المعالجة';
    case 'failed':
      return 'فشل';
    case 'completed':
      return 'مكتمل';
    case 'cancelled':
      return 'ملغى';
    default:
      return status.isEmpty ? '—' : status;
  }
}

String _dateTime(DateTime? date) {
  if (date == null) return '—';
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$day/$month/${date.year} $hour:$minute';
}

