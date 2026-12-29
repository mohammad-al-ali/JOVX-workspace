import 'package:flutter/material.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_numbers.dart';
import '../../../widgets/admin_form_section.dart';
import '../../partner_contact_phone/presentation/partner_contact_phone_strings.dart';
import '../domain/partner_registration.dart';
import 'partner_create_fields.dart';
import 'partner_registration_strings.dart';
import 'temporary_pin.dart';

const _strings = PartnerRegistrationStrings();

/// The four cards of the add-partner page. Every box answers on the box
/// itself; nothing is lost when a check fails.
class PartnerCreateForm extends StatefulWidget {
  const PartnerCreateForm({
    super.key,
    required this.formKey,
    required this.fields,
    required this.options,
    required this.enabled,
  });

  final GlobalKey<FormState> formKey;
  final PartnerCreateFields fields;
  final RegistrationOptions options;
  final bool enabled;

  @override
  State<PartnerCreateForm> createState() => _PartnerCreateFormState();
}

class _PartnerCreateFormState extends State<PartnerCreateForm> {
  PartnerCreateFields get fields => widget.fields;

  /// Remembers which boxes failed, so the page can scroll to the first one.
  String? _checked(PartnerField field, String? error) {
    if (error == null) {
      fields.invalid.remove(field);
    } else {
      fields.invalid.add(field);
    }
    return error;
  }

  void _edited(PartnerField field) {
    if (fields.serverErrors.remove(field) != null) setState(() {});
  }

  Widget _anchor(PartnerField field, Widget child) =>
      KeyedSubtree(key: fields.anchors[field], child: child);

  Widget _choice({
    required PartnerField field,
    required String label,
    required String? value,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChanged,
    required String required,
    String? helper,
    Key? fieldKey,
  }) => _anchor(
    field,
    DropdownButtonFormField<String>(
      key: fieldKey,
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, helperText: helper),
      items: items,
      onChanged: widget.enabled && items.isNotEmpty ? onChanged : null,
      validator: (chosen) => _checked(field, chosen == null ? required : null),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final options = widget.options;
    final enabled = widget.enabled;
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
            title: _strings.partnerSection,
            children: [
              _anchor(
                PartnerField.name,
                TextFormField(
                  controller: fields.name,
                  enabled: enabled,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: _strings.name,
                    helperText: _strings.nameHelper,
                  ),
                  validator: (text) => _checked(
                    PartnerField.name,
                    (text ?? '').trim().length < 2 ? _strings.nameRequired : null,
                  ),
                ),
              ),
              gap,
              _choice(
                field: PartnerField.category,
                label: _strings.category,
                value: fields.categoryId,
                helper: options.categories.isEmpty ? _strings.noCategories : null,
                items: [
                  for (final c in options.categories)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => setState(() => fields.categoryId = value),
                required: _strings.categoryRequired,
              ),
            ],
          ),
          gap,
          AdminFormSection(
            icon: Icons.place_outlined,
            title: _strings.locationSection,
            children: [
              _choice(
                field: PartnerField.city,
                label: _strings.city,
                value: fields.cityId,
                helper: options.cities.isEmpty ? _strings.noCities : null,
                items: [
                  for (final c in options.cities)
                    DropdownMenuItem(value: c.id, child: Text(c.name)),
                ],
                onChanged: (value) => setState(() => fields.cityChanged(options, value)),
                required: _strings.cityRequired,
              ),
              gap,
              _choice(
                field: PartnerField.address,
                // A new city starts the area box afresh.
                fieldKey: ValueKey('address-${fields.cityId}'),
                label: _strings.address,
                value: fields.addressId,
                helper: fields.cityId == null ? _strings.pickCityFirst : null,
                items: [
                  for (final a in areas) DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (value) => setState(() => fields.addressId = value),
                required: _strings.addressRequired,
              ),
              gap,
              TextFormField(
                controller: fields.addressDetails,
                enabled: enabled,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: _strings.addressDetails,
                  counterText: '',
                ),
              ),
            ],
          ),
          gap,
          AdminFormSection(
            icon: Icons.lock_outline,
            title: _strings.loginSection,
            children: [
              _anchor(
                PartnerField.phone,
                TextFormField(
                  controller: fields.phone,
                  enabled: enabled,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => _edited(PartnerField.phone),
                  forceErrorText: fields.serverErrors[PartnerField.phone],
                  decoration: InputDecoration(
                    labelText: _strings.phone,
                    helperText: _strings.phoneHelper,
                    helperMaxLines: 2,
                    errorMaxLines: 3,
                  ),
                  validator: (_) => _checked(
                    PartnerField.phone,
                    fields.loginPhone.replaceAll(RegExp(r'\D'), '').length < 7
                        ? _strings.phoneRequired
                        : null,
                  ),
                ),
              ),
              gap,
              _anchor(
                PartnerField.pin,
                TextFormField(
                  controller: fields.pin,
                  enabled: enabled,
                  inputFormatters: const [AdminDigitsInputFormatter()],
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  maxLength: 6,
                  onChanged: (_) => _edited(PartnerField.pin),
                  forceErrorText: fields.serverErrors[PartnerField.pin],
                  style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 4),
                  decoration: InputDecoration(
                    labelText: _strings.pin,
                    hintText: _strings.pinHint,
                    helperText: _strings.pinHelper,
                    helperMaxLines: 2,
                    errorMaxLines: 2,
                    counterText: '',
                    suffixIcon: IconButton(
                      tooltip: _strings.pinNew,
                      onPressed: enabled
                          ? () {
                              fields.pin.text = newTemporaryPin();
                              _edited(PartnerField.pin);
                            }
                          : null,
                      icon: const Icon(Icons.casino_outlined),
                    ),
                  ),
                  validator: (text) {
                    final pin = (text ?? '').trim();
                    return _checked(
                      PartnerField.pin,
                      !RegExp(r'^\d{6}$').hasMatch(pin)
                          ? _strings.pinLength
                          : (isWeakTemporaryPin(pin) ? _strings.pinWeak : null),
                    );
                  },
                ),
              ),
            ],
          ),
          gap,
          AdminFormSection(
            icon: Icons.percent,
            title: _strings.termsSection,
            children: [
              _anchor(
                PartnerField.discount,
                TextFormField(
                  controller: fields.discount,
                  enabled: enabled,
                  inputFormatters: const [AdminDecimalInputFormatter()],
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => _edited(PartnerField.discount),
                  forceErrorText: fields.serverErrors[PartnerField.discount],
                  decoration: InputDecoration(
                    labelText: _strings.discount,
                    hintText: _strings.discountHint,
                    helperText: _strings.discountHelper,
                    suffixText: '%',
                  ),
                  validator: (text) {
                    final value = parseAdminDecimal(text ?? '');
                    return _checked(
                      PartnerField.discount,
                      value == null || value < 0 || value > 100 ? _strings.discountRange : null,
                    );
                  },
                ),
              ),
              gap,
              TextFormField(
                controller: fields.contactPhone,
                enabled: enabled,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: PartnerContactPhoneStrings.addLabel,
                  helperText: PartnerContactPhoneStrings.addHelper,
                  helperMaxLines: 3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
