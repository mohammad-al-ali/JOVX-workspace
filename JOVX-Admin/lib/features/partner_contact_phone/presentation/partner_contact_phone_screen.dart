import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../widgets/admin_widgets.dart';
import '../domain/partner_contact_phone.dart';
import '../partner_contact_phone_providers.dart';
import 'partner_contact_phone_controller.dart';
import 'partner_contact_phone_strings.dart';

/// Where an administrator sets, changes or clears the number customers use to
/// reach a partner on WhatsApp.
class PartnerContactPhoneScreen extends ConsumerStatefulWidget {
  final String partnerId;
  final String partnerName;

  /// Called with the stored number (null when cleared) after every save.
  final ValueChanged<String?>? onSaved;

  const PartnerContactPhoneScreen({
    super.key,
    required this.partnerId,
    required this.partnerName,
    this.onSaved,
  });

  @override
  ConsumerState<PartnerContactPhoneScreen> createState() => _PartnerContactPhoneScreenState();
}

class _PartnerContactPhoneScreenState extends ConsumerState<PartnerContactPhoneScreen> {
  late final PartnerContactPhoneController controller;
  final field = TextEditingController();
  String? fieldError;

  @override
  void initState() {
    super.initState();
    controller = PartnerContactPhoneController(
      ref.read(partnerContactPhoneRepositoryProvider),
      widget.partnerId,
    );
    _load();
  }

  Future<void> _load() async {
    await controller.load();
    if (mounted && controller.loadFailure == null) field.text = controller.phone ?? '';
  }

  @override
  void dispose() {
    controller.dispose();
    field.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => fieldError = null);
    final failure = await controller.save(field.text);
    if (!mounted) return;
    if (failure == PartnerContactPhoneFailure.invalidPhone) {
      setState(() => fieldError = PartnerContactPhoneStrings.invalidPhone);
      return;
    }
    if (failure != null) {
      showAdminSnack(context, PartnerContactPhoneStrings.saveFailure(failure), error: true);
      return;
    }
    // Show what the server stored (normalised), not what was typed.
    field.text = controller.phone ?? '';
    widget.onSaved?.call(controller.phone);
    showAdminSnack(
      context,
      controller.phone == null ? PartnerContactPhoneStrings.cleared : PartnerContactPhoneStrings.saved,
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(PartnerContactPhoneStrings.title)),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading) return const Center(child: CircularProgressIndicator());
        final failure = controller.loadFailure;
        if (failure != null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(PartnerContactPhoneStrings.loadFailure(failure), textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _load, child: const Text(PartnerContactPhoneStrings.retry)),
                ],
              ),
            ),
          );
        }
        final saving = controller.saving;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.partnerName,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: field,
              enabled: !saving,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              onChanged: (_) {
                if (fieldError != null) setState(() => fieldError = null);
              },
              decoration: InputDecoration(
                labelText: PartnerContactPhoneStrings.label,
                helperText: PartnerContactPhoneStrings.helper,
                helperMaxLines: 3,
                errorText: fieldError,
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: saving ? null : _save,
              icon: saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save_outlined),
              label: Text(saving ? PartnerContactPhoneStrings.saving : PartnerContactPhoneStrings.save),
            ),
          ],
        );
      },
    ),
  );
}
