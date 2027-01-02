import 'package:flutter/material.dart';

import '../../../core/design/jovx_colors.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_typography.dart';
import '../../../core/localization/jovx_field_strings.dart';
import '../../../core/localization/jovx_partner_store_strings.dart';
import '../../../core/location/jovx_location.dart';
import '../../../core/validation/jovx_field_rules.dart';
import '../../../core/widgets/jovx_error_state.dart';
import '../../../core/widgets/jovx_member_bar.dart';
import '../domain/partner_store_repository.dart';
import 'partner_store_controller.dart';

/// Reads the phone's position: latitude and longitude.
typedef PartnerLocate = Future<({double latitude, double longitude})> Function();

Future<({double latitude, double longitude})> _gps() async {
  final p = await locateJovx();
  return (latitude: p.latitude, longitude: p.longitude);
}

/// Edits one store's public details. The lists (category, city, neighbourhood) come from
/// the server; the position comes from the phone and is never typed.
class PartnerStoreFormScreen extends StatefulWidget {
  const PartnerStoreFormScreen({super.key, required this.controller, required this.store, this.locate});

  final PartnerStoreController controller;
  final PartnerStore store;
  final PartnerLocate? locate;

  @override
  State<PartnerStoreFormScreen> createState() => _PartnerStoreFormScreenState();
}

class _PartnerStoreFormScreenState extends State<PartnerStoreFormScreen> {
  late final _name = TextEditingController(text: widget.store.name);
  late final _street = TextEditingController(text: widget.store.addressDetails);
  late final _phone = TextEditingController(text: widget.store.contactPhone);
  late final _description = TextEditingController(text: widget.store.description);
  late final _instagram = TextEditingController(text: widget.store.instagramUrl);
  late final _facebook = TextEditingController(text: widget.store.facebookUrl);
  late final _website = TextEditingController(text: widget.store.websiteUrl);
  late String _category = widget.store.categoryId;
  late String _city = widget.store.cityId;
  late String _address = widget.store.addressId;
  late double? _lat = widget.store.latitude;
  late double? _lng = widget.store.longitude;

  PartnerStoreOptions? _options;
  bool _optionsFailed = false;
  bool _busy = false;
  bool _locating = false;
  bool _checked = false;
  String? _error;
  String? _locationNote;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  @override
  void dispose() {
    _name.dispose();
    _street.dispose();
    _phone.dispose();
    _description.dispose();
    _instagram.dispose();
    _facebook.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() => _optionsFailed = false);
    try {
      final o = await widget.controller.repository.options();
      if (mounted) setState(() => _options = o);
    } catch (_) {
      if (mounted) setState(() => _optionsFailed = true);
    }
  }

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _locationNote = null;
    });
    try {
      final p = await (widget.locate ?? _gps)();
      if (!mounted) return;
      setState(() {
        _lat = p.latitude;
        _lng = p.longitude;
        _locationNote = JovxPartnerStoreStrings.locationTaken;
      });
    } on JovxLocationFailure catch (e) {
      if (mounted) setState(() => _locationNote = e.message);
    } catch (_) {
      if (mounted) setState(() => _locationNote = JovxPartnerStoreStrings.locationFailed);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// What an optional field refuses; an empty one is fine.
  String? _refused(TextEditingController c, bool Function(String) valid, String problem) =>
      !_checked || c.text.trim().isEmpty || valid(c.text) ? null : problem;

  String? get _phoneError => _refused(_phone, JovxFieldRules.isPhone, JovxFieldStrings.phoneInvalid);
  String? get _instagramError =>
      _refused(_instagram, JovxFieldRules.isInstagramLink, JovxPartnerStoreStrings.errors['INVALID_INSTAGRAM_URL']!);
  String? get _facebookError =>
      _refused(_facebook, JovxFieldRules.isFacebookLink, JovxPartnerStoreStrings.errors['INVALID_FACEBOOK_URL']!);
  String? get _websiteError =>
      _refused(_website, JovxFieldRules.isWebsiteLink, JovxPartnerStoreStrings.errors['INVALID_WEBSITE_URL']!);

  bool get _complete =>
      _name.text.trim().isNotEmpty &&
      _category.isNotEmpty &&
      _city.isNotEmpty &&
      _address.isNotEmpty &&
      _phoneError == null &&
      _instagramError == null &&
      _facebookError == null &&
      _websiteError == null;

  /// After a refused save, a corrected field stops saying it is wrong while it is typed.
  void _typed(String _) {
    if (_checked) setState(() {});
  }

  Future<void> _submit() async {
    setState(() => _checked = true);
    if (!_complete) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.controller.save(
        widget.store.id,
        PartnerStoreDraft(
          name: _name.text,
          categoryId: _category,
          cityId: _city,
          addressId: _address,
          addressDetails: _street.text,
          contactPhone: _phone.text,
          description: _description.text,
          latitude: _lat,
          longitude: _lng,
          instagramUrl: _instagram.text,
          facebookUrl: _facebook.text,
          websiteUrl: _website.text,
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = partnerStoreErrorText(e);
        });
      }
    }
  }

  InputDecoration _deco(String label, {String? helper, String? error}) => InputDecoration(
    labelText: label,
    helperText: helper,
    errorText: error,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md)),
  );

  /// A social-media or website address: pasted whole, always left to right. The server checks it.
  Widget _link(Key key, TextEditingController c, String label, String? error) => TextField(
    key: key,
    controller: c,
    enabled: !_busy,
    keyboardType: TextInputType.url,
    textDirection: TextDirection.ltr,
    maxLength: 300,
    onChanged: _typed,
    decoration: _deco(
      label,
      helper: JovxPartnerStoreStrings.linkHelp,
      error: error,
    ).copyWith(counterText: '', errorMaxLines: 2),
  );

  Widget _pick({
    required Key key,
    required String label,
    required String value,
    required List<({String id, String name})> items,
    required ValueChanged<String> onChanged,
    String? disabledHint,
  }) {
    // A value the server no longer lists (a hidden category) stays selectable as itself.
    final known = items.any((i) => i.id == value);
    return DropdownButtonFormField<String>(
      key: key,
      initialValue: known ? value : null,
      isExpanded: true,
      decoration: _deco(label, error: _checked && value.isEmpty ? JovxPartnerStoreStrings.required : null),
      disabledHint: disabledHint == null ? null : Text(disabledHint),
      items: [for (final i in items) DropdownMenuItem(value: i.id, child: Text(i.name, overflow: TextOverflow.ellipsis))],
      onChanged: _busy || items.isEmpty ? null : (v) => onChanged(v ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = _options;
    return Scaffold(
      backgroundColor: JovxColors.softWhite,
      appBar: JovxMemberBar(title: JovxPartnerStoreStrings.editTitle),
      body: o == null
          ? (_optionsFailed
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: JovxErrorState(message: JovxPartnerStoreStrings.loadFailed, onRetry: _loadOptions),
                  )
                : const Center(child: CircularProgressIndicator()))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                TextField(
                  key: const Key('store-name'),
                  controller: _name,
                  enabled: !_busy,
                  maxLength: 200,
                  onChanged: _typed,
                  decoration: _deco(
                    JovxPartnerStoreStrings.name,
                    error: _checked && _name.text.trim().isEmpty ? JovxPartnerStoreStrings.required : null,
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 14),
                _pick(
                  key: const Key('store-category'),
                  label: JovxPartnerStoreStrings.category,
                  value: _category,
                  items: [for (final c in o.categories) (id: c.id, name: c.name)],
                  onChanged: (v) => setState(() => _category = v),
                ),
                const SizedBox(height: 14),
                _pick(
                  key: const Key('store-city'),
                  label: JovxPartnerStoreStrings.city,
                  value: _city,
                  items: [for (final c in o.cities) (id: c.id, name: c.name)],
                  onChanged: (v) => setState(() {
                    if (v != _city) _address = '';
                    _city = v;
                  }),
                ),
                const SizedBox(height: 14),
                _pick(
                  key: ValueKey('store-address-$_city'),
                  label: JovxPartnerStoreStrings.address,
                  value: _address,
                  items: [
                    for (final a in o.addresses)
                      if (a.cityId == _city) (id: a.id, name: a.name),
                  ],
                  onChanged: (v) => setState(() => _address = v),
                  disabledHint: JovxPartnerStoreStrings.chooseCityFirst,
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('store-street'),
                  controller: _street,
                  enabled: !_busy,
                  maxLength: 500,
                  decoration: _deco(JovxPartnerStoreStrings.street).copyWith(counterText: ''),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('store-phone'),
                  controller: _phone,
                  enabled: !_busy,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  maxLength: 64,
                  onChanged: _typed,
                  decoration: _deco(
                    JovxPartnerStoreStrings.contactPhone,
                    error: _phoneError,
                    helper: JovxPartnerStoreStrings.contactPhoneHelp,
                  ).copyWith(counterText: ''),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('store-description'),
                  controller: _description,
                  enabled: !_busy,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: _deco(JovxPartnerStoreStrings.descriptionField),
                ),
                const SizedBox(height: 14),
                _link(const Key('store-instagram'), _instagram, JovxPartnerStoreStrings.instagramField, _instagramError),
                const SizedBox(height: 14),
                _link(const Key('store-facebook'), _facebook, JovxPartnerStoreStrings.facebookField, _facebookError),
                const SizedBox(height: 14),
                _link(const Key('store-website'), _website, JovxPartnerStoreStrings.websiteField, _websiteError),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(JovxRadii.md),
                    border: Border.all(color: JovxColors.lightGray),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.place_outlined, color: JovxColors.emerald),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${JovxPartnerStoreStrings.map}: '
                              '${_lat != null && _lng != null ? JovxPartnerStoreStrings.mapSet : JovxPartnerStoreStrings.mapUnset}',
                              key: const Key('store-location-state'),
                              style: JovxTypography.label.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (_lat != null && _lng != null)
                            TextButton(
                              key: const Key('store-location-clear'),
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                      _lat = null;
                                      _lng = null;
                                      _locationNote = null;
                                    }),
                              child: Text(JovxPartnerStoreStrings.clearLocation),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _locationNote ?? JovxPartnerStoreStrings.locationHelp,
                        key: const Key('store-location-note'),
                        style: JovxTypography.caption.copyWith(color: JovxColors.gray),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('store-use-location'),
                        onPressed: _busy || _locating ? null : _useMyLocation,
                        icon: const Icon(Icons.my_location_rounded, size: 20),
                        label: Text(_locating ? JovxPartnerStoreStrings.locating : JovxPartnerStoreStrings.useMyLocation),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: JovxColors.evergreen,
                          minimumSize: const Size.fromHeight(46),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_error!, key: const Key('store-error'), style: const TextStyle(color: JovxColors.error)),
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  key: const Key('store-save'),
                  onPressed: _busy ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    backgroundColor: JovxColors.evergreen,
                  ),
                  child: Text(_busy ? JovxPartnerStoreStrings.saving : JovxPartnerStoreStrings.save),
                ),
              ],
            ),
    );
  }
}
