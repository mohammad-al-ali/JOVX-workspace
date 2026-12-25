import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_widgets.dart';
import 'partner_registration_strings.dart';

const _strings = PartnerRegistrationStrings();

/// Shown once the partner exists and is active: the sign-in data to hand over.
class PartnerCreatedView extends StatelessWidget {
  const PartnerCreatedView({
    super.key,
    required this.partnerName,
    required this.phone,
    required this.pin,
    required this.onOpenFile,
    required this.onDone,
  });

  final String partnerName;
  final String phone;
  final String pin;
  final VoidCallback onOpenFile;
  final VoidCallback onDone;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: _strings.copyText(phone, pin)));
    if (context.mounted) showAdminSnack(context, _strings.copied);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AdminSpace.md),
      children: [
        const SizedBox(height: AdminSpace.md),
        const _Badge(icon: Icons.check_rounded, color: AdminPalette.success),
        const SizedBox(height: AdminSpace.sm),
        Text(_strings.doneTitle, textAlign: TextAlign.center, style: text.headlineSmall),
        const SizedBox(height: AdminSpace.xxs),
        Text(
          _strings.doneBody(partnerName),
          textAlign: TextAlign.center,
          style: const TextStyle(color: AdminPalette.muted),
        ),
        const SizedBox(height: AdminSpace.lg),
        Card(
          color: AdminPalette.greenSoft,
          child: Padding(
            padding: const EdgeInsets.all(AdminSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_strings.credentialsTitle, style: text.titleMedium),
                const SizedBox(height: AdminSpace.xxs),
                Text(_strings.credentialsNote, style: text.bodySmall),
                const SizedBox(height: AdminSpace.md),
                _Credential(label: _strings.credentialPhone, value: phone),
                const SizedBox(height: AdminSpace.sm),
                _Credential(label: _strings.credentialPin, value: pin, large: true),
                const SizedBox(height: AdminSpace.md),
                OutlinedButton.icon(
                  key: const Key('partner-credentials-copy'),
                  onPressed: () => _copy(context),
                  icon: const Icon(Icons.copy),
                  label: Text(_strings.copy),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AdminSpace.sm),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, size: 18, color: AdminPalette.warning),
            const SizedBox(width: AdminSpace.xs),
            Expanded(child: Text(_strings.credentialsOnce, style: text.bodySmall)),
          ],
        ),
        const SizedBox(height: AdminSpace.lg),
        FilledButton.icon(
          onPressed: onOpenFile,
          icon: const Icon(Icons.badge_outlined),
          label: Text(_strings.openFile),
        ),
        const SizedBox(height: AdminSpace.xs),
        OutlinedButton(onPressed: onDone, child: Text(_strings.done)),
      ],
    );
  }
}

/// Shown when the partner was created but its activation failed: only the
/// activation may be tried again.
class PartnerNotActivatedView extends StatelessWidget {
  const PartnerNotActivatedView({
    super.key,
    required this.partnerName,
    required this.reason,
    required this.busy,
    required this.onRetry,
    required this.onClose,
  });

  final String partnerName;
  final String reason;
  final bool busy;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AdminSpace.md),
      children: [
        const SizedBox(height: AdminSpace.md),
        const _Badge(icon: Icons.priority_high_rounded, color: AdminPalette.warning),
        const SizedBox(height: AdminSpace.sm),
        Text(
          _strings.notActivatedTitle(partnerName),
          textAlign: TextAlign.center,
          style: text.titleLarge,
        ),
        const SizedBox(height: AdminSpace.xs),
        Text(_strings.notActivatedBody(reason), textAlign: TextAlign.center),
        const SizedBox(height: AdminSpace.xs),
        Text(
          _strings.notActivatedLater,
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
        const SizedBox(height: AdminSpace.lg),
        FilledButton.icon(
          onPressed: busy ? null : onRetry,
          icon: busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh),
          label: Text(_strings.retryActivation),
        ),
        const SizedBox(height: AdminSpace.xs),
        OutlinedButton(onPressed: busy ? null : onClose, child: Text(_strings.close)),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 72,
      height: 72,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color.withValues(alpha: .12), shape: BoxShape.circle),
      child: Icon(icon, size: 40, color: color),
    ),
  );
}

class _Credential extends StatelessWidget {
  const _Credential({required this.label, required this.value, this.large = false});

  final String label;
  final String value;
  final bool large;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text(label, style: const TextStyle(color: AdminPalette.muted)),
      const SizedBox(width: AdminSpace.md),
      Expanded(
        child: SelectableText(
          value,
          textAlign: TextAlign.left,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: large ? 24 : 16,
            fontWeight: FontWeight.w900,
            letterSpacing: large ? 4 : 0,
            color: AdminPalette.forest,
          ),
        ),
      ),
    ],
  );
}
