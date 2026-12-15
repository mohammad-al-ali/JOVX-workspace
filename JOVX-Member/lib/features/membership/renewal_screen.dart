import 'package:flutter/material.dart';
import '../../core/widgets/jovx_member_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app/jovx_controller.dart';
import '../../core/localization/jovx_renewal_strings.dart';
import '../../core/network/jovx_api.dart';
import '../../core/utils/jovx_currency.dart';
import '../support/presentation/support_screen.dart';
import 'renewal_models.dart';
import 'renewal_repository.dart';
import 'renewal_whatsapp.dart';
import '../../core/widgets/jovx_dialogs.dart';
import '../../core/design/jovx_spacing.dart';

/// The card holder renews the plan they hold: the request is recorded on the
/// server, then WhatsApp opens to the staff member who renews (owner decisions
/// 2026-12-13). Without a staff number the request button is hidden.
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
  RenewalQuote? data;
  /// The staff number for renewal; null hides the request button.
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
      if (mounted) setState(() { data = results[0] as RenewalQuote; staffPhone = results[1] as String?; });
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = renewalErrorText(e.code));
    } catch (_) {
      if (mounted) setState(() => error = JovxRenewalStrings.loadFailed);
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

  String date(DateTime? raw) {
    final d = raw?.toLocal();
    return d == null ? '—' : '${d.day}/${d.month}/${d.year}';
  }

  String price(int amount, String currency) => '${JovxCurrency.format(amount)} $currency';

  Future<void> submit() async {
    final quote = data;
    if (busy || loading || quote == null || error.isNotEmpty) return;
    setState(() => busy = true);
    final ok = await showJovxConfirm(context, title: JovxRenewalStrings.confirmTitle,
        body: JovxRenewalStrings.confirmBody(JovxRenewalStrings.months(quote.durationMonths),
            price(quote.priceAmount, quote.currency)),
        confirmText: JovxRenewalStrings.confirmSend, cancelText: JovxRenewalStrings.back);
    if (!mounted) return;
    if (ok != true) { setState(() => busy = false); return; }
    try {
      final request = await repository.request(quote);
      if (!mounted) return;
      setState(() { data = quote.withRequest(request); error = ''; });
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
    final quote = data;
    final request = quote?.request;
    final pending = request?.pending == true;
    return Scaffold(
      appBar: JovxMemberBar(title: JovxRenewalStrings.title, actions: [IconButton(
        tooltip: JovxRenewalStrings.refresh, onPressed: busy || loading ? null : () async {
          await load(); await widget.controller.refreshMember();
        }, icon: const Icon(Icons.refresh))]),
      body: loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
        onRefresh: load, child: ListView(padding: const EdgeInsets.all(JovxSpacing.ml),
          physics: const AlwaysScrollableScrollPhysics(), children: [
          if (error.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(JovxSpacing.md), child: Column(children: [
            Text(error), TextButton(onPressed: busy ? null : load, child: const Text(JovxRenewalStrings.retry))]))),
          if (quote != null) ...[
            Card(child: Padding(padding: const EdgeInsets.all(JovxSpacing.ml), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(JovxRenewalStrings.months(quote.durationMonths), style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              Text(JovxRenewalStrings.price(pending
                  ? price(request!.priceAmount, request.currency) : price(quote.priceAmount, quote.currency))),
              Text(JovxRenewalStrings.currentEnd(date(quote.expiresAt))),
              if (!pending) Text(JovxRenewalStrings.previewEnd(date(quote.previewExpiresAt))),
              const SizedBox(height: 12),
              const Text(JovxRenewalStrings.keepsDays),
              const Text(JovxRenewalStrings.noAutomaticCharge),
            ]))),
            if (pending) const ListTile(leading: Icon(Icons.schedule), title: Text(JovxRenewalStrings.pending)),
            if (pending && staffPhone != null) OutlinedButton.icon(
              onPressed: busy ? null : contactOnWhatsApp,
              icon: const Icon(Icons.chat_outlined), label: const Text(JovxRenewalStrings.contactOnWhatsApp)),
            if (request?.status == RenewalRequestStatus.approved) ListTile(leading: const Icon(Icons.check_circle_outline),
              title: const Text(JovxRenewalStrings.approved),
              subtitle: Text(JovxRenewalStrings.approvedEnd(date(request!.newExpiresAt)))),
            if (request?.status == RenewalRequestStatus.rejected) ListTile(
              title: const Text(JovxRenewalStrings.rejected), subtitle: Text(request!.reviewNote)),
            const SizedBox(height: 16),
            if (!pending && quote.canRequest && staffPhone != null) FilledButton.icon(
              onPressed: busy || error.isNotEmpty ? null : submit,
              icon: const Icon(Icons.event_repeat), label: Text(busy ? JovxRenewalStrings.sending
                  : request?.status == RenewalRequestStatus.approved ? JovxRenewalStrings.requestAgain : JovxRenewalStrings.request)),
            if (!quote.canRequest && !pending) const Text(JovxRenewalStrings.unavailable),
          ],
          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportScreen())),
            icon: const Icon(Icons.support_agent), label: const Text(JovxRenewalStrings.support)),
        ])),
    );
  }
}
