import 'partner_gifts_screen.dart';
import 'frozen_points_screen.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/access/admin_feature_visibility.dart';
import '../../data/admin_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../partner_contact_phone/presentation/partner_contact_phone_screen.dart';
import '../partner_contact_phone/presentation/partner_contact_phone_strings.dart';
import '../partner_registration/domain/partner_registration.dart';
import '../partner_registration/partner_registration_providers.dart';
import '../partner_registration/presentation/partner_registration_controller.dart';
import '../partner_registration/presentation/partner_registration_strings.dart';
import '../partners_list/domain/partners_list.dart';
import '../partners_list/partners_list_providers.dart';
import '../partners_list/presentation/partners_list_controller.dart';
import '../partners_list/presentation/partners_list_strings.dart';
import '../../widgets/admin_widgets.dart';
import 'partner_topup_requests_screen.dart';
import '../partner_ratings/presentation/partner_ratings_moderation_screen.dart';
import '../partner_logo_review/presentation/logo_review_screen.dart';
import '../partner_logo_review/presentation/logo_review_strings.dart';
import '../product_review/presentation/product_review_screen.dart';
import '../product_review/presentation/product_review_strings.dart';
import '../partner_ratings/presentation/partner_ratings_strings.dart';
import '../partner_ratings/presentation/rating_reasons_screen.dart';

const _ratingsStrings = PartnerRatingsStrings();
const _registrationStrings = PartnerRegistrationStrings();
const _listStrings = PartnersListStrings();

class PartnersScreen extends StatefulWidget {
  final AdminRepository repository;

  /// A status to start on ('pending_approval', 'active', 'suspended', 'terminated').
  final String initialStatus;

  /// The add-partner data source; defaults to the one in the app's provider scope.
  final PartnerRegistrationRepository? registration;

  /// The list's data source (Spring); defaults to the one in the provider scope.
  final PartnersListRepository? partnersList;

  /// Shows the entry to the partner product review; the server still decides.
  final bool canReviewProducts;

  const PartnersScreen({
    super.key,
    required this.repository,
    this.canReviewProducts = false,
    this.initialStatus = '',
    this.registration,
    this.partnersList,
  });

  @override
  State<PartnersScreen> createState() => PartnersScreenState();
}

class PartnersScreenState extends State<PartnersScreen> {
  final search = TextEditingController();
  Timer? _searchTimer;
  late final PartnersListController list;

  @override
  void initState() {
    super.initState();
    final container = widget.partnersList == null || widget.registration == null
        ? ProviderScope.containerOf(context, listen: false)
        : null;
    list = PartnersListController(
      widget.partnersList ?? container!.read(partnersListRepositoryProvider),
      widget.registration ?? container!.read(partnerRegistrationRepositoryProvider),
    )..addListener(_changed);
    list.status = _statusOf(widget.initialStatus);
    list.load();
  }

  static PartnerStatus? _statusOf(String value) => switch (value) {
    'pending_approval' || 'pending' => PartnerStatus.pending,
    'active' => PartnerStatus.active,
    'suspended' => PartnerStatus.suspended,
    'terminated' => PartnerStatus.terminated,
    _ => null,
  };

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(covariant PartnersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatus == widget.initialStatus) return;
    unawaited(list.filterByStatus(_statusOf(widget.initialStatus)));
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    search.dispose();
    list.dispose();
    super.dispose();
  }

  Future<void> load() => list.load();

  void _debouncedSearch(String text) {
    _searchTimer?.cancel();
    list.searchPending();
    _searchTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(list.search(text));
    });
  }

  void clearFilters() {
    search.clear();
    _searchTimer?.cancel();
    list.query = '';
    list.status = null;
    unawaited(list.load(resetPage: true));
  }

  Future<void> _activate(ListedPartner partner) async {
    final failure = await list.activate(partner.id);
    if (!mounted) return;
    if (failure == null) {
      showAdminSnack(context, _listStrings.activated);
    } else {
      showAdminSnack(context, _listStrings.activationFailure(failure), error: true);
    }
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
    final contactPhone = TextEditingController();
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
                const SizedBox(height: 12),
                TextField(
                  controller: contactPhone,
                  keyboardType: TextInputType.phone,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: PartnerContactPhoneStrings.addLabel,
                    helperText: PartnerContactPhoneStrings.addHelper,
                    helperMaxLines: 3,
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
        contactPhone: contactPhone.text,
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

  Widget _statusChoice(PartnerStatus? value, String label) => ChoiceChip(
    label: Text(label),
    selected: list.status == value,
    onSelected: (_) => unawaited(list.filterByStatus(value)),
  );

  Widget _filtersPanel() {
    final filtersActive = search.text.trim().isNotEmpty || list.status != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(
              controller: search,
              textInputAction: TextInputAction.search,
              onChanged: _debouncedSearch,
              onSubmitted: (text) {
                _searchTimer?.cancel();
                unawaited(list.search(text));
              },
              decoration: const InputDecoration(
                labelText: 'ابحث عن شريك',
                hintText: 'الاسم أو الهاتف',
                prefixIcon: Icon(Icons.search),
              ),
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
    if (list.page <= 1 && !list.hasMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 90),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton.filledTonal(
            tooltip: 'الصفحة السابقة',
            onPressed: list.page > 1 && !list.loading ? list.previousPage : null,
            icon: const Icon(Icons.chevron_right),
          ),
          Expanded(
            child: Text(
              'صفحة ${list.page}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'الصفحة التالية',
            onPressed: list.hasMore && !list.loading ? list.nextPage : null,
            icon: const Icon(Icons.chevron_left),
          ),
        ],
      ),
    );
  }

  Future<void> _editContactPhone(ListedPartner partner) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => PartnerContactPhoneScreen(
        partnerId: partner.id,
        partnerName: partner.name,
        onSaved: (phone) => list.contactPhoneChanged(partner.id, phone),
      ),
    ),
  );

  void _showDetails(ListedPartner partner) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                partner.name,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              if (partner.ownerName.isNotEmpty) Text('المالك: ${partner.ownerName}'),
              if (partner.phone.isNotEmpty)
                Text('الهاتف: ${partner.phone}', textDirection: TextDirection.ltr),
              Text('الحالة: ${_listStrings.status(partner.status)}'),
              if (partner.discountPercent != null)
                Text('الخصم الأدنى: ${partner.discountPercent}%'),
              Text('عدد المتاجر: ${partner.storeCount}'),
              Text(
                PartnerContactPhoneStrings.summary(partner.contactPhone),
                key: ValueKey('partner-contact-phone-${partner.id}'),
              ),
              const SizedBox(height: 8),
              Text(_listStrings.tierHint),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  unawaited(_editContactPhone(partner));
                },
                icon: const Icon(Icons.chat_outlined),
                label: const Text(PartnerContactPhoneStrings.entry),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _partnerCard(ListedPartner partner) {
    final busy = list.isActivating(partner.id);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => _showDetails(partner),
        leading: const CircleAvatar(child: Icon(Icons.storefront_outlined)),
        title: Text(partner.name, style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text([
              if (partner.ownerName.isNotEmpty) partner.ownerName,
              if (partner.discountPercent != null) 'خصم ${partner.discountPercent}%',
            ].join(' · ')),
            const SizedBox(height: 4),
            AdminStatusChip(
              partner.status.wire.toLowerCase(),
              label: _listStrings.status(partner.status),
            ),
          ],
        ),
        trailing: partner.status == PartnerStatus.pending
            ? FilledButton.tonal(
                onPressed: busy ? null : () => _activate(partner),
                child: busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_listStrings.activate),
              )
            : const Icon(Icons.chevron_left),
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
          if (AdminFeatureVisibility.partnerGifts) OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerGiftsScreen(repository: widget.repository))), icon: const Icon(Icons.card_giftcard), label: const Text('هدايا الشركاء الشهرية')),
          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PartnerTopupRequestsScreen(repository: widget.repository))), icon: const Icon(Icons.account_balance_wallet_outlined), label: const Text('طلبات شحن محافظ الشركاء')),
          OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>PartnerTopupRequestsScreen(repository:widget.repository,returnsMode:true))),icon:const Icon(Icons.assignment_return_outlined),label:const Text('طلبات استرجاع النقاط')),
          OutlinedButton.icon(onPressed:()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>FrozenPointsScreen(repository:widget.repository))),icon:const Icon(Icons.lock_clock_outlined),label:const Text('أرصدة الحسابات المتوقفة')),
          OutlinedButton.icon(
            key: const Key('open-logo-review'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LogoReviewScreen())),
            icon: const Icon(Icons.image_search_outlined),
            label: const Text(LogoReviewStrings.entry),
          ),
          if (widget.canReviewProducts)
            OutlinedButton.icon(
              key: const Key('open-product-review'),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProductReviewScreen())),
              icon: const Icon(Icons.rate_review_outlined),
              label: const Text(ProductReviewStrings.entry),
            ),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PartnerRatingsModerationScreen())), icon: const Icon(Icons.star_outline_rounded), label: Text(_ratingsStrings.entryRatings))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RatingReasonsScreen())), icon: const Icon(Icons.list_alt_outlined), label: Text(_ratingsStrings.entryReasons))),
          ]),
          FilledButton.icon(
            onPressed: list.loading || list.failure != null ? null : create,
            icon: const Icon(Icons.add_business),
            label: const Text('إضافة شريك'),
          ),
          const SizedBox(height: 8),
          _filtersPanel(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _statusChoice(null, 'الكل'),
                for (final status in const [
                  PartnerStatus.pending,
                  PartnerStatus.active,
                  PartnerStatus.suspended,
                  PartnerStatus.terminated,
                ])
                  _statusChoice(status, _listStrings.status(status)),
              ],
            ),
          ),
          if (list.failure != null)
            Column(
              children: [
                Text(_listStrings.loadFailure(list.failure!)),
                TextButton(
                  onPressed: list.loading ? null : load,
                  child: Text(_listStrings.retry),
                ),
              ],
            ),
          if (list.loading) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(),
          ],
          const SizedBox(height: 10),
          if (!list.loading && list.failure == null && list.items.isEmpty)
            EmptyState(_listStrings.empty)
          else
            ...list.items.map(_partnerCard),
          _pagination(),
        ],
      ),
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
