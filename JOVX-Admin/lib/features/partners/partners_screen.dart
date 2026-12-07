import 'partner_gifts_screen.dart';
import 'frozen_points_screen.dart';
import '../records/source_records_screen.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/network/admin_api.dart';
import '../../core/platform/admin_media_picker.dart';
import '../../core/utils/admin_utils.dart';
import '../../data/admin_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../partner_registration/domain/partner_registration.dart';
import '../partner_registration/partner_registration_providers.dart';
import '../partner_registration/presentation/partner_registration_controller.dart';
import '../partner_registration/presentation/partner_registration_strings.dart';
import '../../widgets/admin_widgets.dart';
import 'partner_edit_screen.dart';
import 'partner_topup_requests_screen.dart';
import 'partner_image_crop_screen.dart';
import 'partner_member_preview_screen.dart';
import 'partner_offer_editor_screen.dart';
import 'partner_staff_editor_screen.dart';
import 'partner_store_admin_screen.dart';
import '../partner_ratings/presentation/partner_ratings_moderation_screen.dart';
import '../partner_ratings/presentation/partner_ratings_strings.dart';
import '../partner_ratings/presentation/rating_reasons_screen.dart';

const _ratingsStrings = PartnerRatingsStrings();
const _registrationStrings = PartnerRegistrationStrings();

class PartnersScreen extends StatefulWidget {
  final AdminRepository repository;
  final List<Map<String, dynamic>>? initialRows;
  final String initialStatus;
  final bool recordsOnly;

  /// The add-partner data source; defaults to the one in the app's provider scope.
  final PartnerRegistrationRepository? registration;

  const PartnersScreen({
    super.key,
    required this.repository,
    this.initialRows,
    this.initialStatus = '',
    this.recordsOnly = false,
    this.registration,
  });

  @override
  State<PartnersScreen> createState() => PartnersScreenState();
}

class PartnersScreenState extends State<PartnersScreen> {
  static const categories = <String>[
    'الطعام',
    'الصحة',
    'الجمال',
    'التعليم',
    'الهواتف',
    'التسوق',
    'الخدمات',
  ];

  List<Map<String, dynamic>> rows = const [];
  Map<String, dynamic> summary = const {};
  Map<String, dynamic> meta = const {};
  Map<String, dynamic> permissions = const {};
  final search = TextEditingController();
  final city = TextEditingController();
  String statusFilter = '';
  String categoryFilter = '';
  String sort = 'newest';
  int page = 1;
  bool loading = true;
  Timer? _searchTimer;
  int _revision = 0;
  String loadError = '';
  Map<String,Map<String,dynamic>> giftSummary = {};
  Set<String> overdueGiftPartners = {};
  String giftError = '';

  bool get canCreatePartner => b(permissions['can_create_partner']);

  @override
  void initState() {
    super.initState();
    statusFilter =
        const {
          '',
          'active',
          'suspended',
          'terminated',
          'pending_approval',
          'draft',
        }.contains(widget.initialStatus)
        ? widget.initialStatus
        : '';
    if (widget.initialRows != null) {
      rows = widget.initialRows!;
      loading = false;
    }
    load();
  }

  @override
  void didUpdateWidget(covariant PartnersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus == widget.initialStatus) return;
    statusFilter = widget.initialStatus;
    unawaited(load(resetPage: true));
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    search.dispose();
    city.dispose();
    super.dispose();
  }

  void _debouncedSearch(String _) {
    _searchTimer?.cancel();
    _revision++;
    setState(() {
      loading = true;
      rows = const [];
      meta = const {};
      loadError = '';
    });
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) load(resetPage: true);
    });
  }

  Future<void> load({bool resetPage = false}) async {
    if (!mounted) return;
    _searchTimer?.cancel();
    final revision = ++_revision;
    if (resetPage) {
      page = 1;
      rows = const [];
      meta = const {};
    }
    if (mounted) setState(() => loading = true);
    try {
      final result = await widget.repository.partners(
        q: search.text,
        status: statusFilter,
        category: categoryFilter,
        city: city.text,
        sort: sort,
        page: page,
      );
      if (!mounted || revision != _revision) return;
      loadError = '';
      rows = mapList(result['rows']);
      summary = mapOf(result['summary']);
      meta = mapOf(result['meta']);
      permissions = mapOf(result['permissions']);
      try {
        final gifts = await widget.repository.partnerGifts();
        if (!mounted || revision != _revision) return;
        giftSummary = {for(final r in mapList(gifts['rows'])) s(r['partner_id']): r};
        overdueGiftPartners = (gifts['overdue_partner_ids'] as List? ?? []).map((id)=>id.toString()).toSet();
        giftError = '';
      } catch (_) {
        if (!mounted || revision != _revision) return;
        giftSummary = {}; overdueGiftPartners = {};
        giftError = 'تعذر تحديث متابعة هدايا الشركاء. أعد التحديث للتحقق من التأخير.';
      }
    } catch (error) {
      if (mounted && revision == _revision) {
        loadError = error is AdminApiException
            ? adminErrorText(error)
            : 'تعذر تحميل الشركاء. حاول مجددًا.';
      }
    } finally {
      if (mounted && revision == _revision) setState(() => loading = false);
    }
  }

  void clearFilters() {
    search.clear();
    city.clear();
    statusFilter = '';
    categoryFilter = '';
    sort = 'newest';
    load(resetPage: true);
  }

  bool _weakPin(String value) {
    if (RegExp(r'^(\d)\1{5}$').hasMatch(value)) return true;
    return const {
      '123456',
      '654321',
      '000000',
      '111111',
      '222222',
      '333333',
      '444444',
      '555555',
      '666666',
      '777777',
      '888888',
      '999999',
    }.contains(value);
  }

  Future<void> create() async {
    final controller = PartnerRegistrationController(
      widget.registration ??
          ProviderScope.containerOf(context).read(partnerRegistrationRepositoryProvider),
    );
    try {
      await _createWith(controller);
    } finally {
      controller.dispose();
    }
  }

  Future<void> _createWith(PartnerRegistrationController controller) async {
    final RegistrationOptions options;
    try {
      options = await controller.options();
    } on PartnerRegistrationException catch (error) {
      if (mounted) showAdminSnack(context, _registrationStrings.failure(error.reason), error: true);
      return;
    }
    if (!mounted) return;
    final name = TextEditingController();
    final phone = TextEditingController();
    final temporaryPin = TextEditingController(
      text: (100000 + Random.secure().nextInt(900000)).toString(),
    );
    final discount = TextEditingController(text: '10');
    final addressDetails = TextEditingController();
    String? categoryId;
    String? cityId;
    String? addressId;

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('إضافة شريك'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'اسم الشريك'),
                ),
                const SizedBox(height: 14),
                const _PartnerDialogFieldLabel('التصنيف'),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: categoryId,
                  decoration: InputDecoration(hintText: _registrationStrings.pickCategory),
                  items: options.categories
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (value) => setDialog(() => categoryId = value),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'رقم هاتف الدخول',
                  ),
                ),
                const SizedBox(height: 14),
                const _PartnerDialogFieldLabel('الخصم الافتراضي'),
                const SizedBox(height: 6),
                TextField(
                  controller: discount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'أدخل نسبة الخصم',
                    suffixText: '%',
                  ),
                ),
                const SizedBox(height: 6),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.tune_outlined),
                  title: const Text(
                    'بيانات الدخول والتفاصيل',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'مُجهزة تلقائيًا ويمكن تعديلها عند الحاجة',
                  ),
                  children: [
                    const _PartnerDialogFieldLabel('PIN مؤقت من 6 أرقام'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: temporaryPin,
                      keyboardType: TextInputType.number,
                      textDirection: TextDirection.ltr,
                      maxLength: 6,
                      decoration: InputDecoration(
                        hintText: '000000',
                        counterText: '',
                        suffixIcon: IconButton(
                          tooltip: 'توليد PIN جديد',
                          onPressed: () => temporaryPin.text =
                              (100000 + Random.secure().nextInt(900000))
                                  .toString(),
                          icon: const Icon(Icons.casino_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'سيُطلب من الشريك تغيير هذا PIN إجباريًا عند أول دخول.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: cityId,
                      decoration: InputDecoration(labelText: _registrationStrings.city),
                      items: options.cities
                          .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                          .toList(),
                      onChanged: (value) => setDialog(() {
                        cityId = value;
                        addressId = null;
                      }),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      key: ValueKey('address-$cityId'),
                      initialValue: addressId,
                      decoration: InputDecoration(labelText: _registrationStrings.address),
                      items: (cityId == null ? const <AddressOption>[] : options.addressesOf(cityId!))
                          .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                          .toList(),
                      onChanged: (value) => setDialog(() => addressId = value),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: addressDetails,
                      decoration: InputDecoration(labelText: _registrationStrings.addressDetails),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('إنشاء الشريك'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    if (!RegExp(r'^\d{6}$').hasMatch(temporaryPin.text.trim())) {
      if (mounted) {
        showAdminSnack(context, 'PIN المؤقت يجب أن يكون 6 أرقام.', error: true);
      }
      return;
    }
    if (_weakPin(temporaryPin.text.trim())) {
      if (mounted) {
        showAdminSnack(
          context,
          'اختر PIN مؤقت أقوى وتجنب الأرقام المتكررة أو المتسلسلة.',
          error: true,
        );
      }
      return;
    }
    if (name.text.trim().length < 2) {
      if (mounted) showAdminSnack(context, 'أدخل اسم شريك صحيح.', error: true);
      return;
    }
    if (!RegExp(
      r'^(?:\+?963|0)?9\d{8}$',
    ).hasMatch(phone.text.replaceAll(RegExp(r'[\s-]'), ''))) {
      if (mounted) {
        showAdminSnack(context, 'أدخل رقم هاتف سوري صحيح.', error: true);
      }
      return;
    }
    final discountValue = double.tryParse(discount.text.trim());
    if (discountValue == null || discountValue < 0 || discountValue > 100) {
      if (mounted) {
        showAdminSnack(context, 'الخصم يجب أن يكون بين 0 و100%.', error: true);
      }
      return;
    }

    if (categoryId == null || cityId == null || addressId == null) {
      if (mounted) showAdminSnack(context, _registrationStrings.chooseAll, error: true);
      return;
    }

    var outcome = await controller.submit(
      NewPartner(
        name: name.text,
        categoryId: categoryId!,
        phone: phone.text.replaceAll(RegExp(r'[\s-]'), ''),
        pin: temporaryPin.text,
        discountPercent: discountValue,
        cityId: cityId!,
        addressId: addressId!,
        addressDetails: addressDetails.text,
      ),
    );
    final partnerName = name.text.trim();
    final loginPhone = phone.text.trim();
    final temp = temporaryPin.text.trim();
    // The PIN is only needed to hand it to the partner; nothing keeps it after this.
    temporaryPin.clear();
    while (outcome is RegistrationNotActivated) {
      if (!mounted) return;
      final reason = outcome.reason;
      final retry = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(_registrationStrings.notActivatedTitle(partnerName)),
          content: Text(
            _registrationStrings.notActivatedBody(_registrationStrings.failure(reason)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(_registrationStrings.close),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_registrationStrings.retryActivation),
            ),
          ],
        ),
      );
      if (retry != true) {
        if (mounted) unawaited(load());
        return;
      }
      outcome = await controller.retryActivation();
    }
    if (outcome is RegistrationFailed) {
      if (mounted) {
        showAdminSnack(context, _registrationStrings.failure(outcome.reason), error: true);
      }
      return;
    }
    {
      unawaited(load());
      if (!mounted) return;
      showAdminSnack(context, _registrationStrings.created(partnerName));
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('بيانات دخول الشريك'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'أرسل هذه البيانات للشريك. سيُجبر على إنشاء PIN دائم عند أول دخول.',
              ),
              const SizedBox(height: 16),
              SelectableText(
                'الهاتف: $loginPhone',
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 8),
              SelectableText(
                'PIN المؤقت: $temp',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Clipboard.setData(
                ClipboardData(
                  text: 'JOVX\nالهاتف: $loginPhone\nPIN المؤقت: $temp',
                ),
              ),
              icon: const Icon(Icons.copy),
              label: const Text('نسخ'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('تم'),
            ),
          ],
        ),
      );
    }
  }

  Widget _statusChoice(String value, String label, [dynamic count]) {
    final text = count == null ? label : '$label ${number(count)}';
    return ChoiceChip(
      label: Text(text),
      selected: statusFilter == value,
      onSelected: (_) {
        if (statusFilter == value) return;
        setState(() => statusFilter = value);
        unawaited(load(resetPage: true));
      },
    );
  }

  Widget _filtersPanel() {
    final advancedFiltersActive =
        city.text.trim().isNotEmpty ||
        statusFilter.isNotEmpty ||
        categoryFilter.isNotEmpty ||
        sort != 'newest';
    final filtersActive =
        search.text.trim().isNotEmpty || advancedFiltersActive;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(
              controller: search,
              textInputAction: TextInputAction.search,
              onChanged: _debouncedSearch,
              onSubmitted: (_) => load(resetPage: true),
              decoration: InputDecoration(
                labelText: 'ابحث عن شريك',
                hintText: 'الاسم أو الهاتف',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'بحث',
                  onPressed: () => load(resetPage: true),
                  icon: const Icon(Icons.arrow_back),
                ),
              ),
            ),
            const SizedBox(height: 4),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              leading: const Icon(Icons.tune_outlined),
              title: const Text(
                'فلترة وترتيب',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                advancedFiltersActive ? 'هناك فلاتر مفعّلة' : 'اختياري',
              ),
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 720;
                    final items = [
                      DropdownButtonFormField<String>(
                        key: ValueKey('category-$categoryFilter'),
                        isExpanded: true,
                        initialValue: categoryFilter,
                        decoration: const InputDecoration(labelText: 'التصنيف'),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('كل التصنيفات'),
                          ),
                          ...categories.map(
                            (x) => DropdownMenuItem(value: x, child: Text(x)),
                          ),
                        ],
                        onChanged: (value) {
                          categoryFilter = value ?? '';
                          load(resetPage: true);
                        },
                      ),
                      TextField(
                        controller: city,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => load(resetPage: true),
                        decoration: const InputDecoration(
                          labelText: 'المدينة',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                      ),
                      DropdownButtonFormField<String>(
                        key: ValueKey('sort-$sort'),
                        isExpanded: true,
                        initialValue: sort,
                        decoration: const InputDecoration(labelText: 'الترتيب'),
                        items: const [
                          DropdownMenuItem(
                            value: 'newest',
                            child: Text('الأحدث'),
                          ),
                          DropdownMenuItem(
                            value: 'oldest',
                            child: Text('الأقدم'),
                          ),
                          DropdownMenuItem(
                            value: 'operations_desc',
                            child: Text('أعلى عمليات'),
                          ),
                          DropdownMenuItem(
                            value: 'month_operations_desc',
                            child: Text('أعلى عمليات هذا الشهر'),
                          ),
                          DropdownMenuItem(
                            value: 'savings_desc',
                            child: Text('أعلى توفير'),
                          ),
                          DropdownMenuItem(
                            value: 'discount_desc',
                            child: Text('أعلى خصم'),
                          ),
                          DropdownMenuItem(
                            value: 'name_asc',
                            child: Text('الاسم أ-ي'),
                          ),
                        ],
                        onChanged: (value) {
                          sort = value ?? 'newest';
                          load(resetPage: true);
                        },
                      ),
                    ];
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: items
                            .map(
                              (child) => Expanded(
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    end: 8,
                                  ),
                                  child: child,
                                ),
                              ),
                            )
                            .toList(),
                      );
                    }
                    return Column(
                      children: items
                          .map(
                            (child) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: child,
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
            if (filtersActive)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: clearFilters,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: const Text('مسح البحث والفلاتر'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _pagination() {
    final current = i(meta['page'], page);
    final totalPages = i(meta['total_pages']);
    final total = i(meta['total_count']);
    if (totalPages <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 90),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filledTonal(
            tooltip: 'الصفحة السابقة',
            onPressed: current > 1
                ? () {
                    page = current - 1;
                    load();
                  }
                : null,
            icon: const Icon(Icons.chevron_right),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'صفحة $current من $totalPages · $total شريك',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'الصفحة التالية',
            onPressed: current < totalPages
                ? () {
                    page = current + 1;
                    load();
                  }
                : null,
            icon: const Icon(Icons.chevron_left),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        children: [
          if (!widget.recordsOnly) OutlinedButton.icon(onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerGiftsScreen(repository: widget.repository))); if(mounted) await load(); }, icon: const Icon(Icons.card_giftcard), label: const Text('هدايا الشركاء الشهرية')),
          if (giftError.isNotEmpty) Text(giftError, style: const TextStyle(color: Colors.orange)),
          if (!widget.recordsOnly) OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerTopupRequestsScreen(repository: widget.repository))), icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('طلبات شحن محافظ الشركاء')),
          if (!widget.recordsOnly) OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>PartnerTopupRequestsScreen(repository:widget.repository,returnsMode:true))),icon:const Icon(Icons.assignment_return_outlined),label:const Text('طلبات استرجاع النقاط')),
          if (!widget.recordsOnly) OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>FrozenPointsScreen(repository:widget.repository))),icon:const Icon(Icons.lock_clock_outlined),label:const Text('أرصدة الحسابات المتوقفة')),
          if (!widget.recordsOnly) Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PartnerRatingsModerationScreen())), icon: const Icon(Icons.star_outline_rounded), label: Text(_ratingsStrings.entryRatings))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RatingReasonsScreen())), icon: const Icon(Icons.list_alt_outlined), label: Text(_ratingsStrings.entryReasons))),
          ]),
          if (!widget.recordsOnly && canCreatePartner)
            FilledButton.icon(
              onPressed: loading || loadError.isNotEmpty ? null : create,
              icon: const Icon(Icons.add_business),
              label: const Text('إضافة شريك'),
            ),
          const SizedBox(height: 8),
          _filtersPanel(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _statusChoice('', 'الكل'),
                _statusChoice('pending_approval', 'بانتظار الموافقة'),
                _statusChoice('active', 'نشط'),
                _statusChoice('suspended', 'معلّق'),
                _statusChoice('terminated', 'منتهي'),
                _statusChoice('draft', 'مسودة'),
              ],
            ),
          ),
          if (loadError.isNotEmpty)
            Column(
              children: [
                Text(loadError),
                TextButton(
                  onPressed: loading ? null : load,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          if (loading) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 10),
          if (!loading && loadError.isEmpty && rows.isEmpty)
            const EmptyState('لا توجد نتائج مطابقة')
          else
            ...rows.map((partner) {
              final gift = giftSummary[s(partner['id'])];
              final overdue = overdueGiftPartners.contains(s(partner['id']));
              return Card(
                color: overdue ? Colors.red.shade50 : null,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => widget.recordsOnly
                          ? SourceRecordsScreen.partner(widget.repository, s(partner['id']), s(partner['name']))
                          : PartnerAdminDetailsScreen(
                          repository: widget.repository,
                          partner: partner,
                        ),
                      ),
                    );
                    await load();
                  },
                  leading: _PartnerAvatar(partner: partner),
                  title: Text(
                    s(partner['name']),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s(partner['category'], 'بدون تصنيف')} · خصم ${(d(partner['default_discount_bps']) / 100).toStringAsFixed(0)}%',
                      ),
                      const SizedBox(height: 4),
                      if(gift != null) Text('هدايا الشهر: ${gift['received']} / ٢'),
                      if(overdue) const Text('لم يستكمل هدايا الأشهر السابقة', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      AdminStatusChip(
                        s(partner['status']),
                        label: s(partner['status']) == 'pending_approval'
                            ? 'بانتظار الموافقة'
                            : null,
                      ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_left),
                ),
              );
            }),
          _pagination(),
        ],
      ),
    );
  }
}

class PartnerAdminDetailsScreen extends StatefulWidget {
  final AdminRepository repository;
  final Map<String, dynamic> partner;

  const PartnerAdminDetailsScreen({
    super.key,
    required this.repository,
    required this.partner,
  });

  @override
  State<PartnerAdminDetailsScreen> createState() => _PartnerAdminDetailsScreenState();
}

class _PartnerAdminDetailsScreenState extends State<PartnerAdminDetailsScreen> {
  late Map<String, dynamic> partner = widget.partner;
  List<Map<String, dynamic>> activity = const [];
  Map<String, dynamic> permissions = const {};
  bool imageBusy = false;
  bool insightsLoading = true;

  bool get canEditProfile => b(permissions['can_edit_profile']);
  bool get canManageImage => b(permissions['can_manage_image']);
  bool get canChangePartnerStatus => b(permissions['can_change_partner_status']);
  bool get canManageBranches => b(permissions['can_manage_branches']);
  bool get canManageOffers => b(permissions['can_manage_offers']);
  bool get canInviteStaff => b(permissions['can_invite_staff']);
  bool get canInviteOwner => b(permissions['can_invite_owner']);
  bool get canManageStaff => b(permissions['can_manage_staff']);
  bool get canChangeStaffPhone => b(permissions['can_change_staff_phone']);
  bool get canTerminate => b(permissions['can_terminate_partner']);
  bool get canResetPin => b(permissions['can_reset_staff_pin']);
  bool get canManageStore => b(permissions['can_manage_store']);

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final result = await widget.repository.partnerDetails(s(partner['id']));
      final next = mapOf(result['partner']);
      if (next.isNotEmpty) partner = next;
      activity = mapList(result['activity']);
      permissions = mapOf(result['permissions']);
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      insightsLoading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> editPartner() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerEditScreen(
          repository: widget.repository,
          partner: partner,
          canChangeStatus: canChangePartnerStatus,
          canTerminate: canTerminate,
        ),
      ),
    );
    if (changed == true) await reload();
  }

  Future<void> changeImage() async {
    if (imageBusy) return;
    String? path;
    try {
      path = await AdminMediaPicker.pickPartnerImage();
    } on PlatformException catch (error) {
      if (mounted) {
        showAdminSnack(
          context,
          error.code == 'PICKER_BUSY'
              ? 'منتقي الصور مفتوح بالفعل.'
              : 'تعذر فتح الصورة المختارة.',
          error: true,
        );
      }
      return;
    }
    if (path == null || path.trim().isEmpty || !mounted) return;

    final croppedPath = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerImageCropScreen(sourcePath: path!),
      ),
    );
    if (croppedPath == null || croppedPath.trim().isEmpty || !mounted) return;

    setState(() => imageBusy = true);
    try {
      await widget.repository.uploadPartnerImage(s(partner['id']), croppedPath);
      await reload();
      if (mounted) showAdminSnack(context, 'تم تحديث صورة الشريك.');
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  Future<void> deleteImage() async {
    if (imageBusy || s(partner['image_url']).isEmpty) return;
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('حذف صورة الشريك؟'),
            content: const Text('سيظهر البديل الافتراضي حتى ترفع صورة جديدة.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('حذف الصورة'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirm || !mounted) return;

    setState(() => imageBusy = true);
    try {
      await widget.repository.deletePartnerImage(s(partner['id']));
      await reload();
      if (mounted) showAdminSnack(context, 'تم حذف صورة الشريك.');
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    } finally {
      if (mounted) setState(() => imageBusy = false);
    }
  }

  Future<void> editBranch([Map<String, dynamic>? branch]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => BranchEditorScreen(
          repository: widget.repository,
          partnerId: s(partner['id']),
          branch: branch,
        ),
      ),
    );
    if (changed == true) await reload();
  }

  Future<void> inviteStaff() async {
    var role = 'cashier';
    var branchId = '';
    var expiresHours = 168;
    final phone = TextEditingController();
    final note = TextEditingController();
    final branches = mapList(partner['branches']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: const Text('إنشاء حساب موظف مستقل'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('لكل كاشير هاتف وPIN خاصان به. لا تشارك بيانات حساب المالك. صلاحيات الكاشير: تأكيد شراء المنتجات وعرض عملياته فقط.'),
                const SizedBox(height:12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'الدور'),
                  items: [
                    if (canInviteOwner)
                      const DropdownMenuItem(value: 'owner', child: Text('مالك')),
                    const DropdownMenuItem(value: 'manager', child: Text('مدير')),
                    const DropdownMenuItem(value: 'cashier', child: Text('كاشير')),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialog(() => role = value);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: branchId,
                  decoration: InputDecoration(labelText: role == 'cashier' ? 'فرع الكاشير — مطلوب' : 'الفرع - اختياري'),
                  items: [
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('كل الفروع / بدون تحديد'),
                    ),
                    ...branches.map(
                      (branch) => DropdownMenuItem<String>(
                        value: s(branch['id']),
                        child: Text(s(branch['name'])),
                      ),
                    ),
                  ],
                  onChanged: (value) => setDialog(() => branchId = value ?? ''),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: role == 'cashier' ? 'هاتف الكاشير — مطلوب' : 'الهاتف - اختياري'),
                  onChanged: (_) => setDialog(() {}),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: expiresHours,
                  decoration: const InputDecoration(labelText: 'صلاحية كود الدعوة'),
                  items: const [
                    DropdownMenuItem(value: 24, child: Text('24 ساعة')),
                    DropdownMenuItem(value: 168, child: Text('7 أيام')),
                    DropdownMenuItem(value: 720, child: Text('30 يومًا')),
                  ],
                  onChanged: (value) => setDialog(() => expiresHours = value ?? 168),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: note,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'ملاحظة داخلية - اختياري'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              onPressed: role == 'cashier' && (branchId.isEmpty || phone.text.trim().isEmpty) ? null : () => Navigator.pop(context, true),
              child: const Text('إنشاء كود الحساب'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) {
      phone.dispose();
      note.dispose();
      return;
    }

    try {
      final result = await widget.repository.createStaffInvite(
        s(partner['id']),
        branchId: branchId.isEmpty ? null : branchId,
        role: role,
        phone: phone.text,
        expiresHours: expiresHours,
        note: note.text,
      );
      phone.dispose();
      note.dispose();
      if (!mounted) return;
      final code = s(result['activation_code']);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('كود الموظف'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('أرسل الكود للموظف. لن يظهر كاملًا مرة أخرى بعد إغلاق هذه النافذة.'),
              const SizedBox(height: 12),
              SelectableText(
                code,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () => Clipboard.setData(ClipboardData(text: code)),
              icon: const Icon(Icons.copy),
              label: const Text('نسخ'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('تم'),
            ),
          ],
        ),
      );
      await reload();
    } on AdminApiException catch (error) {
      phone.dispose();
      note.dispose();
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    }
  }

  Future<void> editStaff(Map<String, dynamic> staffRow) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerStaffEditorScreen(
          repository: widget.repository,
          staff: staffRow,
          branches: mapList(partner['branches']),
          canManageAssignment: canManageStaff,
          canChangePhone: canChangeStaffPhone,
          canSetActive: canManageStaff,
          canResetPin: canResetPin,
        ),
      ),
    );
    if (changed == true) await reload();
  }

  Future<void> revokeInvite(Map<String, dynamic> invite) async {
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('إلغاء دعوة الموظف؟'),
            content: const Text('سيتوقف كود الدعوة ولن يستطيع الموظف استخدامه بعد الآن.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('رجوع')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إلغاء الدعوة')),
            ],
          ),
        ) ??
        false;
    if (!confirm || !mounted) return;
    try {
      await widget.repository.revokeStaffInvite(s(invite['id']));
      await reload();
      if (mounted) showAdminSnack(context, 'تم إلغاء الدعوة.');
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    }
  }

  Future<void> setStaffActive(String staffId, bool active) async {
    try {
      await widget.repository.setStaffActive(staffId, active);
      await reload();
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    }
  }

  Future<void> addOffer() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerOfferEditorScreen(
          repository: widget.repository,
          partnerId: s(partner['id']),
          branches: mapList(partner['branches']),
        ),
      ),
    );
    if (changed == true) await reload();
  }

  Future<void> editOffer(Map<String, dynamic> offer) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerOfferEditorScreen(
          repository: widget.repository,
          partnerId: s(partner['id']),
          branches: mapList(partner['branches']),
          offer: offer,
        ),
      ),
    );
    if (changed == true) await reload();
  }

  Future<void> openPreview() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => PartnerMemberPreviewScreen(partner: partner)),
    );
  }

  Future<void> openStore() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => PartnerStoreAdminScreen(
          repository: widget.repository,
          partner: partner,
        ),
      ),
    );
    await reload();
  }

  Future<void> setOfferActive(Map<String, dynamic> offer, bool active) async {
    try {
      await widget.repository.updateOffer(
        s(offer['id']),
        i(offer['version'], 1),
        active: active,
      );
      await reload();
    } on AdminApiException catch (error) {
      if (mounted) showAdminSnack(context, adminErrorText(error), error: true);
    }
  }

  Widget _metricTile(String label, String value, IconData icon) {
    return Container(
      constraints: const BoxConstraints(minWidth: 145),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _metricsCard() {
    final m = mapOf(partner['metrics']);
    if (insightsLoading && m.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Row(
            children: [
              SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('تحميل أداء الشريك...'),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('أداء الشريك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _metricTile('كل العمليات', number(m['operations_count']), Icons.receipt_long_outlined),
                _metricTile('عمليات اليوم', number(m['today_operations_count']), Icons.today_outlined),
                _metricTile('عمليات هذا الشهر', number(m['month_operations_count']), Icons.calendar_month_outlined),
                _metricTile('إجمالي المبيعات', money(m['total_gross_syp']), Icons.payments_outlined),
                _metricTile('مبيعات الشهر', money(m['month_gross_syp']), Icons.calendar_view_month_outlined),
                _metricTile('توفير الأعضاء', money(m['total_savings_syp']), Icons.savings_outlined),
                _metricTile('توفير الشهر', money(m['month_savings_syp']), Icons.trending_down_outlined),
                _metricTile('عملاء فريدون', number(m['unique_members']), Icons.groups_outlined),
                _metricTile('عملاء الشهر', number(m['month_unique_members']), Icons.group_add_outlined),
                _metricTile('متوسط العملية', money(m['average_gross_syp']), Icons.analytics_outlined),
                _metricTile('طلبات المتجر', number(m['store_orders_count']), Icons.shopping_bag_outlined),
                _metricTile('طلبات مفتوحة', number(m['open_store_orders_count']), Icons.pending_actions_outlined),
                _metricTile('منتجات منشورة', number(m['published_products_count']), Icons.inventory_2_outlined),
                _metricTile('بانتظار المراجعة', number(m['pending_products_count']), Icons.fact_check_outlined),
              ],
            ),
            const SizedBox(height: 10),
            Text('آخر عملية: ${dateTimeText(m['last_transaction_at'])}'),
            Text('آخر طلب متجر: ${dateTimeText(m['last_store_order_at'])}'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final branches = mapList(partner['branches']);
    final staff = mapList(partner['staff']);
    final offers = mapList(partner['offers']);
    final invites = mapList(partner['staff_invites']);

    return Scaffold(
      appBar: AppBar(
        title: Text(s(partner['name'])),
        actions: [
          IconButton(
            tooltip: 'معاينة كما يراها العضو',
            onPressed: openPreview,
            icon: const Icon(Icons.visibility_outlined),
          ),
          if (canEditProfile)
            IconButton(
              tooltip: 'تعديل بيانات الشريك',
              onPressed: editPartner,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
          children: [
            _identityCard(),
            const SizedBox(height: 12),
            _metricsCard(),
            const SizedBox(height: 12),
            _section(
              'الفروع',
              branches
                  .map(
                    (branch) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: canManageBranches ? () => editBranch(branch) : null,
                      leading: const Icon(Icons.location_on_outlined),
                      title: Text(s(branch['name'])),
                      subtitle: Text(_branchSubtitle(branch)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AdminStatusChip(s(branch['status'])),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_left),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              canManageBranches ? () => editBranch() : null,
            ),
            const SizedBox(height: 12),
            _section(
              'حسابات الموظفين والكاشيرية',
              staff
                  .map((staffRow) {
                    final profile = mapOf(staffRow['profile']);
                    final account = mapOf(staffRow['auth_account']);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: (canManageStaff || canChangeStaffPhone || canResetPin) ? () => editStaff(staffRow) : null,
                      leading: Icon(
                        b(staffRow['active']) ? Icons.badge_outlined : Icons.person_off_outlined,
                      ),
                      title: Text(s(profile['full_name'], 'موظف')),
                      subtitle: Text(
                        '${_staffRole(s(staffRow['role']))} · '
                        '${s(account['normalized_phone'], s(profile['phone'], 'بدون هاتف'))}\n'
                        'آخر دخول: ${dateTimeText(account['last_login_at'])}',
                      ),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AdminStatusChip(b(staffRow['active']) ? 'active' : 'suspended'),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_left),
                        ],
                      ),
                    );
                  })
                  .toList(),
              canInviteStaff ? inviteStaff : null,
            ),
            if (invites.isNotEmpty) ...[
              const SizedBox(height: 12),
              _readOnlySection(
                'دعوات الموظفين',
                invites.map(_inviteTile).toList(),
              ),
            ],
            const SizedBox(height: 12),
            _section(
              'العروض',
              offers
                  .map(
                    (offer) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      onTap: canManageOffers ? () => editOffer(offer) : null,
                      leading: const Icon(Icons.local_offer_outlined),
                      title: Text(s(offer['name'])),
                      subtitle: Text(_offerSubtitle(offer)),
                      trailing: Switch(
                        value: b(offer['active']),
                        onChanged: canManageOffers ? (value) => setOfferActive(offer, value) : null,
                      ),
                    ),
                  )
                  .toList(),
              canManageOffers ? addOffer : null,
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                onTap: canManageStore ? openStore : null,
                leading: const Icon(Icons.storefront_outlined),
                title: const Text('متجر الشريك', style: TextStyle(fontWeight: FontWeight.w900)),
                subtitle: Text(
                  mapOf(partner['store_seller']).isEmpty
                      ? 'لا يوجد متجر مربوط — اضغط للتفعيل'
                      : 'الحالة: ${statusArabic(s(mapOf(partner['store_seller'])['status']))} · '
                        'استلام ${b(mapOf(partner['store_seller'])['pickup_enabled']) ? 'مفعّل' : 'متوقف'}',
                ),
                trailing: canManageStore ? const Icon(Icons.chevron_left) : const Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _identityCard() {
    final imageUrl = s(partner['image_url']);
    final description = s(partner['description']);
    final phone = s(partner['phone']);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 190,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _PartnerCover(partner: partner),
                if (canManageImage)
                  PositionedDirectional(
                  start: 12,
                  end: 12,
                  bottom: 12,
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: imageBusy ? null : changeImage,
                          icon: imageBusy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.photo_camera_back_outlined),
                          label: Text(imageUrl.isEmpty ? 'إضافة وقص صورة' : 'تغيير / قص الصورة'),
                        ),
                      ),
                      if (imageUrl.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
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
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s(partner['name']),
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${s(partner['category'], 'بدون تصنيف')} · '
                            '${_benefitSummary(partner)}',
                          ),
                        ],
                      ),
                    ),
                    AdminStatusChip(s(partner['status'])),
                  ],
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(description, maxLines: 4, overflow: TextOverflow.ellipsis),
                ],
                if (phone.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 18),
                      const SizedBox(width: 6),
                      Text(phone, textDirection: TextDirection.ltr),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                if (canEditProfile)
                  FilledButton.icon(
                    onPressed: editPartner,
                    icon: const Icon(Icons.edit_note_outlined),
                    label: const Text('تعديل بيانات الشريك'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> children, VoidCallback? add) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                ),
                if (add != null) IconButton.filledTonal(onPressed: add, icon: const Icon(Icons.add)),
              ],
            ),
            if (children.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('لا يوجد'),
              )
            else
              ...children,
          ],
        ),
      ),
    );
  }

  Widget _readOnlySection(String title, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _inviteTile(Map<String, dynamic> invite) {
    final status = s(invite['status']);
    final expiry = dateTimeText(invite['expires_at']);
    final cancellable = canInviteStaff && (status == 'active' || status == 'processing');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.mark_email_unread_outlined),
      title: Text('${_staffRole(s(invite['role']))} · ${s(invite['expected_phone'], 'بدون هاتف محدد')}'),
      subtitle: Text(
        'الحالة: ${statusArabic(status)} · ينتهي: $expiry'
        '${s(invite['note']).isEmpty ? '' : '\n${s(invite['note'])}'}',
      ),
      isThreeLine: s(invite['note']).isNotEmpty,
      trailing: cancellable
          ? IconButton(
              tooltip: 'إلغاء الدعوة',
              onPressed: () => revokeInvite(invite),
              icon: const Icon(Icons.cancel_outlined),
            )
          : null,
    );
  }

  String _offerSubtitle(Map<String, dynamic> offer) {
    final parts = <String>[
      '${(d(offer['discount_bps']) / 100).toStringAsFixed(0)}%',
      if (i(offer['min_bill_syp']) > 0) 'حد أدنى ${money(offer['min_bill_syp'])}',
      if (offer['max_discount_syp'] != null) 'أقصى خصم ${money(offer['max_discount_syp'])}',
      if (offer['usage_limit_per_member'] != null) '${i(offer['usage_limit_per_member'])} مرة/عضو',
      if (offer['starts_at'] != null) 'من ${dateText(offer['starts_at'])}',
      if (offer['ends_at'] != null) 'حتى ${dateText(offer['ends_at'])}',
    ];
    final branchId = s(offer['branch_id']);
    if (branchId.isEmpty) {
      parts.add('كل الفروع');
    } else {
      final found = mapList(partner['branches']).where((row) => s(row['id']) == branchId).toList();
      parts.add(found.isEmpty ? 'فرع محدد' : s(found.first['name']));
    }
    return parts.join(' · ');
  }

  String _benefitSummary(Map<String, dynamic> row) {
    if (s(row['benefit_type']) == 'perk') {
      return s(row['benefit_description'], 'ميزة خاصة');
    }
    return '${(d(row['default_discount_bps']) / 100).toStringAsFixed(0)}% خصم';
  }

  String _branchSubtitle(Map<String, dynamic> branch) {
    final parts = <String>[
      if (s(branch['city']).isNotEmpty) s(branch['city']),
      if (s(branch['address']).isNotEmpty) s(branch['address']),
      if (branch['latitude'] != null && branch['longitude'] != null) 'موقع محدد',
    ];
    return parts.isEmpty ? 'لا توجد تفاصيل موقع' : parts.join(' · ');
  }

  String _staffRole(String role) {
    return switch (role) {
      'owner' => 'مالك',
      'manager' => 'مدير',
      'cashier' => 'كاشير',
      _ => role.isEmpty ? 'موظف' : role,
    };
  }
}

class _PartnerAvatar extends StatelessWidget {
  final Map<String, dynamic> partner;
  const _PartnerAvatar({required this.partner});

  @override
  Widget build(BuildContext context) {
    final url = s(partner['image_url']);
    if (!_validHttps(url)) {
      return const CircleAvatar(child: Icon(Icons.storefront_outlined));
    }
    return CircleAvatar(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      foregroundImage: NetworkImage(url),
      child: const Icon(Icons.storefront_outlined),
    );
  }
}

class _PartnerDialogFieldLabel extends StatelessWidget {
  final String text;

  const _PartnerDialogFieldLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}

class _PartnerCover extends StatelessWidget {
  final Map<String, dynamic> partner;
  const _PartnerCover({required this.partner});

  @override
  Widget build(BuildContext context) {
    final url = s(partner['image_url']);
    if (!_validHttps(url)) return _fallback(context);
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _fallback(context),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return _fallback(context, loading: true);
      },
    );
  }

  Widget _fallback(BuildContext context, {bool loading = false}) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : const Icon(Icons.storefront_rounded, size: 70),
      ),
    );
  }
}

bool _validHttps(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}
