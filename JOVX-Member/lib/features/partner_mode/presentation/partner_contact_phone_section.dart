import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_spacing.dart';
import '../../../core/localization/jovx_partner_contact_phone_strings.dart';
import '../../../core/utils/jovx_member_presentation.dart';
import '../../../core/widgets/jovx_snack.dart';
import 'partner_contact_phone_controller.dart';

/// The partner's contact phone card in the partner profile: the number members
/// open on WhatsApp (not the login number), with edit, save and clear.
///
/// Only the owner sees it: for an employee ([PartnerContactPhoneController.isOwner]
/// false) it is nothing at all. The profile tab is already owner only, this is
/// the second lock. The controller belongs to the caller (it loads it).
class PartnerContactPhoneSection extends StatefulWidget {
  const PartnerContactPhoneSection({super.key, required this.controller});

  final PartnerContactPhoneController controller;

  @override
  State<PartnerContactPhoneSection> createState() => _PartnerContactPhoneSectionState();
}

class _PartnerContactPhoneSectionState extends State<PartnerContactPhoneSection> {
  final _field = TextEditingController();
  bool _editing = false;

  PartnerContactPhoneController get controller => widget.controller;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _startEditing() {
    _field.text = controller.phone ?? '';
    controller.dismissSaveFailure();
    setState(() => _editing = true);
  }

  void _stopEditing() {
    controller.dismissSaveFailure();
    setState(() => _editing = false);
  }

  Future<void> _save() async {
    final stored = await controller.save(_field.text);
    if (!mounted || !stored) return;
    final cleared = !controller.hasPhone;
    setState(() => _editing = false);
    showJovxSnack(
      context,
      cleared ? JovxPartnerContactPhoneStrings.cleared : JovxPartnerContactPhoneStrings.saved,
    );
  }

  Future<void> _clear() async {
    final done = await controller.clear();
    if (!mounted || !done) return;
    setState(() => _editing = false);
    showJovxSnack(context, JovxPartnerContactPhoneStrings.cleared);
  }

  @override
  Widget build(BuildContext context) {
    if (!controller.isOwner) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Card(
        key: const Key('partner-contact-phone'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Row(
                children: [
                  Icon(Icons.chat_outlined, size: 20, color: JovxColors.evergreen),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      JovxPartnerContactPhoneStrings.title,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                JovxPartnerContactPhoneStrings.explanation,
                style: TextStyle(fontSize: 13, color: JovxColors.gray),
              ),
              const SizedBox(height: JovxSpacing.sm),
              ..._body(context),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    if (!controller.loaded) {
      if (controller.loadFailure != null && !controller.loading) {
        return [
          Text(
            _message(controller.loadFailure!, JovxPartnerContactPhoneStrings.loadFailed),
            key: const Key('partner-contact-phone-load-error'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('partner-contact-phone-retry'),
              onPressed: controller.load,
              icon: const Icon(Icons.refresh),
              label: const Text(JovxPartnerContactPhoneStrings.retry),
            ),
          ),
        ];
      }
      return const [
        Padding(
          key: Key('partner-contact-phone-loading'),
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    return _editing ? _editor(context) : _reader();
  }

  List<Widget> _reader() {
    final phone = controller.phone;
    return [
      if (phone != null)
        Text(
          JovxMemberPresentation.phone(phone),
          key: const Key('partner-contact-phone-value'),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.start,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        )
      else ...const [
        Text(
          JovxPartnerContactPhoneStrings.noneTitle,
          key: Key('partner-contact-phone-none'),
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 4),
        Text(
          JovxPartnerContactPhoneStrings.noneHint,
          style: TextStyle(fontSize: 13, color: JovxColors.gray),
        ),
      ],
      const SizedBox(height: JovxSpacing.sm),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: FilledButton.tonalIcon(
          key: const Key('partner-contact-phone-edit'),
          onPressed: _startEditing,
          icon: Icon(phone == null ? Icons.add : Icons.edit_outlined),
          label: Text(phone == null ? JovxPartnerContactPhoneStrings.add : JovxPartnerContactPhoneStrings.edit),
        ),
      ),
    ];
  }

  List<Widget> _editor(BuildContext context) {
    final failure = controller.saveFailure;
    final saving = controller.saving;
    final fieldError = failure == PartnerContactPhoneFailure.invalidPhone
        ? JovxPartnerContactPhoneStrings.invalidPhone
        : null;
    return [
      TextField(
        key: const Key('partner-contact-phone-field'),
        controller: _field,
        enabled: !saving,
        autofocus: true,
        keyboardType: TextInputType.phone,
        textDirection: TextDirection.ltr,
        onChanged: (_) => controller.dismissSaveFailure(),
        decoration: InputDecoration(
          labelText: JovxPartnerContactPhoneStrings.fieldLabel,
          helperText: JovxPartnerContactPhoneStrings.fieldHelper,
          helperMaxLines: 2,
          errorText: fieldError,
          errorMaxLines: 2,
          border: const OutlineInputBorder(),
        ),
      ),
      if (failure != null && fieldError == null) ...[
        const SizedBox(height: 8),
        Text(
          _message(failure, JovxPartnerContactPhoneStrings.saveFailed),
          key: const Key('partner-contact-phone-save-error'),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ],
      const SizedBox(height: JovxSpacing.sm),
      Row(
        children: [
          Expanded(
            child: FilledButton(
              key: const Key('partner-contact-phone-save'),
              onPressed: saving ? null : _save,
              child: saving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text(JovxPartnerContactPhoneStrings.save),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const Key('partner-contact-phone-cancel'),
            onPressed: saving ? null : _stopEditing,
            child: const Text(JovxPartnerContactPhoneStrings.cancel),
          ),
        ],
      ),
      if (controller.hasPhone)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('partner-contact-phone-clear'),
            onPressed: saving ? null : _clear,
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            icon: const Icon(Icons.delete_outline),
            label: const Text(JovxPartnerContactPhoneStrings.clear),
          ),
        ),
    ];
  }

  static String _message(PartnerContactPhoneFailure failure, String fallback) => switch (failure) {
        PartnerContactPhoneFailure.invalidPhone => JovxPartnerContactPhoneStrings.invalidPhone,
        PartnerContactPhoneFailure.forbidden => JovxPartnerContactPhoneStrings.forbidden,
        PartnerContactPhoneFailure.signedOut => JovxPartnerContactPhoneStrings.signedOut,
        PartnerContactPhoneFailure.network => JovxPartnerContactPhoneStrings.network,
        PartnerContactPhoneFailure.other => fallback,
      };
}
