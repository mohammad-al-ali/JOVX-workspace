import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_providers.dart';
import '../../../widgets/admin_widgets.dart';
import '../data/api_renewal_contact_repository.dart';
import '../domain/renewal_contact.dart';
import 'renewal_contact_controller.dart';
import 'renewal_contact_strings.dart';

final renewalContactRepositoryProvider = Provider<RenewalContactRepository>(
  (ref) => ApiRenewalContactRepository(ref.watch(jovxApiProvider)),
);

/// SUPER_ADMIN sets the WhatsApp number members contact to renew.
class RenewalContactScreen extends ConsumerStatefulWidget {
  const RenewalContactScreen({super.key});

  @override
  ConsumerState<RenewalContactScreen> createState() => _RenewalContactScreenState();
}

class _RenewalContactScreenState extends ConsumerState<RenewalContactScreen> {
  late final RenewalContactController controller =
      RenewalContactController(ref.read(renewalContactRepositoryProvider));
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
      showAdminSnack(context, RenewalContactStrings.failure(failure), error: true);
    }
  }

  Future<void> _save() async {
    if (field.text.trim().isEmpty) return _clear();
    _report(await controller.save(field.text), RenewalContactStrings.saved);
  }

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(RenewalContactStrings.clearTitle),
        content: const Text(RenewalContactStrings.clearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(RenewalContactStrings.cancel),
          ),
          FilledButton(
            key: const Key('renewal-contact-clear-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(RenewalContactStrings.clear),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _report(await controller.clear(), RenewalContactStrings.cleared);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(RenewalContactStrings.title)),
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            if (controller.loading) return const Center(child: CircularProgressIndicator());
            if (controller.failed) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text(RenewalContactStrings.loadFailed),
                  TextButton(
                    onPressed: () => controller.load().then((_) {
                      if (mounted) field.text = controller.phone ?? '';
                    }),
                    child: const Text(RenewalContactStrings.retry),
                  ),
                ]),
              );
            }
            final phone = controller.phone;
            return ListView(padding: const EdgeInsets.all(16), children: [
              const Text(RenewalContactStrings.explanation),
              const SizedBox(height: 16),
              Text(
                phone == null ? RenewalContactStrings.none : '${RenewalContactStrings.current}: $phone',
                key: const Key('renewal-contact-current'),
                textDirection: phone == null ? null : TextDirection.ltr,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('renewal-contact-field'),
                controller: field,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                enabled: !controller.busy,
                decoration: const InputDecoration(
                  labelText: RenewalContactStrings.field,
                  hintText: RenewalContactStrings.hint,
                ),
                onSubmitted: (_) => _save(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('renewal-contact-save'),
                onPressed: controller.busy ? null : _save,
                child: const Text(RenewalContactStrings.save),
              ),
              if (phone != null) ...[
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('renewal-contact-clear'),
                  onPressed: controller.busy ? null : _clear,
                  child: const Text(RenewalContactStrings.clear),
                ),
              ],
            ]);
          },
        ),
      );
}
