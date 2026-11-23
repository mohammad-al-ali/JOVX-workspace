import '../../../core/storage/session_store.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/jovx_api.dart';
import '../../../core/design/jovx_colors.dart';
import '../../../core/utils/jovx_currency.dart';
import '../../../core/widgets/catalog_product_image.dart';
import '../../delivery/data/delivery_repository.dart';
import '../../delivery/domain/delivery_models.dart';
import '../data/grocery_repository.dart';
import '../domain/grocery_models.dart';
import '../domain/grocery_checkout_rules.dart';
import 'grocery_orders_screen.dart';
import '../../../core/design/jovx_radius.dart';
import '../../../core/design/jovx_spacing.dart';

class GroceryStoreScreen extends StatefulWidget {
  const GroceryStoreScreen({super.key});

  @override
  State<GroceryStoreScreen> createState() => _GroceryStoreScreenState();
}

class _GroceryStoreScreenState extends State<GroceryStoreScreen> {
  final GroceryRepository repository = GroceryRepository();
  final TextEditingController search = TextEditingController();
  final Map<String, double> cart = <String, double>{};

  GroceryCatalog? catalog;
  bool loading = true;
  String error = '';
  String selectedCategory = '';
  int _loadEpoch = 0;
  bool _requestRunning = false;

  void _accountChanged() {
    _loadEpoch++;
    _requestRunning = false;
    catalog = null;
    cart.clear();
    if (mounted) unawaited(_load());
  }

  @override
  void initState() {
    super.initState();
    catalog = repository.cachedCatalog;
    SessionManager.instance.addMemberIdentityListener(_accountChanged);
    _load();
  }

  @override
  void dispose() {
    SessionManager.instance.removeMemberIdentityListener(_accountChanged);
    _loadEpoch++;
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_requestRunning) return;
    _requestRunning = true;
    final epoch = ++_loadEpoch;
    bool current() => mounted && epoch == _loadEpoch;
    setState(() {
      loading = true;
      error = '';
    });
    try {
      final next = await repository.catalog();
      if (!current()) return;
      setState(() {
        catalog = next;
        loading = false;
      });
    } on JovxApiException catch (e) {
      if (!current()) return;
      setState(() {
        error = _errorText(e.code);
        loading = false;
      });
    } catch (_) {
      if (!current()) return;
      setState(() {
        error = 'تعذر تحميل دكان الحارة.';
        loading = false;
      });
    } finally {
      if (epoch == _loadEpoch) _requestRunning = false;
    }
  }

  List<GroceryProduct> get _products {
    final rows = catalog?.products ?? const <GroceryProduct>[];
    final query = search.text.trim().toLowerCase();
    return rows.where((product) {
      if (selectedCategory.isNotEmpty && product.categoryId != selectedCategory) {
        return false;
      }
      if (query.isNotEmpty &&
          !'${product.nameAr} ${product.descriptionAr}'.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  int get _cartLines => cart.values.where((v) => v > 0).length;

  int get _cartTotal {
    final products = {for (final p in catalog?.products ?? const <GroceryProduct>[]) p.id: p};
    var result = 0.0;
    for (final entry in cart.entries) {
      final product = products[entry.key];
      if (product == null) continue;
      result += product.effectivePriceSyp * entry.value;
    }
    return result.round();
  }

  void _changeQuantity(GroceryProduct product, double delta) {
    if (loading || error.isNotEmpty) return;
    final current = cart[product.id] ?? 0;
    var next = current + delta;
    if (next < 0) next = 0;
    if (next > product.availableQuantity) next = product.availableQuantity;
    if (next <= 0.0001) {
      cart.remove(product.id);
    } else {
      cart[product.id] = _roundQty(next);
    }
    setState(() {});
  }

  Future<void> _openCart() async {
    if (loading || error.isNotEmpty || cart.isEmpty || catalog?.available != true) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => GroceryCartScreen(
          catalog: catalog!,
          initialCart: Map<String, double>.from(cart),
          repository: repository,
        ),
      ),
    );
    if (result == true && mounted) {
      cart.clear();
      setState(() {});
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const GroceryOrdersScreen()),
      );
      if (mounted) await _load();
    } else if (mounted) {
      // Checkout may have discovered stock changes while the cart was open.
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = catalog;
    final products = _products;
    return Scaffold(
      backgroundColor: JovxColors.paleCanvas,
      appBar: AppBar(
        titleSpacing: 4,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('دكان الحارة', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(
              loading
                  ? 'احتياجات البيت اليومية'
                  : current?.available == true
                      ? 'مفتوح للطلبات'
                      : current?.store?.active == true
                          ? 'مفاجأة قريباً'
                          : 'قريبًا',
              style: const TextStyle(fontSize: 11, color: JovxColors.gray),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'طلباتي',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const GroceryOrdersScreen()),
            ),
            icon: const Icon(Icons.receipt_long_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: loading && current == null
            ? ListView(
                physics: AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: 220),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : error.isNotEmpty && current == null
                ? _StateList(
                    icon: Icons.cloud_off_outlined,
                    title: 'تعذر فتح الدكان',
                    body: error,
                    action: 'إعادة المحاولة',
                    onPressed: _load,
                  )
                : current == null || current.store == null
                    ? const _StateList(
                        icon: Icons.storefront_outlined,
                        title: 'الدكان غير مجهز بعد',
                        body: 'ارجع لاحقًا بعد اكتمال الإعداد.',
                      )
                    : !current.available
                        ? _StateList(
                            icon: Icons.lock_clock_outlined,
                            title: 'مفاجأة قريباً، دكان الحارة',
                            body: current.store!.active
                                ? 'نجهّز لكم مفاجأة جديدة. ترقّبونا!'
                                : 'نحن نجهز الدكان قبل التشغيل.',
                            action: 'تحديث',
                            onPressed: _load,
                          )
                        : CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                                sliver: SliverList(
                                  delegate: SliverChildListDelegate([
                                    if (loading) const LinearProgressIndicator(),
                                    if (error.isNotEmpty) TextButton.icon(
                                      onPressed: _load, icon: const Icon(Icons.refresh),
                                      label: const Text('تعذر تحديث المخزون، اضغط للمحاولة'),
                                    ),
                                    const _GroceryHero(),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: search,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        hintText: 'شو ناقص البيت؟',
                                        prefixIcon: const Icon(Icons.search),
                                        suffixIcon: search.text.isEmpty
                                            ? null
                                            : IconButton(
                                                onPressed: () {
                                                  search.clear();
                                                  setState(() {});
                                                },
                                                icon: const Icon(Icons.close),
                                              ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(18),
                                          borderSide: BorderSide.none,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      height: 44,
                                      child: ListView.separated(
                                        scrollDirection: Axis.horizontal,
                                        itemCount: current.categories.length + 1,
                                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                                        itemBuilder: (context, index) {
                                          final all = index == 0;
                                          final item = all ? null : current.categories[index - 1];
                                          final selected = all
                                              ? selectedCategory.isEmpty
                                              : selectedCategory == item!.id;
                                          return ChoiceChip(
                                            selected: selected,
                                            label: Text(all ? 'الكل' : item!.nameAr),
                                            onSelected: (_) => setState(() {
                                              selectedCategory = all ? '' : item!.id;
                                            }),
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'احتياجات البيت',
                                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                                          ),
                                        ),
                                        Text(
                                          '${products.length} منتج',
                                          style: const TextStyle(
                                            color: JovxColors.gray,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                  ]),
                                ),
                              ),
                              if (products.isEmpty)
                                const SliverToBoxAdapter(
                                  child: Padding(
                                    padding: EdgeInsets.all(28),
                                    child: Center(child: Text('ما لقينا منتجات بهالبحث.')),
                                  ),
                                )
                              else
                                SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
                                  sliver: SliverGrid(
                                    gridDelegate:
                                        SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: MediaQuery.sizeOf(context).width < 350 ||
                                              MediaQuery.textScalerOf(context).scale(14) > 21
                                          ? 1
                                          : MediaQuery.sizeOf(context).width >= 720 ? 3 : 2,
                                      mainAxisSpacing: 12,
                                      crossAxisSpacing: 12,
                                      mainAxisExtent: 350 + max(0.0,
                                          MediaQuery.textScalerOf(context).scale(14) - 14) * 10,
                                    ),
                                    delegate: SliverChildBuilderDelegate(
                                      (context, index) {
                                        final product = products[index];
                                        return _GroceryProductCard(
                                          product: product,
                                          quantity: cart[product.id] ?? 0,
                                          categoryCode: _categoryCode(product.categoryId),
                                          onAdd: () => _changeQuantity(product, product.quantityStep),
                                          onRemove: () => _changeQuantity(product, -product.quantityStep),
                                        );
                                      },
                                      childCount: products.length,
                                    ),
                                  ),
                                ),
                            ],
                          ),
      ),
      bottomNavigationBar: _cartLines == 0
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: FilledButton(
                onPressed: loading || error.isNotEmpty ? null : _openCart,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  backgroundColor: JovxColors.evergreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.white.withValues(alpha: .16),
                      child: Text(
                        '$_cartLines',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('عرض السلة', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    Text(
                      JovxCurrency.formatWithUnit(_cartTotal),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  String _categoryCode(String id) {
    for (final c in catalog?.categories ?? const <GroceryCategory>[]) {
      if (c.id == id) return c.code;
    }
    return '';
  }
}

class GroceryCartScreen extends StatefulWidget {
  final GroceryCatalog catalog;
  final Map<String, double> initialCart;
  final GroceryRepository repository;

  const GroceryCartScreen({
    super.key,
    required this.catalog,
    required this.initialCart,
    required this.repository,
  });

  @override
  State<GroceryCartScreen> createState() => _GroceryCartScreenState();
}

class _GroceryCartScreenState extends State<GroceryCartScreen> {
  final DeliveryRepository deliveryRepository = DeliveryRepository();
  late final Map<String, double> cart;

  final name = TextEditingController();
  final phone = TextEditingController();
  final city = TextEditingController(text: 'الحسكة');
  final area = TextEditingController();
  final street = TextEditingController();
  final note = TextEditingController();

  List<JovxSavedAddress> addresses = const [];
  static const substitutionPolicy = 'no_substitution';
  bool loadingAddresses = true;
  bool submitting = false;
  bool quotingDelivery = false;
  GroceryDeliveryQuote? deliveryQuote;
  List<Map<String, dynamic>> deliveryOptions = const [];
  Timer? _quoteDebounce;
  int _quoteGeneration = 0;
  String error = '';
  String? _checkoutIdempotencyKey;
  static const _checkoutKeyPref = 'grocery_checkout_pending_key_v1';
  static const _checkoutFingerprintPref = 'grocery_checkout_pending_fingerprint_v1';

  String _checkoutFingerprint(
    List<Map<String, dynamic>> items,
    Map<String, dynamic> address,
  ) {
    final normalizedItems = items
        .map((row) => <String, dynamic>{
              'product_id': row['product_id'],
              'quantity': row['quantity'],
            })
        .toList(growable: false)
      ..sort((a, b) => '${a['product_id']}'.compareTo('${b['product_id']}'));
    return jsonEncode({
      'items': normalizedItems,
      'substitution_policy': substitutionPolicy,
      'address': {
        'phone': address['phone'],
        'city': address['city'],
        'area': address['area'],
        'street': address['street'],
        'requested_delivery_before': address['requested_delivery_before'],
      },
    });
  }

  Future<String> _checkoutKeyFor(
    List<Map<String, dynamic>> items,
    Map<String, dynamic> address,
  ) async {
    final fingerprint = _checkoutFingerprint(items, address);
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedFingerprint = prefs.getString(_checkoutFingerprintPref);
      final storedKey = prefs.getString(_checkoutKeyPref);
      if (storedFingerprint == fingerprint && storedKey != null && storedKey.isNotEmpty) {
        _checkoutIdempotencyKey = storedKey;
        return storedKey;
      }
      final key = 'grocery-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(999999)}';
      await prefs.setString(_checkoutFingerprintPref, fingerprint);
      await prefs.setString(_checkoutKeyPref, key);
      _checkoutIdempotencyKey = key;
      return key;
    } catch (_) {
      // Persistence is a recovery enhancement. In-memory reuse still protects
      // retries in this open checkout if local storage is temporarily unavailable.
      return _checkoutIdempotencyKey ??=
          'grocery-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(999999)}';
    }
  }

  Future<void> _clearCheckoutKey() async {
    _checkoutIdempotencyKey = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_checkoutKeyPref);
      await prefs.remove(_checkoutFingerprintPref);
    } catch (_) {
      // A stale persisted key is safe: it is fingerprint-scoped and server-idempotent.
    }
  }

  @override
  void initState() {
    super.initState();
    cart = Map<String, double>.from(widget.initialCart);
    _loadAddresses();
  }

  @override
  void dispose() {
    _quoteDebounce?.cancel();
    name.dispose();
    phone.dispose();
    city.dispose();
    area.dispose();
    street.dispose();
    note.dispose();
    super.dispose();
  }

  Map<String, GroceryProduct> get _productMap => {
        for (final p in widget.catalog.products) p.id: p,
      };

  List<MapEntry<GroceryProduct, double>> get _lines {
    final products = _productMap;
    return cart.entries
        .where((e) => e.value > 0 && products.containsKey(e.key))
        .map((e) => MapEntry(products[e.key]!, e.value))
        .toList(growable: false);
  }

  int get _subtotal => _lines.fold<int>(
        0,
        (sum, line) => sum + (line.key.effectivePriceSyp * line.value).round(),
      );

  int get _regularTotal => _lines.fold<int>(
        0,
        (sum, line) => sum + (line.key.listPriceSyp * line.value).round(),
      );

  int get _savings => max(0, _regularTotal - _subtotal);
  int get _deliveryFee => deliveryQuote?.available == true ? deliveryQuote!.feeSyp : 0;
  int get _grandTotal => _subtotal + _deliveryFee;

  List<String> get _deliveryCities {
    final values = canonicalDeliveryCities(deliveryOptions);
    return values;
  }

  List<String> get _deliveryAreas {
    final values = canonicalDeliveryAreas(deliveryOptions, city.text);
    return values;
  }

  String _quoteFingerprint() => '${city.text.trim().toLowerCase()}|${area.text.trim().toLowerCase()}|$_subtotal';

  void _scheduleDeliveryQuote() {
    _quoteDebounce?.cancel();
    if (city.text.trim().isEmpty || area.text.trim().isEmpty) {
      _quoteGeneration++;
      if (mounted) setState(() => deliveryQuote = null);
      return;
    }
    _quoteDebounce = Timer(const Duration(milliseconds: 350), () {
      _refreshDeliveryQuote();
    });
  }

  Future<GroceryDeliveryQuote?> _refreshDeliveryQuote({bool showErrors = false}) async {
    final cityValue = city.text.trim();
    final areaValue = area.text.trim();
    if (cityValue.isEmpty || areaValue.isEmpty) {
      _quoteGeneration++;
      if (mounted) setState(() { deliveryQuote = null; quotingDelivery = false; });
      return null;
    }
    final generation = ++_quoteGeneration;
    final fingerprint = _quoteFingerprint();
    if (mounted) setState(() => quotingDelivery = true);
    try {
      final quote = await widget.repository.deliveryQuote(
        city: cityValue,
        area: areaValue,
        subtotalSyp: _subtotal,
      );
      if (!mounted) return quote;
      if (generation != _quoteGeneration || fingerprint != _quoteFingerprint()) return null;
      setState(() {
        deliveryQuote = quote;
        quotingDelivery = false;
        if (showErrors) {
          if (!quote.available) {
            error = quote.reason == 'ZONE_NOT_AVAILABLE'
                ? 'التوصيل غير متاح لهذه المنطقة حاليًا.'
                : quote.reason == 'STORE_CLOSED'
                    ? 'دكان الحارة لا يستقبل طلبات حاليًا.'
                    : 'تحقق من المدينة والمنطقة.';
          } else if (!quote.meetsMinimum) {
            error = 'الحد الأدنى للطلب ${JovxCurrency.formatWithUnit(quote.minOrderSyp)}.';
          }
        }
      });
      return quote;
    } on JovxApiException catch (e) {
      if (mounted && generation == _quoteGeneration && fingerprint == _quoteFingerprint()) {
        setState(() {
          quotingDelivery = false;
          deliveryQuote = null;
          if (showErrors) error = _errorText(e.code);
        });
      }
      return null;
    } catch (_) {
      if (mounted && generation == _quoteGeneration && fingerprint == _quoteFingerprint()) {
        setState(() { quotingDelivery = false; deliveryQuote = null; });
      }
      return null;
    }
  }

  Future<void> _loadAddresses() async {
    try {
      final results = await Future.wait<dynamic>([
        deliveryRepository.addresses(),
        widget.repository.deliveryOptions(),
      ]);
      if (!mounted) return;
      addresses = results[0] as List<JovxSavedAddress>;
      deliveryOptions = results[1] as List<Map<String, dynamic>>;
      final cities = _deliveryCities;
      if (cities.isNotEmpty && !cities.any((x) => x.toLowerCase() == city.text.trim().toLowerCase())) {
        city.text = cities.first;
        area.clear();
      }
      if (addresses.isNotEmpty) {
        final picked = addresses.firstWhere((a) => a.isDefault, orElse: () => addresses.first);
        final supported = deliveryOptions.any((x) =>
          '${x['city'] ?? ''}'.trim().toLowerCase() == picked.city.trim().toLowerCase() &&
          '${x['area'] ?? ''}'.trim().toLowerCase() == picked.area.trim().toLowerCase());
        if (supported) _useAddress(picked, refresh: false);
      }
    } catch (_) {
      // Manual address entry remains available if saved addresses/options fail.
    } finally {
      if (mounted) {
        setState(() => loadingAddresses = false);
        _scheduleDeliveryQuote();
      }
    }
  }

  void _useAddress(JovxSavedAddress value, {bool refresh = true}) {
    name.text = value.recipientName;
    phone.text = value.phone;
    city.text = value.city;
    area.text = value.area;
    street.text = value.street;
    note.text = value.note;
    if (refresh && mounted) setState(() {});
    _scheduleDeliveryQuote();
  }

  void _change(GroceryProduct product, double delta) {
    final current = cart[product.id] ?? 0;
    var next = current + delta;
    if (next < 0) next = 0;
    if (next > product.availableQuantity) next = product.availableQuantity;
    if (next <= 0.0001) {
      cart.remove(product.id);
    } else {
      cart[product.id] = _roundQty(next);
    }
    setState(() {});
    _scheduleDeliveryQuote();
  }

  Future<String> _stockFailureText() async {
    // Run only after a definitive reservation failure, never before an
    // idempotent retry: a previously accepted order may own the last stock.
    try {
      final current = await widget.repository.catalog();
      final products = {for (final p in current.products) p.id: p};
      final shortages = <String>[];
      for (final line in _lines) {
        final available = products[line.key.id]?.availableQuantity ?? 0;
        if (line.value > available + .0001) {
          shortages.add(available <= 0
              ? '${line.key.nameAr}: غير متوفر حاليًا.'
              : '${line.key.nameAr}: المتاح ${_qtyText(available)} فقط.');
        }
      }
      if (shortages.isNotEmpty) {
        return '${shortages.join('\n')}\nارجع للمنتجات لتحديث المتاح وتعديل السلة.';
      }
    } catch (_) {
      // A catalogue outage must not hide the original reservation error.
    }
    return _errorText('insufficient_available_stock');
  }

  Future<void> _submit() async {
    if (submitting) return;
    if (_lines.isEmpty) {
      setState(() => error = 'السلة فارغة.');
      return;
    }
    if (phone.text.trim().isEmpty || city.text.trim().isEmpty || area.text.trim().isEmpty || street.text.trim().isEmpty) {
      setState(() => error = 'أدخل رقم الهاتف والمدينة والمنطقة والعنوان.');
      return;
    }
    if (!isValidDeliveryPhone(phone.text)) {
      setState(() => error = 'رقم الهاتف غير صالح.');
      return;
    }
    setState(() {
      submitting = true;
      error = '';
    });
    final quote = await _refreshDeliveryQuote(showErrors: true);
    if (quote == null || !quote.available || !quote.meetsMinimum) {
      if (mounted) setState(() => submitting = false);
      return;
    }
    final items = _lines
        .map((line) => {
              'product_id': line.key.id,
              'quantity': line.value,
              'note': '',
            })
        .toList(growable: false);
    final address = <String, dynamic>{
      'name': name.text.trim(),
      'recipient_name': name.text.trim(),
      'phone': phone.text.trim(),
      'city': city.text.trim(),
      'area': area.text.trim(),
      'street': street.text.trim(),
      'note': note.text.trim(),
    };
    final key = await _checkoutKeyFor(items, address);
    try {
      try {
        await widget.repository.createOrder(
          items: items,
          address: address,
          substitutionPolicy: substitutionPolicy,
          idempotencyKey: key,
        );
      } on JovxApiException catch (e) {
        if (e.code != 'NETWORK_TIMEOUT' && e.code != 'NETWORK_ERROR') {
          await _clearCheckoutKey();
          rethrow;
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await widget.repository.createOrder(
          items: items,
          address: address,
          substitutionPolicy: substitutionPolicy,
          idempotencyKey: key,
        );
      }
      await _clearCheckoutKey();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.check_circle, color: JovxColors.emerald, size: 42),
          title: const Text('تم إرسال طلبك'),
          content: const Text(
            'صار الطلب عند فريق دكان الحارة. تابع حالة الطلب من شاشة طلباتي.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('تمام'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } on JovxApiException catch (e) {
      if (!mounted) return;
      final message = e.code == 'insufficient_available_stock'
          ? await _stockFailureText()
          : _errorText(e.code);
      if (!mounted) return;
      setState(() => error = message);
    } catch (_) {
      if (!mounted) return;
      setState(() => error = 'تعذر إرسال الطلب. حاول مرة ثانية.');
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: JovxColors.paleCanvas,
      appBar: AppBar(title: const Text('سلة دكان الحارة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
        children: [
          ..._lines.map(
            (line) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CartLine(
                product: line.key,
                quantity: line.value,
                onAdd: () => _change(line.key, line.key.quantityStep),
                onRemove: () => _change(line.key, -line.key.quantityStep),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _SummaryCard(subtotal: _subtotal, savings: _savings, quote: deliveryQuote, loadingQuote: quotingDelivery),
          const SizedBox(height: 18),
          const Text('عنوان التوصيل', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (loadingAddresses)
            const LinearProgressIndicator()
          else if (addresses.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: addresses.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final item = addresses[index];
                  return ActionChip(
                    avatar: Icon(item.isDefault ? Icons.home : Icons.location_on_outlined),
                    label: Text('${item.label} · ${item.area}'),
                    onPressed: () => _useAddress(item),
                  );
                },
              ),
            ),
          const SizedBox(height: 10),
          _Field(controller: name, label: 'اسم المستلم'),
          _Field(controller: phone, label: 'رقم الهاتف', keyboardType: TextInputType.phone),
          Row(
            children: [
              Expanded(
                child: _deliveryCities.isEmpty
                    ? _Field(controller: city, label: 'المدينة', onChanged: (_) => _scheduleDeliveryQuote())
                    : DropdownButtonFormField<String>(
                        initialValue: _deliveryCities.any((x) => x.toLowerCase() == city.text.trim().toLowerCase())
                            ? _deliveryCities.firstWhere((x) => x.toLowerCase() == city.text.trim().toLowerCase())
                            : null,
                        decoration: const InputDecoration(labelText: 'المدينة'),
                        items: _deliveryCities.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(growable: false),
                        onChanged: (value) {
                          city.text = value ?? '';
                          if (!_deliveryAreas.any((x) => x.toLowerCase() == area.text.trim().toLowerCase())) area.clear();
                          setState(() {});
                          _scheduleDeliveryQuote();
                        },
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _deliveryAreas.isEmpty
                    ? _Field(controller: area, label: 'المنطقة', onChanged: (_) => _scheduleDeliveryQuote())
                    : DropdownButtonFormField<String>(
                        initialValue: _deliveryAreas.any((x) => x.toLowerCase() == area.text.trim().toLowerCase())
                            ? _deliveryAreas.firstWhere((x) => x.toLowerCase() == area.text.trim().toLowerCase())
                            : null,
                        decoration: const InputDecoration(labelText: 'المنطقة'),
                        items: _deliveryAreas.map((x) => DropdownMenuItem(value: x, child: Text(x))).toList(growable: false),
                        onChanged: (value) {
                          area.text = value ?? '';
                          setState(() {});
                          _scheduleDeliveryQuote();
                        },
                      ),
              ),
            ],
          ),
          _Field(controller: street, label: 'الشارع / أقرب نقطة'),
          _Field(controller: note, label: 'ملاحظة للسائق', maxLines: 2),
          if (error.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(error, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.w700)),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: FilledButton(
          onPressed: submitting ? null : _submit,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            backgroundColor: JovxColors.evergreen,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
          child: submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(
                  quotingDelivery
                      ? 'جاري حساب التوصيل…'
                      : 'تأكيد الطلب · ${JovxCurrency.formatWithUnit(_grandTotal)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
        ),
      ),
    );
  }
}

class _GroceryHero extends StatelessWidget {
  const _GroceryHero();

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final minHeight = (constraints.maxWidth / 2).clamp(210.0, 300.0) *
        (scale > 1 ? scale : 1);
    return Container(
      constraints: BoxConstraints(minHeight: minHeight),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: JovxColors.evergreen,
        borderRadius: BorderRadius.circular(22)),
      child: Stack(children: [
        Positioned.fill(child: Image.asset(
          'assets/visual_identity/dukan_points_style_20261001.webp',
          fit: BoxFit.cover, excludeFromSemantics: true)),
        Align(alignment: Alignment.centerRight, heightFactor: 1,
          child: FractionallySizedBox(widthFactor: .60,
            child: Padding(padding: const EdgeInsets.all(JovxSpacing.md),
              child: Column(mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.storefront_outlined, color: JovxColors.mint, size: 32),
                  const SizedBox(height: 10),
                  const Text('دكان الحارة', style: TextStyle(color: Colors.white,
                    fontSize: 21, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('خير الحارة… لَمّة البيت',
                    style: TextStyle(color: JovxColors.mint, fontSize: 14, height: 1.5)),
                  const SizedBox(height: 16),
                  const Text('كل يوم طازج، وكل احتياجاتك بطلب واحد',
                    style: TextStyle(color: Colors.white, fontSize: 11, height: 1.5)),
                ]),
            ),
          )),
      ]),
    );
  });
}

class _GroceryProductCard extends StatelessWidget {
  final GroceryProduct product;
  final double quantity;
  final String categoryCode;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  const _GroceryProductCard({
    required this.product,
    required this.quantity,
    required this.categoryCode,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final soldOut = product.availableQuantity < product.quantityStep;
    final saving = product.memberSavingPerUnitSyp;
    final discount = product.listPriceSyp > 0
        ? (saving * 100 / product.listPriceSyp).floor() : 0;
    final canAdd = quantity + product.quantityStep <= product.availableQuantity + .000001;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: quantity > 0
            ? JovxColors.emerald : const Color(0xFFE4E9E3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(
          child: ColoredBox(
            color: const Color(0xFFF3F2EB),
            child: Stack(fit: StackFit.expand, children: [
              CatalogProductImage(
                productCode: product.sku,
                imageUrl: product.imageUrl,
                fallbackBuilder: () => Center(child: Icon(
                  _categoryIcon(categoryCode), color: JovxColors.emerald, size: 48)),
              ),
              if (discount > 0)
                PositionedDirectional(top: 10, start: 10, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: JovxColors.evergreen,
                    borderRadius: BorderRadius.circular(JovxRadii.lg)),
                  child: Text('توفير $discount٪', style: const TextStyle(
                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                )),
              if (soldOut)
                const ColoredBox(color: Color(0x66FFFFFF)),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(JovxSpacing.sm),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: MediaQuery.textScalerOf(context).scale(14) * 2.8,
              child: Text(product.nameAr, maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: JovxColors.evergreen, fontSize: 14,
                  height: 1.4, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 4),
            Text(_unitLabel(product), maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: JovxColors.gray, fontSize: 11)),
            const SizedBox(height: 8),
            Text(saving > 0 ? JovxCurrency.formatWithUnit(product.listPriceSyp) : ' ',
              maxLines: 1,
              style: const TextStyle(color: JovxColors.gray, fontSize: 11,
                decoration: TextDecoration.lineThrough)),
            Text(JovxCurrency.formatWithUnit(product.effectivePriceSyp),
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: JovxColors.evergreen,
                fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            if (quantity > 0)
              Container(
                decoration: BoxDecoration(color: JovxColors.mintTint,
                  borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  IconButton(onPressed: onRemove, tooltip: 'تقليل الكمية',
                    icon: Icon(quantity <= product.quantityStep
                        ? Icons.delete_outline_rounded : Icons.remove_rounded),
                    color: JovxColors.evergreen),
                  Expanded(child: Text(_qtyText(quantity), textAlign: TextAlign.center,
                    style: const TextStyle(color: JovxColors.evergreen,
                      fontSize: 14, fontWeight: FontWeight.w700))),
                  IconButton(onPressed: canAdd ? onAdd : null,
                    tooltip: canAdd ? 'زيادة الكمية' : 'أضفت كامل الكمية المتاحة',
                    icon: const Icon(Icons.add_rounded), color: JovxColors.evergreen),
                ]),
              )
            else
              FilledButton(
                onPressed: soldOut ? null : onAdd,
                style: FilledButton.styleFrom(
                  backgroundColor: JovxColors.evergreen,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: Text(soldOut ? 'غير متوفر' : 'أضف للسلة',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _MiniStepper extends StatelessWidget {
  final double quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const _MiniStepper({required this.quantity, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: JovxColors.mintTint,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(onTap: onRemove, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.remove, size: 16))),
          Text(_qtyText(quantity), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          InkWell(onTap: onAdd, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.add, size: 16))),
        ],
      ),
    );
  }
}

class _CartLine extends StatelessWidget {
  final GroceryProduct product;
  final double quantity;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const _CartLine({required this.product, required this.quantity, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final total = (product.effectivePriceSyp * quantity).round();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(JovxRadii.lg)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(JovxRadii.sm),
            child: SizedBox.square(dimension: 48, child: CatalogProductImage(
              productCode: product.sku,
              imageUrl: product.imageUrl,
              fallbackBuilder: () => const ColoredBox(color: Color(0xFFEAF4EF),
                child: Icon(Icons.shopping_basket_outlined, color: JovxColors.emerald)),
            )),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.nameAr, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(JovxCurrency.formatWithUnit(total), style: const TextStyle(color: JovxColors.evergreen, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          _MiniStepper(quantity: quantity, onAdd: onAdd, onRemove: onRemove),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int subtotal;
  final int savings;
  final GroceryDeliveryQuote? quote;
  final bool loadingQuote;
  const _SummaryCard({required this.subtotal, required this.savings, required this.quote, required this.loadingQuote});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(JovxSpacing.md),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4E8),
        borderRadius: BorderRadius.circular(JovxRadii.lg),
        border: Border.all(color: JovxColors.warmAccent.withValues(alpha: .25)),
      ),
      child: Column(
        children: [
          _MoneyRow(label: 'المواد', amount: subtotal),
          const SizedBox(height: 8),
          _MoneyRow(label: 'توفير عضو JOVX', amount: savings, positive: true),
          const SizedBox(height: 8),
          if (loadingQuote)
            const Row(children: [SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)), SizedBox(width: 8), Text('جاري حساب التوصيل…')])
          else if (quote?.available == true) ...[
            _MoneyRow(label: 'التوصيل', amount: quote!.feeSyp),
            const SizedBox(height: 8),
            _MoneyRow(label: 'الإجمالي المتوقع', amount: subtotal + quote!.feeSyp),
            if (quote!.etaMinutes != null) ...[
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerRight, child: Text('${quote!.zoneName} · حوالي ${quote!.etaMinutes} دقيقة', style: const TextStyle(fontSize: 11.5, color: JovxColors.gray))),
            ],
            if (!quote!.meetsMinimum) ...[
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerRight, child: Text('الحد الأدنى ${JovxCurrency.formatWithUnit(quote!.minOrderSyp)}', style: const TextStyle(fontSize: 11.5, color: Colors.red, fontWeight: FontWeight.w700))),
            ],
          ] else
            const Align(alignment: Alignment.centerRight, child: Text('اختر منطقة التوصيل ليظهر السعر والوقت المتوقع.', style: TextStyle(fontSize: 11.5, color: JovxColors.gray))),
          const Divider(height: 24),
          const Align(
            alignment: Alignment.centerRight,
            child: Text('السعر النهائي للمواد الموزونة يتحدد بعد التجهيز.', style: TextStyle(fontSize: 11.5, color: JovxColors.gray)),
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  final String label;
  final int amount;
  final bool positive;
  const _MoneyRow({required this.label, required this.amount, this.positive = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700))),
        Text(
          '${positive && amount > 0 ? '-' : ''}${JovxCurrency.formatWithUnit(amount)}',
          style: TextStyle(color: positive ? JovxColors.emerald : null, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final int maxLines;
  final ValueChanged<String>? onChanged;
  const _Field({required this.controller, required this.label, this.keyboardType, this.maxLines = 1, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(JovxRadii.md), borderSide: BorderSide.none),
        ),
      ),
    );
  }
}

class _StateList extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onPressed;
  const _StateList({required this.icon, required this.title, required this.body, this.action, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(30),
      children: [
        const SizedBox(height: 120),
        Icon(icon, size: 58, color: JovxColors.emerald),
        const SizedBox(height: 16),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(body, textAlign: TextAlign.center, style: const TextStyle(color: JovxColors.gray, height: 1.5)),
        if (action != null && onPressed != null) ...[
          const SizedBox(height: 18),
          Center(child: FilledButton(onPressed: onPressed, child: Text(action!))),
        ],
      ],
    );
  }
}

IconData _categoryIcon(String code) {
  switch (code) {
    case 'vegetables_fruits':
      return Icons.eco_outlined;
    case 'bread':
      return Icons.bakery_dining_outlined;
    case 'chicken':
      return Icons.restaurant_outlined;
    case 'meat':
      return Icons.kebab_dining_outlined;
    case 'dairy_cheese':
      return Icons.local_drink_outlined;
    case 'eggs':
      return Icons.egg_alt_outlined;
    case 'pantry':
      return Icons.rice_bowl_outlined;
    case 'home_essentials':
      return Icons.cleaning_services_outlined;
    default:
      return Icons.shopping_basket_outlined;
  }
}

String _unitLabel(GroceryProduct product) {
  if (product.saleType == 'weight') {
    return 'كل ${product.unitCode == 'g' ? 'غرام' : 'كغ'} · أقل كمية ${_qtyText(product.quantityStep)}';
  }
  switch (product.unitCode) {
    case 'bundle':
      return 'ربطة';
    case 'tray':
      return 'طبق';
    case 'bottle':
      return 'عبوة';
    case 'pack':
      return 'باكيت';
    default:
      return 'قطعة';
  }
}

String _qtyText(double value) {
  if ((value - value.round()).abs() < .0001) return value.round().toString();
  return value.toStringAsFixed(value < 1 ? 2 : 1).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

double _roundQty(double value) => (value * 1000).round() / 1000;

String _errorText(String code) {
  switch (code) {
    case 'delivery_deadline_invalid':
      return 'وقت الوصول غير صالح. اختر موعدًا قادمًا خلال سبعة أيام.';
    case 'GROCERY_STORE_CLOSED':
      return 'دكان الحارة مغلق حاليًا.';
    case 'DELIVERY_ADDRESS_INCOMPLETE':
      return 'عنوان التوصيل ناقص.';
    case 'AUTH_REQUIRED':
    case 'INVALID_SESSION':
      return 'سجّل الدخول بحساب عضو JOVX أولًا.';
    case 'GROCERY_ORDER_ACTION_FAILED':
      return 'تعذر تأكيد الطلب. أعد المحاولة، وإذا استمر الخطأ تواصل مع الدكان.';
    case 'insufficient_available_stock':
      return 'الكمية المطلوبة غير متاحة حاليًا. ارجع للمنتجات لتحديث المتاح وتعديل السلة.';
    case 'NETWORK_TIMEOUT':
      return 'الاتصال تأخر. حافظنا على نفس رقم المحاولة حتى لا يتكرر طلبك؛ أعد المحاولة.';
    case 'NETWORK_ERROR':
      return 'انقطع الاتصال. لن ننشئ طلبًا ثانيًا عند إعادة المحاولة.';
    default:
      return 'صار خطأ ($code). حاول مرة ثانية.';
  }
}

