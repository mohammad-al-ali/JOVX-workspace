import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../domain/partner_registration.dart';
import 'partner_create_fields.dart';
import 'partner_create_form.dart';
import 'partner_create_result.dart';
import 'partner_registration_controller.dart';
import 'partner_registration_strings.dart';

const _strings = PartnerRegistrationStrings();

/// What the add-partner page hands back when a partner now exists.
class PartnerCreateOutcome {
  const PartnerCreateOutcome({this.partnerId, this.name = '', this.openFile = false});

  /// Null while the partner still waits for its activation.
  final String? partnerId;
  final String name;

  /// The administrator asked to go straight to the partner's file.
  final bool openFile;
}

enum _Stage { form, notActivated, done }

/// The add-partner page: one form, checked on the boxes themselves, then the
/// sign-in data to hand to the partner. Pops a [PartnerCreateOutcome], or
/// nothing when no partner was created.
class PartnerCreateScreen extends StatefulWidget {
  const PartnerCreateScreen({super.key, required this.repository});

  final PartnerRegistrationRepository repository;

  @override
  State<PartnerCreateScreen> createState() => _PartnerCreateScreenState();
}

class _PartnerCreateScreenState extends State<PartnerCreateScreen> {
  late final controller = PartnerRegistrationController(widget.repository);
  final fields = PartnerCreateFields();
  final formKey = GlobalKey<FormState>();

  RegistrationOptions? options;
  PartnerRegistrationFailure? optionsFailure;
  _Stage stage = _Stage.form;
  String? banner;
  PartnerRegistrationFailure? pendingReason;
  String partnerId = '';
  String partnerName = '';
  String handedPhone = '';
  String handedPin = '';

  @override
  void initState() {
    super.initState();
    controller.addListener(_changed);
    _loadOptions();
  }

  @override
  void dispose() {
    controller
      ..removeListener(_changed)
      ..dispose();
    fields.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _loadOptions() async {
    setState(() => optionsFailure = null);
    try {
      final loaded = await controller.options();
      if (!mounted) return;
      setState(() {
        fields.applyDefaults(loaded);
        options = loaded;
      });
    } on PartnerRegistrationException catch (error) {
      if (mounted) setState(() => optionsFailure = error.reason);
    }
  }

  void _reveal(PartnerField? field) {
    final target = fields.anchors[field]?.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      alignment: .1,
      duration: const Duration(milliseconds: 250),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    fields.serverErrors.clear();
    fields.invalid.clear();
    setState(() => banner = null);
    if (!formKey.currentState!.validate()) {
      setState(() => banner = _strings.fixFields);
      _reveal(fields.firstInvalid);
      return;
    }
    partnerName = fields.name.text.trim();
    handedPhone = fields.loginPhone;
    handedPin = fields.pin.text.trim();
    _show(await controller.submit(fields.toPartner()));
  }

  Future<void> _retryActivation() async => _show(await controller.retryActivation());

  void _show(RegistrationOutcome outcome) {
    if (!mounted) return;
    setState(() {
      switch (outcome) {
        case RegistrationDone(partnerId: final id):
          partnerId = id;
          stage = _Stage.done;
          // Only the hand-over card still shows the PIN.
          fields.pin.clear();
        case RegistrationNotActivated(:final reason):
          pendingReason = reason;
          stage = _Stage.notActivated;
        case RegistrationFailed(:final reason):
          final message = _strings.failure(reason);
          final field = switch (reason) {
            PartnerRegistrationFailure.phoneTaken ||
            PartnerRegistrationFailure.invalidPhone => PartnerField.phone,
            PartnerRegistrationFailure.weakPin => PartnerField.pin,
            PartnerRegistrationFailure.invalidDiscount => PartnerField.discount,
            _ => null,
          };
          if (field == null) {
            banner = message;
          } else {
            fields.serverErrors[field] = message;
            banner = _strings.fixFields;
          }
      }
    });
    if (outcome is RegistrationFailed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(fields.firstInvalid));
    }
  }

  PartnerCreateOutcome? _outcome({bool openFile = false}) => switch (stage) {
    _Stage.form => null,
    _Stage.notActivated => PartnerCreateOutcome(name: partnerName),
    _Stage.done => PartnerCreateOutcome(partnerId: partnerId, name: partnerName, openFile: openFile),
  };

  Future<void> _leave() async {
    if (controller.busy) return;
    if (stage == _Stage.form && fields.touched) {
      final discard = await confirmAdmin(
        context,
        title: _strings.discardTitle,
        body: _strings.discardBody,
        confirm: _strings.discardConfirm,
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    Navigator.pop(context, _outcome());
  }

  Widget _body() {
    if (stage == _Stage.done) {
      return PartnerCreatedView(
        partnerName: partnerName,
        phone: handedPhone,
        pin: handedPin,
        onOpenFile: () => Navigator.pop(context, _outcome(openFile: true)),
        onDone: () => Navigator.pop(context, _outcome()),
      );
    }
    if (stage == _Stage.notActivated) {
      return PartnerNotActivatedView(
        partnerName: partnerName,
        reason: _strings.failure(pendingReason ?? PartnerRegistrationFailure.unknown),
        busy: controller.busy,
        onRetry: _retryActivation,
        onClose: () => Navigator.pop(context, _outcome()),
      );
    }
    final failure = optionsFailure;
    if (failure != null) {
      return AdminLoadProblem(message: _strings.failure(failure), onRetry: _loadOptions);
    }
    final loaded = options;
    if (loaded == null) return const Center(child: CircularProgressIndicator());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AdminSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_strings.intro, style: const TextStyle(color: AdminPalette.muted)),
          const SizedBox(height: AdminSpace.sm),
          PartnerCreateForm(
            formKey: formKey,
            fields: fields,
            options: loaded,
            enabled: !controller.busy,
          ),
        ],
      ),
    );
  }

  Widget? _bottomBar() {
    if (stage != _Stage.form || options == null) return null;
    final busy = controller.busy;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AdminSpace.md, AdminSpace.xs, AdminSpace.md, AdminSpace.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (banner != null) ...[
              Container(
                key: const Key('partner-create-banner'),
                padding: const EdgeInsets.all(AdminSpace.sm),
                decoration: BoxDecoration(
                  color: AdminPalette.dangerSoft,
                  borderRadius: BorderRadius.circular(AdminRadius.small),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, size: 20, color: AdminPalette.danger),
                    const SizedBox(width: AdminSpace.xs),
                    Expanded(
                      child: Text(banner!, style: const TextStyle(color: AdminPalette.danger)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AdminSpace.xs),
            ],
            FilledButton.icon(
              key: const Key('partner-create-submit'),
              onPressed: busy ? null : _submit,
              icon: busy
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.add_business),
              label: Text(busy ? _strings.submitting : _strings.submit),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _leave();
    },
    child: Scaffold(
      appBar: AppBar(
        title: Text(stage == _Stage.done ? _strings.doneTitle : _strings.title),
      ),
      body: _body(),
      bottomNavigationBar: _bottomBar(),
    ),
  );
}
