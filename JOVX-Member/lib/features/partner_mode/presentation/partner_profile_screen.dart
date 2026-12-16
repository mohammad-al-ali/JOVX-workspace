import '../../../core/widgets/jovx_snack.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/platform/native_image_picker.dart';
import '../../../core/widgets/jovx_cached_network_image.dart';
import '../data/partner_repository.dart';
import '../domain/partner_contact_phone_repository.dart';
import '../domain/partner_models.dart';
import '../domain/partner_profile_models.dart';
import 'partner_contact_phone_controller.dart';
import 'partner_contact_phone_section.dart';
import 'partner_visual.dart';
import '../../../core/widgets/jovx_dialogs.dart';
import '../../../core/design/jovx_spacing.dart';

class PartnerProfileScreen extends StatefulWidget {
  final PartnerRepository repository;
  final bool embedded;

  /// The partner's contact phone (the number customers use on WhatsApp). The
  /// section shows only with a repository and for the partner owner. Partner
  /// sign-in is still on the legacy system, so nobody passes a repository
  /// until it moves to Spring.
  final PartnerContactPhoneRepository? contactPhoneRepository;

  /// The signed-in account is the partner owner (assignment role `owner`, as
  /// the dashboard decides). Employees never see the contact phone section.
  final bool isOwner;

  const PartnerProfileScreen({
    super.key,
    required this.repository,
    this.embedded = false,
    this.contactPhoneRepository,
    this.isOwner = false,
  });

  @override
  State<PartnerProfileScreen> createState() => _PartnerProfileScreenState();
}

class _PartnerProfileScreenState extends State<PartnerProfileScreen> {
  final picker = const NativeImagePicker();

  PartnerProfileData? data;
  bool loading = true;
  bool saving = false;
  bool imageBusy = false;
  bool locationBusy = false;
  bool hoursDirty = false;
  String error = '';

  final description = TextEditingController();
  final phone = TextEditingController();
  final whatsapp = TextEditingController();
  final instagram = TextEditingController();
  final facebook = TextEditingController();
  final website = TextEditingController();
  final city = TextEditingController();
  final address = TextEditingController();

  PartnerContactPhoneController? contactPhone;

  Map<String, PartnerProfileDayHours> hours = {};
  double? latitude;
  double? longitude;

  static const dayNames = <String, String>{
    'sat': 'السبت',
    'sun': 'الأحد',
    'mon': 'الاثنين',
    'tue': 'الثلاثاء',
    'wed': 'الأربعاء',
    'thu': 'الخميس',
    'fri': 'الجمعة',
  };

  @override
  void initState() {
    super.initState();
    final contactRepository = widget.contactPhoneRepository;
    if (contactRepository != null && widget.isOwner) {
      contactPhone = PartnerContactPhoneController(
        repository: contactRepository,
        isOwner: widget.isOwner,
      )..load();
    }
    load();
  }

  @override
  void dispose() {
    contactPhone?.dispose();
    description.dispose();
    phone.dispose();
    whatsapp.dispose();
    instagram.dispose();
    facebook.dispose();
    website.dispose();
    city.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = data == null;
        error = '';
      });
    }
    try {
      final next = await widget.repository.profile();
      if (!mounted) return;
      _apply(next);
    } on JovxApiException catch (e) {
      if (mounted) setState(() => error = partnerErrorText(e));
    } catch (_) {
      if (mounted) setState(() => error = 'تعذر تحميل ملف الشريك.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _apply(PartnerProfileData next) {
    data = next;
    description.text = next.description;
    phone.text = next.phone;
    whatsapp.text = next.whatsapp;
    instagram.text = next.instagramUrl;
    facebook.text = next.facebookUrl;
    website.text = next.websiteUrl;
    city.text = next.branch.city;
    address.text = next.branch.address;
    hours = Map<String, PartnerProfileDayHours>.from(next.openingHours);
    latitude = next.branch.latitude;
    longitude = next.branch.longitude;
    hoursDirty = false;
    error = '';
    setState(() {});
  }

  Future<void> save() async {
    if (saving || data == null) return;
    saving = true;
    error = '';
    setState(() {});

    try {
      final opening = hoursDirty
          ? <String, dynamic>{
              for (final entry in hours.entries)
                if (entry.value.toJsonOrNull() != null)
                  entry.key: entry.value.toJsonOrNull(),
            }
          : null;

      final next = await widget.repository.updateProfile(
        description: description.text.trim(),
        phone: phone.text.trim(),
        whatsapp: whatsapp.text.trim(),
        instagramUrl: instagram.text.trim(),
        facebookUrl: facebook.text.trim(),
        websiteUrl: website.text.trim(),
        city: city.text.trim(),
        address: address.text.trim(),
        openingHours: opening,
      );

      if (!mounted) return;
      _apply(next);
      showJovxSnack(context, 'تم حفظ ملف الشريك.');
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر حفظ ملف الشريك.';
    } finally {
      saving = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> uploadImage() async {
    if (imageBusy) return;
    String? image;
    try {
      image = await picker.pickJpegDataUri(
        square: false,
        maxBytes: 1800000,
        maxDimension: 1600,
      );
    } on NativeImagePickerException {
      if (mounted) {
        setState(() => error = 'تعذر فتح معرض الصور أو تجهيز الصورة.');
      }
      return;
    }
    if (image == null || image.isEmpty) return;

    imageBusy = true;
    error = '';
    setState(() {});
    try {
      await widget.repository.uploadProfileImage(image);
      await load();
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر رفع صورة الشريك.';
    } finally {
      imageBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> deleteImage() async {
    if (imageBusy || data?.imageUrl.isEmpty != false) return;
    final approved = await showJovxConfirm(context, title: 'حذف صورة الشريك؟', body: 'ستختفي الصورة من صفحة الشريك العامة.', confirmText: 'حذف الصورة', cancelText: 'رجوع');
    if (approved != true) return;

    imageBusy = true;
    error = '';
    setState(() {});
    try {
      await widget.repository.deleteProfileImage();
      await load();
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر حذف صورة الشريك.';
    } finally {
      imageBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> useCurrentLocation() async {
    if (locationBusy) return;
    locationBusy = true;
    error = '';
    setState(() {});

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw const _LocationDenied();
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      await widget.repository.updateLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
      latitude = position.latitude;
      longitude = position.longitude;
      if (mounted) {
        setState(() {});
        showJovxSnack(context, 'تم تحديث موقع الفرع.');
      }
    } on _LocationDenied {
      error = 'اسمح للتطبيق بالوصول للموقع لتحديد مكان الفرع.';
    } on JovxApiException catch (e) {
      error = partnerErrorText(e);
    } catch (_) {
      error = 'تعذر تحديد الموقع الحالي.';
    } finally {
      locationBusy = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> openMap() async {
    final lat = latitude;
    final lon = longitude;
    if (lat == null || lon == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lon',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final current = data;
    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Text('ملف الشريك'),
              actions: [
                IconButton(
                  tooltip: 'تحديث',
                  onPressed: loading ? null : load,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
      body: loading && current == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                PartnerScreenIntro(
                  trailing: widget.embedded
                      ? IconButton(
                          tooltip: 'تحديث الملف',
                          onPressed: loading ? null : load,
                          icon: const Icon(Icons.refresh, color: Colors.white),
                        )
                      : null,
                  eyebrow: 'ملف الشريك',
                  title: 'كيف يراك أعضاء JOVX',
                  subtitle:
                      'حدّث الصورة والوصف والتواصل والموقع والدوام. البيانات الرسمية تبقى محمية.',
                  icon: Icons.store_mall_directory_rounded,
                ),
                const SizedBox(height: 14),
                if (error.isNotEmpty) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (current != null) ...[
                  _imageHeader(current),
                  const SizedBox(height: 14),
                  _officialInfo(current),
                  const SizedBox(height: 14),
                  _publicInfo(),
                  const SizedBox(height: 14),
                  if (contactPhone case final controller?) ...[
                    PartnerContactPhoneSection(controller: controller),
                    const SizedBox(height: 14),
                  ],
                  _locationCard(),
                  const SizedBox(height: 14),
                  _hoursCard(),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: saving ? null : save,
                    icon: saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: const Text('حفظ الملف العام'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _imageHeader(PartnerProfileData current) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: current.imageUrl.isNotEmpty
                ? JovxCachedNetworkImage(
                    url: current.imageUrl,
                    fit: BoxFit.contain,
                    cacheWidth: 1200,
                    networkWidth: 1440,
                    errorBuilder: _imagePlaceholder,
                  )
                : _imagePlaceholder(),
          ),
          Padding(
            padding: const EdgeInsets.all(JovxSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: imageBusy ? null : uploadImage,
                    icon: const Icon(Icons.photo_camera_back_outlined),
                    label: Text(
                      current.imageUrl.isEmpty ? 'إضافة صورة' : 'تغيير الصورة',
                    ),
                  ),
                ),
                if (current.imageUrl.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'حذف الصورة',
                    onPressed: imageBusy ? null : deleteImage,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.storefront_outlined, size: 68)),
    );
  }

  Widget _officialInfo(PartnerProfileData current) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(JovxSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_outlined),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    current.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(current.category.isEmpty ? 'شريك JOVX' : current.category),
            const Divider(height: 24),
            Row(
              children: [
                const Expanded(child: Text('خصم العضوية الرسمي')),
                Text(
                  formatDiscountBps(current.defaultDiscountBps),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'الاسم الرسمي والتصنيف والخصم تتحكم بها إدارة JOVX ولا يمكن للشريك تغييرها.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _publicInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'المعلومات العامة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'وصف الشريك',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'رقم الهاتف',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: whatsapp,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'واتساب',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: instagram,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'Instagram URL',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: facebook,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'Facebook URL',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: website,
              keyboardType: TextInputType.url,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'الموقع الإلكتروني',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _locationCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'العنوان والموقع',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: city,
              decoration: const InputDecoration(
                labelText: 'المدينة',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: address,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'العنوان',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (latitude != null && longitude != null)
              Text(
                'الموقع محفوظ: ${latitude!.toStringAsFixed(5)}, ${longitude!.toStringAsFixed(5)}',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.center,
              )
            else
              const Text(
                'لم يتم تحديد موقع الفرع على الخريطة بعد.',
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: locationBusy ? null : useCurrentLocation,
              icon: locationBusy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location),
              label: const Text('استخدام موقعي الحالي كموقع الفرع'),
            ),
            if (latitude != null && longitude != null)
              TextButton.icon(
                onPressed: openMap,
                icon: const Icon(Icons.map_outlined),
                label: const Text('فتح الموقع على الخريطة'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _hoursCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'أوقات الدوام',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...PartnerProfileData.dayKeys.map(_dayRow),
          ],
        ),
      ),
    );
  }

  Widget _dayRow(String day) {
    final value = hours[day] ?? const PartnerProfileDayHours.unset();
    final mode = !value.configured
        ? 'unset'
        : value.closed
        ? 'closed'
        : 'open';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 72,
                child: Text(
                  dayNames[day] ?? day,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: mode,
                  decoration: const InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'unset', child: Text('غير محدد')),
                    DropdownMenuItem(value: 'open', child: Text('مفتوح')),
                    DropdownMenuItem(value: 'closed', child: Text('مغلق')),
                  ],
                  onChanged: (next) {
                    if (next == null) return;
                    hoursDirty = true;
                    setState(() {
                      hours[day] = switch (next) {
                        'open' => value.copyWith(
                          configured: true,
                          closed: false,
                        ),
                        'closed' => value.copyWith(
                          configured: true,
                          closed: true,
                        ),
                        _ => const PartnerProfileDayHours.unset(),
                      };
                    });
                  },
                ),
              ),
            ],
          ),
          if (mode == 'open') ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const SizedBox(width: 72),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(day, true),
                    child: Text('فتح ${value.open}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _pickTime(day, false),
                    child: Text('إغلاق ${value.close}'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _pickTime(String day, bool isOpen) async {
    final value = hours[day] ?? const PartnerProfileDayHours.unset();
    final raw = isOpen ? value.open : value.close;
    final parts = raw.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
    final selected = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (selected == null) return;
    final formatted =
        '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}';
    hoursDirty = true;
    setState(() {
      hours[day] = value.copyWith(
        configured: true,
        closed: false,
        open: isOpen ? formatted : value.open,
        close: isOpen ? value.close : formatted,
      );
    });
  }
}

class _LocationDenied implements Exception {
  const _LocationDenied();
}
