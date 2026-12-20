import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../../../widgets/admin_widgets.dart';
import '../../renewal_contact/domain/renewal_contact.dart';
import '../../renewal_contact/presentation/renewal_contact_controller.dart';
import '../data/api_wallet_topup_contact_repository.dart';
import 'wallet_topup_contact_strings.dart';

final walletTopupContactRepositoryProvider = Provider<RenewalContactRepository>(
  (ref) => ApiWalletTopupContactRepository(ref.watch(jovxApiProvider)),
);

/// Sets the WhatsApp number partners are sent to after asking for a wallet top-up.
class WalletTopupContactScreen extends ConsumerStatefulWidget {
  const WalletTopupContactScreen({super.key});

  @override
  ConsumerState<WalletTopupContactScreen> createState() => _WalletTopupContactScreenState();
}

class _WalletTopupContactScreenState extends ConsumerState<WalletTopupContactScreen> {
  late final RenewalContactController controller =
      RenewalContactController(ref.read(walletTopupContactRepositoryProvider));
  final field = TextEditingController();

  @override
  void initState() {
    super.initState();
    controller.load().then((_) {
      if (mounted) field.text = controller.phone ?? '';
    });
  }

  @override
  void dispose() {
    controller.dispose();
    field.dispose();
    super.dispose();
  }

  void _report(RenewalContactFailure? failure, String done) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    if (failure == null) {
      field.text = controller.phone ?? '';
      showAdminSnack(context, done);
    } else {
      showAdminSnack(context, WalletTopupContactStrings.failure(failure), error: true);
    }
  }

  Future<void> _save() async {
    if (field.text.trim().isEmpty) return _clear();
    _report(await controller.save(field.text), WalletTopupContactStrings.saved);
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(WalletTopupContactStrings.clearTitle),
        content: const Text(WalletTopupContactStrings.clearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(WalletTopupContactStrings.cancel),
          ),
          FilledButton(
            key: const Key('wallet-topup-contact-clear-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(WalletTopupContactStrings.clear),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _report(await controller.clear(), WalletTopupContactStrings.cleared);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(WalletTopupContactStrings.title)),
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            if (controller.loading) return const Center(child: CircularProgressIndicator());
            if (controller.failed) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text(WalletTopupContactStrings.loadFailed),
                  TextButton(
                    onPressed: () => controller.load().then((_) {
                      if (mounted) field.text = controller.phone ?? '';
                    }),
                    child: const Text(WalletTopupContactStrings.retry),
                  ),
                ]),
              );
            }
            final phone = controller.phone;
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Text(WalletTopupContactStrings.explanation),
              const SizedBox(height: 16),
              Text(
                phone == null ? WalletTopupContactStrings.none : '${WalletTopupContactStrings.current}: $phone',
                key: const Key('wallet-topup-contact-current'),
                textDirection: phone == null ? null : TextDirection.ltr,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('wallet-topup-contact-field'),
                controller: field,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                enabled: !controller.busy,
                decoration: const InputDecoration(
                  labelText: WalletTopupContactStrings.field,
                  hintText: WalletTopupContactStrings.hint,
                ),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('wallet-topup-contact-save'),
                onPressed: controller.busy ? null : _save,
                child: const Text(WalletTopupContactStrings.save),
              ),
              if (phone != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('wallet-topup-contact-clear'),
                  onPressed: controller.busy ? null : _clear,
                  child: const Text(WalletTopupContactStrings.clear),
                ),
              ],
            ]);
          },
        ),
      );
}
