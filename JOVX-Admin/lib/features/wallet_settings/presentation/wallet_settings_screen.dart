import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_numbers.dart';
import '../../../widgets/admin_form_section.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/wallet_settings.dart';
import '../wallet_settings_providers.dart';
import 'wallet_settings_strings.dart';

/// The limits of every partner wallet: the smallest and largest top-up, and
/// the balance below which a wallet is shown as low. The server checks them.
class WalletSettingsScreen extends ConsumerStatefulWidget {
  const WalletSettingsScreen({super.key});

  @override
  ConsumerState<WalletSettingsScreen> createState() => _WalletSettingsScreenState();
}

class _WalletSettingsScreenState extends ConsumerState<WalletSettingsScreen> {
  final formKey = GlobalKey<FormState>();
  final minTopup = TextEditingController();
  final maxTopup = TextEditingController();
  final threshold = TextEditingController();
  bool loaded = false;
  bool saving = false;
  WalletSettingsFailure? loadFailure;

  WalletSettingsRepository get _repository => ref.read(walletSettingsRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    minTopup.dispose();
    maxTopup.dispose();
    threshold.dispose();
    super.dispose();
  }

  void _show(WalletLimits limits) {
    minTopup.text = '${limits.minTopup}';
    maxTopup.text = '${limits.maxTopup}';
    threshold.text = '${limits.lowBalanceThreshold}';
  }

  Future<void> _load() async {
    setState(() => loadFailure = null);
    try {
      final limits = await _repository.load();
      if (!mounted) return;
      setState(() {
        _show(limits);
        loaded = true;
      });
    } on WalletSettingsException catch (error) {
      if (mounted) setState(() => loadFailure = error.reason);
    }
  }

  static int? _number(String text) => int.tryParse(normalizeAdminNumber(text));

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final stored = await _repository.save(
        WalletLimits(
          minTopup: _number(minTopup.text)!,
          maxTopup: _number(maxTopup.text)!,
          lowBalanceThreshold: _number(threshold.text)!,
        ),
      );
      if (!mounted) return;
      setState(() => _show(stored));
      showAdminSnack(context, WalletSettingsStrings.saved);
    } on WalletSettingsException catch (error) {
      if (mounted) showAdminSnack(context, WalletSettingsStrings.failure(error.reason), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _points(
    String key,
    TextEditingController controller, {
    required String label,
    required String helper,
    required FormFieldValidator<String> validator,
  }) => TextFormField(
    key: Key(key),
    controller: controller,
    enabled: !saving,
    inputFormatters: const [AdminDigitsInputFormatter()],
    keyboardType: TextInputType.number,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      suffixText: WalletSettingsStrings.points,
    ),
    validator: validator,
  );

  Widget _body() {
    final failure = loadFailure;
    if (failure != null) {
      return AdminLoadProblem(message: WalletSettingsStrings.failure(failure), onRetry: _load);
    }
    if (!loaded) return const Center(child: CircularProgressIndicator());
    const gap = SizedBox(height: AdminSpace.sm);
    return Form(
      key: formKey,
      // An error left by a save attempt goes as soon as the field is fixed.
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: ListView(
        padding: const EdgeInsets.all(AdminSpace.md),
        children: [
          const Text(WalletSettingsStrings.intro, style: TextStyle(color: AdminPalette.muted)),
          gap,
          AdminFormSection(
            icon: Icons.add_card_outlined,
            title: WalletSettingsStrings.topupSection,
            children: [
              _points(
                'wallet-min-topup',
                minTopup,
                label: WalletSettingsStrings.minTopup,
                helper: WalletSettingsStrings.minTopupHelper,
                validator: (text) =>
                    (_number(text ?? '') ?? 0) < 1 ? WalletSettingsStrings.minRequired : null,
              ),
              gap,
              _points(
                'wallet-max-topup',
                maxTopup,
                label: WalletSettingsStrings.maxTopup,
                helper: WalletSettingsStrings.maxTopupHelper,
                validator: (text) {
                  final max = _number(text ?? '');
                  if (max == null || max < 1) return WalletSettingsStrings.minRequired;
                  final min = _number(minTopup.text);
                  return min != null && max < min ? WalletSettingsStrings.maxBelowMin : null;
                },
              ),
            ],
          ),
          gap,
          AdminFormSection(
            icon: Icons.notifications_active_outlined,
            title: WalletSettingsStrings.lowSection,
            children: [
              _points(
                'wallet-low-threshold',
                threshold,
                label: WalletSettingsStrings.threshold,
                helper: WalletSettingsStrings.thresholdHelper,
                validator: (text) =>
                    _number(text ?? '') == null ? WalletSettingsStrings.thresholdRequired : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(WalletSettingsStrings.title)),
    body: _body(),
    bottomNavigationBar: !loaded
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AdminSpace.md, AdminSpace.xs, AdminSpace.md, AdminSpace.md),
              child: FilledButton(
                key: const Key('wallet-settings-save'),
                onPressed: saving ? null : _save,
                child: Text(saving ? WalletSettingsStrings.saving : WalletSettingsStrings.save),
              ),
            ),
          ),
  );
}
