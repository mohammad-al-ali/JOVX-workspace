import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../widgets/admin_form_section.dart';
import '../../partner_registration/domain/partner_registration.dart';
import '../domain/partner_store.dart';
import 'partner_store_strings.dart';
import 'store_edit_fields.dart';

/// The three cards of the store form: basics, address, contact and links.
class StoreEditForm extends StatefulWidget {
  const StoreEditForm({
    super.key,
    required this.formKey,
    required this.fields,
    required this.store,
    required this.options,
    required this.enabled,
  });

  final GlobalKey<FormState> formKey;
  final StoreEditFields fields;
  final ManagedStore store;
  final RegistrationOptions options;
  final bool enabled;

  @override
  State<StoreEditForm> createState() => _StoreEditFormState();
}

class _StoreEditFormState extends State<StoreEditForm> {
  StoreEditFields get fields => widget.fields;

  void _edited([StoreBox? box]) {
    fields.touched = true;
    if (box != null && fields.serverErrors.remove(box) != null) setState(() {});
  }

  void _chosen(VoidCallback change) => setState(() {
    change();
    fields.touched = true;
  });

  Widget _choice({
    required Key key,
    required String label,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
    required String required,
    String? helper,
  }) => DropdownButtonFormField<String>(
    key: key,
    initialValue: items.any((item) => item.value == value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label, helperText: helper),
    items: items,
    onChanged: widget.enabled && items.isNotEmpty ? onChanged : null,
    validator: (chosen) => chosen == null ? required : null,
  );

  Widget _link(StoreBox box, TextEditingController controller, String label) => TextFormField(
    controller: controller,
    enabled: widget.enabled,
    keyboardType: TextInputType.url,
    textDirection: TextDirection.ltr,
    maxLength: 300,
    onChanged: (_) => _edited(box),
    forceErrorText: fields.serverErrors[box],
    decoration: InputDecoration(
      labelText: label,
      helperText: PartnerStoreStrings.linkHelper,
      errorMaxLines: 2,
      counterText: '',
    ),
  );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final options = widget.options;
    final enabled = widget.enabled;
    final categories = [
      ...options.categories,
      // A category hidden since stays this store's, though no longer offered.
      if (store.categoryId.isNotEmpty && !options.categories.any((c) => c.id == store.categoryId))
        LookupOption(store.categoryId, store.categoryName),
    ];
    final areas = fields.cityId == null
        ? const <AddressOption>[]
        : options.addressesOf(fields.cityId!);
    const gap = SizedBox(height: AdminSpace.sm);
    return Form(
      key: widget.formKey,
      // An error left by a save attempt goes as soon as the field is fixed.
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFormSection(
            icon: Icons.storefront_outlined,
            title: PartnerStoreStrings.basicsSection,
            children: [
              TextFormField(
                controller: fields.name,
                enabled: enabled,
                maxLength: 200,
                onChanged: (_) => _edited(StoreBox.name),
                forceErrorText: fields.serverErrors[StoreBox.name],
                decoration: const InputDecoration(
                  labelText: PartnerStoreStrings.name,
                  helperText: PartnerStoreStrings.nameHelper,
                  counterText: '',
                ),
                validator: (text) =>
                    (text ?? '').trim().isEmpty ? PartnerStoreStrings.nameRequired : null,
              ),
              gap,
              _choice(
                key: const Key('store-category'),
                label: PartnerStoreStrings.category,
                value: fields.categoryId,
                items: [for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name))],
                onChanged: (value) => _chosen(() => fields.categoryId = value),
                required: PartnerStoreStrings.categoryRequired,
              ),
              gap,
              TextFormField(
                controller: fields.description,
                enabled: enabled,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                onChanged: (_) => _edited(),
                decoration: const InputDecoration(
                  labelText: PartnerStoreStrings.descriptionLabel,
                  helperText: PartnerStoreStrings.descriptionHelper,
                ),
              ),
            ],
          ),
          gap,
          AdminFormSection(
            icon: Icons.place_outlined,
            title: PartnerStoreStrings.addressSection,
            children: [
              _choice(
                key: const Key('store-city'),
                label: PartnerStoreStrings.city,
                value: fields.cityId,
                items: [for (final c in options.cities) DropdownMenuItem(value: c.id, child: Text(c.name))],
                // An area of another city is not kept.
                onChanged: (value) => _chosen(() {
                  fields.cityId = value;
                  fields.addressId = null;
                }),
                required: PartnerStoreStrings.cityRequired,
              ),
              gap,
              _choice(
                // A new city starts the area box afresh.
                key: ValueKey('store-area-${fields.cityId}'),
                label: PartnerStoreStrings.area,
                value: fields.addressId,
                helper: fields.cityId == null ? PartnerStoreStrings.pickCityFirst : null,
                items: [for (final a in areas) DropdownMenuItem(value: a.id, child: Text(a.name))],
                onChanged: (value) => _chosen(() => fields.addressId = value),
                required: PartnerStoreStrings.areaRequired,
              ),
              gap,
              TextFormField(
                controller: fields.addressDetails,
                enabled: enabled,
                maxLength: 500,
                onChanged: (_) => _edited(),
                decoration: const InputDecoration(
                  labelText: PartnerStoreStrings.addressDetailsLabel,
                  counterText: '',
                ),
              ),
            ],
          ),
          gap,
          AdminFormSection(
            icon: Icons.link_outlined,
            title: PartnerStoreStrings.contactSection,
            children: [
              TextFormField(
                controller: fields.phone,
                enabled: enabled,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                maxLength: 64,
                onChanged: (_) => _edited(),
                decoration: const InputDecoration(
                  labelText: PartnerStoreStrings.phoneLabel,
                  helperText: PartnerStoreStrings.phoneHelper,
                  helperMaxLines: 2,
                  counterText: '',
                ),
              ),
              gap,
              _link(StoreBox.instagram, fields.instagram, PartnerStoreStrings.instagramLabel),
              gap,
              _link(StoreBox.facebook, fields.facebook, PartnerStoreStrings.facebookLabel),
              gap,
              _link(StoreBox.website, fields.website, PartnerStoreStrings.websiteLabel),
            ],
          ),
        ],
      ),
    );
  }
}
