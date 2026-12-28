import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../cards/card_scan.dart';
import '../domain/membership_sale.dart';
import '../membership_sale_providers.dart';
import 'membership_sale_controller.dart';
import 'membership_sale_result_view.dart';
import 'membership_sale_strings.dart';

/// Sells a membership with a printed card: the seller types the member, scans
/// the card and may type the recovery code printed with it. Pops `true` after
/// a recorded sale.
class MembershipSaleScreen extends ConsumerStatefulWidget {
  const MembershipSaleScreen({super.key, this.scanCard = scanCardCode});

  /// Opens the camera and returns what it read; tests pass their own.
  final Future<String?> Function(BuildContext context) scanCard;

  @override
  ConsumerState<MembershipSaleScreen> createState() =>
      _MembershipSaleScreenState();
}

class _MembershipSaleScreenState extends ConsumerState<MembershipSaleScreen> {
  static const _strings = MembershipSaleStrings();

  late final MembershipSaleController controller = MembershipSaleController(
    ref.read(membershipSaleRepositoryProvider),
  )..loadPlans();

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _cardCode = TextEditingController();
  final _recoveryCode = TextEditingController();
  String? _planId;
  bool _scanning = false;
  bool _sentRecoveryCode = false;

  /// The chosen plan; the first one until another is picked.
  String? get _selectedPlanId =>
      _planId ?? (controller.plans.isEmpty ? null : controller.plans.first.id);

  @override
  void dispose() {
    // Nothing typed outlives the form, the recovery code least of all.
    _recoveryCode.clear();
    for (final field in [_name, _phone, _cardCode, _recoveryCode]) {
      field.dispose();
    }
    controller.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    if (_scanning || controller.busy) return;
    _scanning = true;
    FocusScope.of(context).unfocus();
    final value = await widget.scanCard(context);
    _scanning = false;
    if (mounted && value != null && value.trim().isNotEmpty) {
      _cardCode.text = value.trim();
    }
  }

  Future<void> _submit() async {
    if (controller.busy || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    _sentRecoveryCode = _recoveryCode.text.trim().isNotEmpty;
    final sold = await controller.submit(
      MembershipSale(
        name: _name.text,
        phone: _phone.text,
        cardCode: _cardCode.text,
        recoveryCode: _recoveryCode.text,
        planId: _selectedPlanId!,
      ),
    );
    if (sold) _recoveryCode.clear();
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? _strings.required : null;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_strings.title)),
    body: ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final sold = controller.sold;
        if (sold != null) {
          return MembershipSaleResultView(
            sold: sold,
            sentRecoveryCode: _sentRecoveryCode,
            onDone: () => Navigator.of(context).pop(true),
          );
        }
        return _buildForm();
      },
    ),
  );

  Widget _buildForm() {
    final busy = controller.busy;
    final failure = controller.failure;
    return Form(
      key: _form,
      // An error left by a save attempt goes as soon as the field is fixed.
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            key: const Key('sale-name'),
            controller: _name,
            enabled: !busy,
            textInputAction: TextInputAction.next,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
            decoration: InputDecoration(labelText: _strings.name),
            validator: _required,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('sale-phone'),
            controller: _phone,
            enabled: !busy,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.done,
            inputFormatters: [LengthLimitingTextInputFormatter(64)],
            decoration: InputDecoration(
              labelText: _strings.phone,
              helperText: _strings.phoneHelp,
            ),
            validator: _required,
          ),
          const SizedBox(height: 12),
          // Never typed: touching the field opens the camera.
          TextFormField(
            key: const Key('sale-card-code'),
            controller: _cardCode,
            enabled: !busy,
            readOnly: true,
            showCursor: false,
            enableInteractiveSelection: false,
            textDirection: TextDirection.ltr,
            onTap: _scan,
            decoration: InputDecoration(
              labelText: _strings.cardCode,
              suffixIcon: IconButton(
                key: const Key('sale-scan-card'),
                tooltip: _strings.scanCard,
                onPressed: busy ? null : _scan,
                icon: const Icon(Icons.qr_code_scanner),
              ),
            ),
            validator: (value) =>
                _required(value) == null ? null : _strings.scanRequired,
          ),
          const SizedBox(height: 12),
          _planField(busy),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('sale-recovery-code'),
            controller: _recoveryCode,
            enabled: !busy,
            textDirection: TextDirection.ltr,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            keyboardType: TextInputType.visiblePassword,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [LengthLimitingTextInputFormatter(64)],
            decoration: InputDecoration(
              labelText: _strings.recoveryCode,
              hintText: _strings.recoveryCodeHint,
              hintTextDirection: TextDirection.ltr,
              helperText: _strings.recoveryCodeHelp,
              helperMaxLines: 3,
            ),
            validator: (value) =>
                _required(value) != null || looksLikeRecoveryCode(value!)
                ? null
                : _strings.recoveryCodeShape,
          ),
          if (failure != null) ...[
            const SizedBox(height: 16),
            Text(
              _strings.failure(failure),
              key: const Key('sale-error'),
              style: const TextStyle(color: AdminPalette.danger),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('sale-submit'),
            onPressed: busy || controller.plans.isEmpty ? null : _submit,
            child: busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_strings.submit),
          ),
        ],
      ),
    );
  }

  Widget _planField(bool busy) {
    if (controller.loadingPlans) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final plansFailure = controller.plansFailure;
    if (plansFailure != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              _strings.plansFailure(plansFailure),
              key: const Key('sale-plans-error'),
              style: const TextStyle(color: AdminPalette.danger),
            ),
          ),
          TextButton(
            onPressed: controller.loadPlans,
            child: Text(_strings.retry),
          ),
        ],
      );
    }
    if (controller.plans.isEmpty) {
      return Text(_strings.noPlans, key: const Key('sale-no-plans'));
    }
    return DropdownButtonFormField<String>(
      key: const Key('sale-plan'),
      initialValue: _selectedPlanId,
      isExpanded: true,
      decoration: InputDecoration(labelText: _strings.plan),
      items: [
        for (final plan in controller.plans)
          DropdownMenuItem(
            value: plan.id,
            child: Text(
              _strings.planLabel(plan),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: busy ? null : (value) => setState(() => _planId = value),
    );
  }
}
