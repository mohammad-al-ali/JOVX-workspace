import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_load_problem.dart';
import '../../../widgets/admin_widgets.dart';
import '../../partner_registration/domain/partner_registration.dart';
import '../../partner_registration/presentation/partner_registration_strings.dart';
import '../domain/partner_store.dart';
import 'partner_store_strings.dart';
import 'store_edit_fields.dart';
import 'store_edit_form.dart';

/// The page that changes a store's details. Pops `true` once saved.
class StoreEditScreen extends StatefulWidget {
  const StoreEditScreen({
    super.key,
    required this.store,
    required this.loadOptions,
    required this.onSave,
  });

  final ManagedStore store;

  /// The server's cities, areas and store categories.
  final Future<RegistrationOptions> Function() loadOptions;

  /// Saves and answers why it failed, or null.
  final Future<PartnerStoreFailure?> Function(StoreEdit edit) onSave;

  @override
  State<StoreEditScreen> createState() => _StoreEditScreenState();
}

class _StoreEditScreenState extends State<StoreEditScreen> {
  final formKey = GlobalKey<FormState>();
  late final fields = StoreEditFields(widget.store);

  RegistrationOptions? options;
  PartnerRegistrationFailure? optionsFailure;
  String? banner;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    fields.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() => optionsFailure = null);
    try {
      final loaded = await widget.loadOptions();
      if (mounted) setState(() => options = loaded);
    } on PartnerRegistrationException catch (error) {
      if (mounted) setState(() => optionsFailure = error.reason);
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    fields.serverErrors.clear();
    setState(() => banner = null);
    if (!formKey.currentState!.validate()) {
      setState(() => banner = PartnerStoreStrings.fixFields);
      return;
    }
    setState(() => saving = true);
    final failure = await widget.onSave(fields.toEdit());
    if (!mounted) return;
    if (failure == null) {
      Navigator.pop(context, true);
      return;
    }
    final message = PartnerStoreStrings.actionFailure(failure);
    final box = switch (failure) {
      PartnerStoreFailure.invalidName => StoreBox.name,
      PartnerStoreFailure.invalidInstagram => StoreBox.instagram,
      PartnerStoreFailure.invalidFacebook => StoreBox.facebook,
      PartnerStoreFailure.invalidWebsite => StoreBox.website,
      _ => null,
    };
    setState(() {
      saving = false;
      if (box == null) {
        banner = message;
      } else {
        fields.serverErrors[box] = message;
        banner = PartnerStoreStrings.fixFields;
      }
    });
  }

  Future<void> _leave() async {
    if (saving) return;
    if (fields.touched) {
      final discard = await confirmAdmin(
        context,
        title: PartnerStoreStrings.discardTitle,
        body: PartnerStoreStrings.discardBody,
        confirm: PartnerStoreStrings.discardConfirm,
        destructive: true,
      );
      if (!discard || !mounted) return;
    }
    Navigator.pop(context, false);
  }

  Widget _body() {
    final failure = optionsFailure;
    if (failure != null) {
      return AdminLoadProblem(
        message: const PartnerRegistrationStrings().failure(failure),
        onRetry: _loadOptions,
      );
    }
    final loaded = options;
    if (loaded == null) return const Center(child: CircularProgressIndicator());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AdminSpace.md),
      child: StoreEditForm(
        formKey: formKey,
        fields: fields,
        store: widget.store,
        options: loaded,
        enabled: !saving,
      ),
    );
  }

  Widget? _bottomBar() {
    if (options == null) return null;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AdminSpace.md, AdminSpace.xs, AdminSpace.md, AdminSpace.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (banner != null)
              Padding(
                key: const Key('store-edit-banner'),
                padding: const EdgeInsets.only(bottom: AdminSpace.xs),
                child: Text(banner!, style: const TextStyle(color: AdminPalette.danger)),
              ),
            FilledButton(
              key: const Key('store-edit-save'),
              onPressed: saving ? null : _save,
              child: Text(saving ? PartnerStoreStrings.saving : PartnerStoreStrings.save),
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
      appBar: AppBar(title: const Text(PartnerStoreStrings.editTitle)),
      body: _body(),
      bottomNavigationBar: _bottomBar(),
    ),
  );
}
