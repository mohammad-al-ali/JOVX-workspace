import '../../core/location/jovx_location.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/network/admin_api.dart';
import '../../core/theme/admin_tokens.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import '../../widgets/admin_widgets.dart';

class PartnerEditScreen extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> partner;
  final bool canChangeStatus;
  final bool canTerminate;

  const PartnerEditScreen({
    super.key,
    required this.repository,
    required this.partner,
    this.canChangeStatus = false,
    this.canTerminate = false,
  });

  @override
  State<PartnerEditScreen> createState() => _PartnerEditScreenState();
}

class _PartnerEditScreenState extends State<PartnerEditScreen> {
  late final TextEditingController name;
  late final TextEditingController description;
  late final TextEditingController discount;
  late final TextEditingController benefitDescription;
  late final TextEditingController phone;
  late final TextEditingController whatsapp;
  late final TextEditingController instagram;
  late final TextEditingController facebook;
  late final TextEditingController website;

  late String category;
  late String status;
  late String benefitType;
  late bool featured;
  late Map<String, Map<String, dynamic>> hours;
  late bool openingHoursInitiallySet;
  bool hoursTouched = false;
  bool saving = false;

  static const dayLabels = <String, String>{
    'sat': 'السبت',
    'sun': 'الأحد',
    'mon': 'الاثنين',
    'tue': 'الثلاثاء',
    'wed': 'الأربعاء',
    'thu': 'الخميس',
    'fri': 'الجمعة',
  };

  static const baseCategories = <String>[
    'الطعام',
    'الصحة',
    'الجمال',
    'التعليم',
    'الهواتف',
    'التسوق',
    'الخدمات',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.partner;
    name = TextEditingController(text: s(p['name']));
    description = TextEditingController(text: s(p['description']));
    discount = TextEditingController(
      text: (d(p['default_discount_bps']) / 100).toStringAsFixed(0),
    );
    benefitDescription = TextEditingController(text: s(p['benefit_description']));
    phone = TextEditingController(text: s(p['phone']));
    whatsapp = TextEditingController(text: s(p['whatsapp']));
    instagram = TextEditingController(text: s(p['instagram_url']));
    facebook = TextEditingController(text: s(p['facebook_url']));
    website = TextEditingController(text: s(p['website_url']));
    category = s(p['category'], 'الخدمات');
    status = s(p['status'], 'active');
    final rawBenefitType = s(p['benefit_type'], 'discount');
    benefitType = const {'discount', 'perk'}.contains(rawBenefitType) ? rawBenefitType : 'discount';
    featured = b(p['featured']);
    final raw = mapOf(p['opening_hours']);
    openingHoursInitiallySet = raw.isNotEmpty;
    hours = {
      for (final key in dayLabels.keys)
        key: _normalDay(raw[key]),
    };
  }

  Map<String, dynamic> _normalDay(dynamic value) {
    final row = mapOf(value);
    if (row.isEmpty) {
      return <String, dynamic>{'closed': true, 'open': '09:00', 'close': '18:00'};
    }
    return <String, dynamic>{
      'closed': b(row['closed']),
      'open': s(row['open'], '09:00'),
      'close': s(row['close'], '18:00'),
    };
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    discount.dispose();
    benefitDescription.dispose();
    phone.dispose();
    whatsapp.dispose();
    instagram.dispose();
    facebook.dispose();
    website.dispose();
    super.dispose();
  }

  List<String> get categories {
    final values = [...baseCategories];
    if (category.isNotEmpty && !values.contains(category)) values.add(category);
    return values;
  }

  Map<String, dynamic> get hoursJson {
    final result = <String, dynamic>{};
    for (final entry in hours.entries) {
      final row = entry.value;
      if (b(row['closed'])) {
        result[entry.key] = const {'closed': true};
      } else {
        result[entry.key] = {
          'closed': false,
          'open': s(row['open']),
          'close': s(row['close']),
        };
      }
    }
    return result;
  }

  Future<void> pickTime(String day, bool opening) async {
    final value = s(hours[day]?[opening ? 'open' : 'close'], opening ? '09:00' : '18:00');
    final parts = value.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? (opening ? 9 : 18),
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    String two(int v) => v.toString().padLeft(2, '0');
    setState(() {
      hoursTouched = true;
      hours[day]![opening ? 'open' : 'close'] = '${two(picked.hour)}:${two(picked.minute)}';
    });
  }

  Future<bool> _confirmTermination() async {
    if (status != 'terminated' || s(widget.partner['status']) == 'terminated') return true;
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            icon: const Icon(Icons.warning_amber_rounded, color: AdminPalette.danger, size: 36),
            title: const Text('إنهاء الشراكة؟'),
            content: const Text(
              'سيتم إنهاء الشراكة وإغلاق متجر الشريك وتعطيل موظفيه وعروضه ودعواته النشطة، مع الاحتفاظ بكل العمليات والسجلات القديمة بدون حذف نهائي.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AdminPalette.danger),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('تأكيد الإنهاء'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> save() async {
    if (saving) return;
    final partnerName = name.text.trim();
    if (partnerName.length < 2) {
      showAdminSnack(context, 'أدخل اسم شريك صحيح.', error: true);
      return;
    }
    if (category.trim().isEmpty) {
      showAdminSnack(context, 'اختر تصنيف الشريك.', error: true);
      return;
    }
    final discountValue = double.tryParse(discount.text.trim());
    if (benefitType == 'discount' &&
        (discountValue == null || discountValue < 0 || discountValue > 100)) {
      showAdminSnack(context, 'الخصم يجب أن يكون بين 0 و100%.', error: true);
      return;
    }
    if (benefitType == 'perk' && benefitDescription.text.trim().length < 2) {
      showAdminSnack(context, 'اكتب وصف الميزة المقدمة للعضو.', error: true);
      return;
    }
    final terminationConfirmed = await _confirmTermination();
    if (!terminationConfirmed || !mounted) return;

    setState(() => saving = true);
    try {
      await widget.repository.updatePartner(
        s(widget.partner['id']),
        name: partnerName,
        category: category,
        status: widget.canChangeStatus ? status : null,
        discount: benefitType == 'discount' ? discountValue : 0,
        benefitType: benefitType,
        benefitDescription: benefitDescription.text.trim(),
        description: description.text.trim(),
        phone: phone.text.trim(),
        whatsapp: whatsapp.text.trim(),
        instagramUrl: instagram.text.trim(),
        facebookUrl: facebook.text.trim(),
        websiteUrl: website.text.trim(),
        openingHours: (openingHoursInitiallySet || hoursTouched) ? hoursJson : null,
        featured: featured,
      );
      if (!mounted) return;
      showAdminSnack(context, 'تم حفظ بيانات الشريك.');
      Navigator.pop(context, true);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تعديل بيانات الشريك')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: saving ? null : save,
          icon: saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.save_outlined),
          label: Text(saving ? 'جارٍ الحفظ...' : 'حفظ التعديلات'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        children: [
          _card(
            title: 'الهوية الأساسية',
            icon: Icons.storefront_outlined,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الشريك')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'التصنيف'),
                items: categories.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: (value) => setState(() => category = value ?? category),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                minLines: 3,
                maxLines: 5,
                maxLength: 800,
                decoration: const InputDecoration(labelText: 'وصف الشريك', alignLabelWithHint: true),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: featured,
                onChanged: (value) => setState(() => featured = value),
                title: const Text('شريك مميز'),
                subtitle: const Text('يسمح للنظام بإبرازه في الأماكن التي تدعم الشركاء المميزين.'),
              ),
            ],
          ),
          _card(
            title: 'الميزة والخصم',
            icon: Icons.percent_rounded,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'discount', label: Text('خصم %'), icon: Icon(Icons.percent)),
                  ButtonSegment(value: 'perk', label: Text('ميزة خاصة'), icon: Icon(Icons.redeem_outlined)),
                ],
                selected: {benefitType},
                onSelectionChanged: (values) => setState(() => benefitType = values.first),
              ),
              const SizedBox(height: 12),
              if (benefitType == 'discount')
                TextField(
                  controller: discount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'الخصم الافتراضي %'),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: benefitDescription,
                minLines: 2,
                maxLines: 4,
                maxLength: 800,
                decoration: InputDecoration(
                  labelText: benefitType == 'perk' ? 'وصف الميزة' : 'تفاصيل وشروط الخصم',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          _card(
            title: 'التواصل',
            icon: Icons.contact_phone_outlined,
            children: [
              TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الهاتف التجاري')),
              const SizedBox(height: 12),
              TextField(controller: whatsapp, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'واتساب')),
              const SizedBox(height: 12),
              TextField(controller: instagram, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Instagram URL')),
              const SizedBox(height: 12),
              TextField(controller: facebook, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'Facebook URL')),
              const SizedBox(height: 12),
              TextField(controller: website, keyboardType: TextInputType.url, decoration: const InputDecoration(labelText: 'الموقع الإلكتروني')),
            ],
          ),
          _card(
            title: 'أوقات الدوام',
            icon: Icons.schedule_outlined,
            children: [
              for (final entry in dayLabels.entries) _dayRow(entry.key, entry.value),
            ],
          ),
          _card(
            title: 'حالة الشراكة',
            icon: Icons.admin_panel_settings_outlined,
            children: [
              DropdownButtonFormField<String>(
                initialValue: {'draft', 'pending_approval', 'active', 'suspended', 'terminated'}.contains(status) ? status : 'active',
                decoration: const InputDecoration(labelText: 'الحالة'),
                items: [
                  const DropdownMenuItem(value: 'draft', child: Text('مسودة')),
                  const DropdownMenuItem(value: 'pending_approval', child: Text('بانتظار الموافقة')),
                  const DropdownMenuItem(value: 'active', child: Text('فعال')),
                  const DropdownMenuItem(value: 'suspended', child: Text('معلق مؤقتًا')),
                  if (widget.canTerminate || s(widget.partner['status']) == 'terminated')
                    const DropdownMenuItem(value: 'terminated', child: Text('منتهي')),
                ],
                onChanged: widget.canChangeStatus ? (value) => setState(() => status = value ?? status) : null,
              ),
              if (!widget.canChangeStatus)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'تغيير حالة الشريك يحتاج صلاحية إدارة أعلى.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                widget.canTerminate
                    ? 'الإنهاء يحفظ السجل القديم، ويوقف المتجر والموظفين والعروض النشطة بشكل آمن.'
                    : 'يمكنك تعليق الشريك مؤقتًا. إنهاء الشراكة أو إعادة فتح شريك منتهي متاح للمدير فقط.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _card({required String title, required IconData icon, required List<Widget> children}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, color: AdminPalette.emerald),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _dayRow(String key, String label) {
    final row = hours[key]!;
    final enabled = !b(row['closed']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AdminPalette.canvas,
          borderRadius: BorderRadius.circular(AdminRadius.small),
          border: Border.all(color: AdminPalette.line),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            children: [
              Row(children: [
                Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
                Text(enabled ? 'مفتوح' : 'مغلق', style: TextStyle(color: enabled ? AdminPalette.success : AdminPalette.muted, fontWeight: FontWeight.w700)),
                const SizedBox(width: 6),
                Switch.adaptive(
                  value: enabled,
                  onChanged: (value) => setState(() {
                    hoursTouched = true;
                    row['closed'] = !value;
                  }),
                ),
              ]),
              if (enabled)
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => pickTime(key, true),
                      icon: const Icon(Icons.login_rounded, size: 18),
                      label: Text('فتح ${s(row['open'], '09:00')}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => pickTime(key, false),
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: Text('إغلاق ${s(row['close'], '18:00')}'),
                    ),
                  ),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

class BranchEditorScreen extends StatefulWidget {
  final AdminRepository repository;
  final String partnerId;
  final Map<String, dynamic>? branch;

  const BranchEditorScreen({
    super.key,
    required this.repository,
    required this.partnerId,
    this.branch,
  });

  @override
  State<BranchEditorScreen> createState() => _BranchEditorScreenState();
}

class _BranchEditorScreenState extends State<BranchEditorScreen> {
  late final TextEditingController name;
  late final TextEditingController city;
  late final TextEditingController address;
  late String status;
  LatLng? location;
  bool saving = false;

  bool get editing => widget.branch != null;

  @override
  void initState() {
    super.initState();
    final bRow = widget.branch ?? const <String, dynamic>{};
    name = TextEditingController(text: s(bRow['name'], editing ? '' : 'فرع جديد'));
    city = TextEditingController(text: s(bRow['city']));
    address = TextEditingController(text: s(bRow['address']));
    status = s(bRow['status'], 'active');
    final lat = bRow['latitude'] is num ? (bRow['latitude'] as num).toDouble() : double.tryParse('${bRow['latitude'] ?? ''}');
    final lng = bRow['longitude'] is num ? (bRow['longitude'] as num).toDouble() : double.tryParse('${bRow['longitude'] ?? ''}');
    if (lat != null && lng != null) location = LatLng(lat, lng);
  }

  @override
  void dispose() {
    name.dispose();
    city.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> pickLocation() async {
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(builder: (_) => BranchLocationPickerScreen(initial: location)),
    );
    if (picked != null && mounted) setState(() => location = picked);
  }

  Future<void> save() async {
    if (saving) return;
    if (name.text.trim().length < 2) {
      showAdminSnack(context, 'أدخل اسم الفرع.', error: true);
      return;
    }
    setState(() => saving = true);
    try {
      if (editing) {
        await widget.repository.updateBranch(
          s(widget.branch!['id']),
          name: name.text.trim(),
          city: city.text.trim(),
          address: address.text.trim(),
          status: status,
          latitude: location?.latitude,
          longitude: location?.longitude,
          clearLatitude: location == null,
          clearLongitude: location == null,
        );
      } else {
        await widget.repository.createBranch(
          widget.partnerId,
          name: name.text.trim(),
          city: city.text.trim(),
          address: address.text.trim(),
          latitude: location?.latitude,
          longitude: location?.longitude,
        );
      }
      if (!mounted) return;
      showAdminSnack(context, editing ? 'تم تحديث الفرع.' : 'تم إنشاء الفرع.');
      Navigator.pop(context, true);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'تعديل الفرع' : 'إضافة فرع')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الفرع')),
          const SizedBox(height: 12),
          TextField(controller: city, decoration: const InputDecoration(labelText: 'المدينة')),
          const SizedBox(height: 12),
          TextField(controller: address, minLines: 2, maxLines: 3, decoration: const InputDecoration(labelText: 'العنوان')),
          const SizedBox(height: 12),
          if (editing)
            DropdownButtonFormField<String>(
              initialValue: {'active', 'suspended', 'closed'}.contains(status) ? status : 'active',
              decoration: const InputDecoration(labelText: 'حالة الفرع'),
              items: const [
                DropdownMenuItem(value: 'active', child: Text('فعال')),
                DropdownMenuItem(value: 'suspended', child: Text('معلق')),
                DropdownMenuItem(value: 'closed', child: Text('مغلق')),
              ],
              onChanged: (value) => setState(() => status = value ?? status),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('الموقع على الخريطة', style: TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(
                  location == null
                      ? 'لم يتم تحديد موقع.'
                      : '${location!.latitude.toStringAsFixed(6)}, ${location!.longitude.toStringAsFixed(6)}',
                  textDirection: TextDirection.ltr,
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(onPressed: pickLocation, icon: const Icon(Icons.map_outlined), label: const Text('تحديد على الخريطة')),
                if (location != null)
                  TextButton.icon(onPressed: () => setState(() => location = null), icon: const Icon(Icons.location_off_outlined), label: const Text('إزالة الموقع')),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: saving ? null : save,
            icon: saving
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.save_outlined),
            label: Text(saving ? 'جارٍ الحفظ...' : 'حفظ الفرع'),
          ),
        ],
      ),
    );
  }
}

class BranchLocationPickerScreen extends StatefulWidget {
  final LatLng? initial;
  const BranchLocationPickerScreen({super.key, this.initial});

  @override
  State<BranchLocationPickerScreen> createState() => _BranchLocationPickerScreenState();
}

class _BranchLocationPickerScreenState extends State<BranchLocationPickerScreen> {
  late LatLng selected = widget.initial ?? const LatLng(36.5024, 40.7477);
  late bool chosen = widget.initial != null;
  bool locating = false;
  final mapController = MapController();
  @override void dispose(){mapController.dispose();super.dispose();}
  Future<void> locate() async {
    if(locating)return;setState(()=>locating=true);
    try{final p=await locateJovx(maximumAccuracy:100);if(!mounted)return;setState((){selected=LatLng(p.latitude,p.longitude);chosen=true;});mapController.move(selected,16);}
    catch(e){if(mounted)showJovxLocationError(context,e);}
    finally{if(mounted)setState(()=>locating=false);}
  }
  Future<void> enterCoordinates() async {
    final lat=TextEditingController(text:chosen?'${selected.latitude}':''),lng=TextEditingController(text:chosen?'${selected.longitude}':'');
    String error='';
    final point=await showDialog<LatLng>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setLocal)=>AlertDialog(title:const Text('إدخال إحداثيات الفرع'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:lat,keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),decoration:const InputDecoration(labelText:'خط العرض Latitude')),TextField(controller:lng,keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),decoration:const InputDecoration(labelText:'خط الطول Longitude')),if(error.isNotEmpty)Text(error)]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),FilledButton(onPressed:(){final a=double.tryParse(lat.text.trim()),b=double.tryParse(lng.text.trim());if(!validCoordinates(a,b)){setLocal(()=>error='أدخل إحداثيات صحيحة: العرض ±90 والطول ±180.');return;}Navigator.pop(ctx,LatLng(a!,b!));},child:const Text('اعتماد'))])));
    // Dialog controllers are disposed after the closing animation.
    await Future<void>.delayed(const Duration(milliseconds:300));lat.dispose();lng.dispose();
    if(point!=null&&mounted){setState((){selected=point;chosen=true;});mapController.move(point,16);}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحديد موقع الفرع'),actions:[IconButton(onPressed:locating?null:locate,tooltip:'موقعي الحالي',icon:const Icon(Icons.my_location)),IconButton(onPressed:enterCoordinates,tooltip:'إدخال الإحداثيات',icon:const Icon(Icons.edit_location_alt_outlined))]),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: selected,
              initialZoom: widget.initial == null ? 12 : 15,
              onTap: (_, point) => setState(() {selected = point;chosen=true;}),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.jovx.admin',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: selected,
                    width: 48,
                    height: 48,
                    child: const Icon(Icons.location_pin, color: AdminPalette.danger, size: 46),
                  ),
                ],
              ),
            ],
          ),
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: 16,
            child: SafeArea(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(
                      chosen ? '${selected.latitude.toStringAsFixed(6)}, ${selected.longitude.toStringAsFixed(6)}' : 'اضغط موقع الفرع على الخريطة أو أدخل إحداثياته',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: chosen && !locating ? () => Navigator.pop(context, selected) : null,
                      icon: const Icon(Icons.check),
                      label: const Text('اعتماد الموقع'),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
