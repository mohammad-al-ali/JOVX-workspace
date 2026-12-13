import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app/jovx_controller.dart';
import '../../core/localization/jovx_renewal_strings.dart';
import '../../core/network/jovx_api.dart';
import '../../core/utils/jovx_currency.dart';
import '../support/presentation/support_screen.dart';
import 'renewal_repository.dart';
import 'renewal_whatsapp.dart';
import '../../core/widgets/jovx_dialogs.dart';
import '../../core/design/jovx_spacing.dart';

class RenewalScreen extends StatefulWidget {
  final JovxController controller;
  final RenewalRepository? repository;
  /// Opens the WhatsApp link; true when it opened. Tests pass their own.
  final Future<bool> Function(Uri link)? openWhatsApp;
  const RenewalScreen({super.key, required this.controller, this.repository, this.openWhatsApp});
  @override
  State<RenewalScreen> createState() => _RenewalScreenState();
}
class _RenewalScreenState extends State<RenewalScreen> {
  late final RenewalRepository repository = widget.repository ?? RenewalRepository();
  Map<String, dynamic>? data;
  /// The staff number for renewal; null hides the request button (owner decision 2026-12-13).
  String? staffPhone;
  bool loading = true;
  bool busy = false;
  String error = '';
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    if (busy) return;
    setState(() { loading = true; error = ''; });
    try {
      final results = await Future.wait<Object?>([repository.status(), _contact()]);
      if (mounted) setState(() { data = results[0] as Map<String, dynamic>; staffPhone = results[1] as String?; });
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = renewalErrorText(e.code));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تحميل تفاصيل التجديد. حاول التحديث.');
    } finally { if (mounted) setState(() => loading = false); }
  }
  /// A failure to read the number hides the button like a missing number.
  Future<String?> _contact() async {
    try { return await repository.renewalContact(); } catch (_) { return null; }
  }
  /// Opens WhatsApp to the staff member with the member's details typed in.
  Future<void> contactOnWhatsApp() async {
    final phone = staffPhone;
    if (phone == null) return;
    final link = RenewalWhatsAppMessage.link(phone, widget.controller.member);
    var opened = false;
    if (link != null) {
      try {
        opened = await (widget.openWhatsApp ?? (uri) => launchUrl(uri, mode: LaunchMode.externalApplication))(link);
      } catch (_) {}
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(JovxRenewalStrings.whatsAppUnavailable(phone))));
    }
  }
  String date(dynamic raw) {
    final d = DateTime.tryParse('$raw')?.toLocal();
    return d == null ? '—' : '${d.day}/${d.month}/${d.year}';
  }
  Future<void> submit() async {
    if (busy || loading || data == null || error.isNotEmpty) return;
    final quote = Map<String, dynamic>.from(data!);
    setState(() => busy = true);
    final ok = await showJovxConfirm(context, title: 'طلب تجديد العضوية؟', body: 'ستة أشهر مقابل ${JovxCurrency.formatSyp((quote['price_syp'] as num?)?.toInt() ?? 0)} ل.س.\nيبدأ التجديد بعد اعتماد الإدارة والتحصيل، مع حفظ الأيام المتبقية.', confirmText: 'إرسال الطلب', cancelText: 'رجوع');
    if (!mounted) return;
    if (ok != true) { setState(() => busy = false); return; }
    try {
      final result = await repository.request(quote);
      if (!mounted) return;
      setState(() { data = {...quote, 'request': result['request']}; error = ''; });
      // Only a recorded request continues to WhatsApp.
      await contactOnWhatsApp();
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = renewalErrorText(e.code));
    } catch (_) {
      if (mounted) setState(() => error = renewalErrorText('unknown'));
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final quote = data ?? const <String, dynamic>{};
    final request = Map<String, dynamic>.from(quote['request'] as Map? ?? const {});
    final status = request['status'];
    final pending = status == 'pending';
    return Scaffold(
      appBar: AppBar(title: const Text('تجديد العضوية'), actions: [IconButton(
        tooltip: 'تحديث', onPressed: busy || loading ? null : () async {
          await load(); await widget.controller.refreshMember();
        }, icon: const Icon(Icons.refresh))]),
      body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
        onRefresh: load, child: ListView(padding: const EdgeInsets.all(JovxSpacing.ml),
          physics: const AlwaysScrollableScrollPhysics(), children: [
          if (error.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(JovxSpacing.md), child: Column(children: [
            Text(error), TextButton(onPressed: busy ? null : load, child: const Text('إعادة المحاولة'))]))),
          if (data != null) ...[
            Card(child: Padding(padding: const EdgeInsets.all(JovxSpacing.ml), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ستة أشهر إضافية', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text('قيمة التجديد: ${JovxCurrency.formatSyp(((pending ? request['price_syp'] : quote['price_syp']) as num?)?.toInt() ?? 0)} ل.س'),
              Text('الانتهاء الحالي: ${date(quote['expires_at'])}'),
              if (!pending) Text('الانتهاء المتوقع عند الاعتماد اليوم: ${date(quote['preview_expires_at'])}'),
              const SizedBox(height: 12),
              const Text('تُحفظ أيامك المتبقية ورقم عضويتك. إذا انتهت العضوية تبدأ المدة من اعتماد التجديد.'),
              const Text('إرسال الطلب لا يمدد العضوية ولا يخصم مبلغًا تلقائيًا.'),
            ]))),
            if (pending) const ListTile(leading: Icon(Icons.schedule), title: Text('طلبك بانتظار التحصيل واعتماد الإدارة')),
            if (pending && staffPhone != null) OutlinedButton.icon(
              onPressed: busy ? null : contactOnWhatsApp,
              icon: const Icon(Icons.chat_outlined), label: const Text(JovxRenewalStrings.contactOnWhatsApp)),
            if (status == 'approved') ListTile(leading: const Icon(Icons.check_circle_outline),
              title: const Text('تم اعتماد التجديد'), subtitle: Text('الانتهاء المعتمد: ${date(request['new_expires_at'])}')),
            if (status == 'rejected') ListTile(title: const Text('لم يُعتمد طلب التجديد'), subtitle: Text('${request['review_note'] ?? ''}')),
            const SizedBox(height: 16),
            if (!pending && quote['can_request'] == true && staffPhone != null) FilledButton.icon(
              onPressed: busy || error.isNotEmpty ? null : submit,
              icon: const Icon(Icons.event_repeat), label: Text(busy ? 'جارٍ الإرسال…' : status == 'approved' ? 'طلب تجديد جديد' : 'طلب تجديد العضوية')),
            if (quote['can_request'] != true && !pending) const Text('التجديد غير متاح لهذه العضوية حاليًا. تواصل مع خدمة العملاء.'),
          ],
          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
            icon: const Icon(Icons.support_agent), label: const Text('التواصل مع خدمة العملاء')),
        ])),
    );
  }
}
