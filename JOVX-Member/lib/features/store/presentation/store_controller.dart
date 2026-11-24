import 'dart:async';
import 'dart:math';
import 'dart:convert';
import '../../../core/storage/session_store.dart';
import 'package:flutter/foundation.dart';
import '../../../core/app/jovx_controller.dart';
import '../../../core/diagnostics/jovx_performance_telemetry.dart';
import '../../../core/network/jovx_api.dart';
import '../data/store_local_storage.dart';
import '../data/store_repository.dart';
import '../../delivery/data/delivery_repository.dart';

class JovxStoreController extends ChangeNotifier {
  static final Expando<JovxStoreController> _sharedByApp =
      Expando<JovxStoreController>('jovx_store_controller');

  /// One Store state container per app session. Entry points such as Home,
  /// Partner Details, Push notifications and the Store tab must all resolve
  /// through this factory so cart/favorites/orders cannot diverge in memory.
  factory JovxStoreController.shared({required JovxController app}) {
    final existing = _sharedByApp[app];
    if (existing != null) return existing;
    final created = JovxStoreController(app: app);
    _sharedByApp[app] = created;
    return created;
  }

  final JovxController app;
  final StoreRepository repository;
  final StoreLocalStorage local;
  final DeliveryRepository deliveryRepository;

  JovxStoreController({
    required this.app,
    StoreRepository? repository,
    StoreLocalStorage? local,
    DeliveryRepository? deliveryRepository,
  })  : repository = repository ?? app.storeRepo,
        local = local ?? StoreLocalStorage(accountIdentity: () => app.sessions.memberIdentity),
        deliveryRepository = deliveryRepository ?? DeliveryRepository(sessions: app.sessions) {
    _lastAppLoggedIn = app.loggedIn;
    _lastAppPoints = app.pointsBalance;
    _lastIdentity = app.sessions.memberIdentity;
    app.addListener(_onAppControllerChanged);
    SessionManager.instance.addMemberIdentityListener(_onAppControllerChanged);
  }

  List<StoreProduct> products = const [];
  Set<String> favorites = <String>{};
  List<StoreNotification> notifications = const [];
  List<StoreOrder> orders = const [];
  Map<String, int> cart = <String, int>{};
  StoreAddress address = const StoreAddress();
  Map<String, String> delivery = <String, String>{};
  StoreOrder? lastOrder;
  String cartAdjustmentMessage = '';
  bool loadingCatalog = true;
  bool loadingExtras = false;
  bool loadingOrders = false;
  bool loadingOlderOrders = false;
  bool hasMoreOrders = false;
  bool refreshing = false;
  bool submittingOrder = false;
  bool busyAction = false;
  String catalogError = '';
  String memberError = '';
  String analyticsSessionId = '';

  bool _initialized = false;
  Future<void>? _initializeInFlight;
  bool _storeViewTracked = false;
  bool _extrasLoaded = false;
  bool _ordersLoaded = false;
  bool _catalogResolved = false;
  bool _cartChangedLocally = false;
  bool _deliveryChangedLocally = false;
  bool _addressChangedLocally = false;
  Future<void>? _addressHydrationFuture;

  late bool _lastAppLoggedIn;
  late int _lastAppPoints;
  String? _lastIdentity;
  int _accountEpoch = 0;
  bool _disposed = false;

  String? _checkoutIdempotencyKey;
  String _checkoutFingerprint = '';

  bool get isMember => app.loggedIn;
  bool get isFamily => app.member?.isFamily == true;
  int get memberPoints => app.pointsBalance;
  int get cartCount => cart.values.fold(0, (sum, qty) => sum + qty);
  int get unreadNotifications => notifications.where((n) => n.unread).length;
  bool get loadingMemberData => loadingExtras || loadingOrders;

  StoreOrder? get activeOrder {
    for (final order in orders) {
      final status = order.status.trim().toLowerCase();
      if (status != 'completed' &&
          status != 'delivered' &&
          status != 'cancelled' &&
          status != 'canceled' &&
          status != 'expired' &&
          status != 'failed') {
        return order;
      }
    }
    return null;
  }

  void _onAppControllerChanged() {
    if (_disposed) return;
    final loggedIn = app.loggedIn;
    final points = app.pointsBalance;
    final identity = app.sessions.memberIdentity;
    if (identity != _lastIdentity) {
      _lastIdentity = identity;
      _accountEpoch++;
      address = const StoreAddress();
      orders = const [];
      favorites = <String>{};
      notifications = const [];

      lastOrder = null;

      memberError = '';
      cartAdjustmentMessage = '';
      _ordersLoaded = false;
      hasMoreOrders = false;

      _extrasLoaded = false;
      loadingOrders = false;
      loadingOlderOrders = false;
      loadingExtras = false;
      _addressChangedLocally = false;
      _resetCheckoutIdempotency();
      _addressHydrationFuture = _hydrateSecureAddress();
      unawaited(_addressHydrationFuture);
      notifyListeners();
    }
    if (loggedIn == _lastAppLoggedIn && points == _lastAppPoints) return;

    final membershipChanged = loggedIn != _lastAppLoggedIn;
    _lastAppLoggedIn = loggedIn;
    _lastAppPoints = points;

    if (membershipChanged && !loggedIn) {
      favorites = <String>{};
      notifications = const [];
      orders = const [];
      lastOrder = null;

      memberError = '';
      _extrasLoaded = false;
      _ordersLoaded = false;
    } else if (membershipChanged && loggedIn) {
      // The shared Store controller survives the guest -> member gate. Refresh
      // member-only state for the newly authenticated session without forcing
      // a second catalog boot. Orders remain lazy until the user opens them.
      _extrasLoaded = false;
      _ordersLoaded = false;
      if (products.isNotEmpty) {
        unawaited(loadExtras(force: true));
      }
    }
    notifyListeners();
  }

  Future<void> openCatalog() async {
    final alreadyInitialized = _initialized;
    await initialize();
    if (alreadyInitialized && !_disposed) await revalidateCatalog();
  }

  void dismissCartAdjustment() {
    cartAdjustmentMessage = '';
    notifyListeners();
  }

  void _applyCatalog(List<StoreProduct> fresh) {
    final previous = {for (final p in products) p.id: p};
    final next = {for (final product in fresh) product.id: product};
    final changes = <String>[];
    for (final entry in cart.entries) {
      final old = previous[entry.key];
      final product = next[entry.key];
      if (product != null && old != null &&
          productPrice(old) != productPrice(product)) {
        changes.add('تغيّر سعر ${product.name}. راجع الإجمالي قبل التأكيد.');
      }
    }
    products = fresh;
    _catalogResolved = true;
    _sanitizeCartAgainstCatalog(changes: changes);
  }

  Future<void> initialize() {
    final inFlight = _initializeInFlight;
    if (inFlight != null) return inFlight;
    if (_initialized) return Future<void>.value();

    final future = _initializeNow();
    _initializeInFlight = future;
    return future.whenComplete(() {
      if (identical(_initializeInFlight, future)) {
        _initializeInFlight = null;
      }
    });
  }

  Future<void> _initializeNow() async {
    _initialized = true;
    final stopwatch = Stopwatch()..start();

    try {
      // Store Fast Boot: visible catalog work and cheap local state start together.
      // Secure address hydration is intentionally non-blocking and only becomes a
      // hard dependency when checkout actually needs it.
      final fastLocalFuture = _hydrateFastLocal();
      _addressHydrationFuture = _hydrateSecureAddress();
      unawaited(_addressHydrationFuture);

      await loadCatalog();
      await fastLocalFuture;
      _trackStoreViewOnce();

      if (repository.lastCatalogFromCache) {
        unawaited(_refreshCatalogInBackground());
      }

      // Member extras are useful only when the store actually has products.
      // Orders remain fully lazy until the user opens "طلباتي".
      if (isMember && products.isNotEmpty) {
        unawaited(
          Future<void>.delayed(
            const Duration(milliseconds: 650),
            () => loadExtras(),
          ),
        );
      }
    } finally {
      JovxPerformanceTelemetry.recordDuration(
        category: 'screen_data',
        name: 'store.initialize',
        durationMs: stopwatch.elapsedMilliseconds,
        outcome: catalogError.isEmpty ? 'ok' : 'error',
        detail: 'products=${products.length}',
      );
    }
  }

  Future<void> _hydrateFastLocal() async {
    try {
      final snapshot = await local.loadFast();
      // A very fast catalog can become interactive before SharedPreferences
      // finishes on some devices. Never overwrite state the member changed in
      // that small race window.
      if (!_cartChangedLocally) cart = snapshot.cart;
      if (!_deliveryChangedLocally) delivery = snapshot.delivery;
      analyticsSessionId = snapshot.sessionId;
      if (_catalogResolved) _sanitizeCartAgainstCatalog();
      notifyListeners();
    } catch (_) {
      // Local convenience state must never make the Store unusable.
      analyticsSessionId =
          'st-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}';
    }
  }

  Future<void> _hydrateSecureAddress() async {
    final epoch = _accountEpoch;
    final saved = await local.loadAddress();
    // Do not let a late platform-channel response overwrite an address the user
    // has already selected/edited during this session.
    if (_disposed || epoch != _accountEpoch || _addressChangedLocally) return;
    address = saved;
    notifyListeners();
  }

  Future<void> loadCatalog({bool force = false}) async {
    if (!force) loadingCatalog = true;
    catalogError = '';
    notifyListeners();
    try {
      final fresh = await repository.catalog(force: force);
      if (_disposed) return;
      _applyCatalog(fresh);
    } on JovxApiException catch (e) {
      catalogError = e.code;
    } catch (_) {
      catalogError = 'STORE_CATALOG_FAILED';
    } finally {
      loadingCatalog = false;
      notifyListeners();
    }
  }

  Future<void> _refreshCatalogInBackground() async {
    try {
      final fresh = await repository.catalog(force: true);
      final before = _catalogFingerprint(products);
      final after = _catalogFingerprint(fresh);
      if (_disposed) return;
      final recoveringFromError = catalogError.isNotEmpty;
      catalogError = '';
      if (before == after) {
        if (recoveringFromError) notifyListeners();
        return;
      }
      _applyCatalog(fresh);
      notifyListeners();
    } catch (_) {
      // Stale-while-revalidate: keep the persisted catalog silently.
    }
  }

  /// Revalidate the public catalog when the Store becomes visible.
  ///
  /// Product media can be published independently from the product row, so a
  /// still-valid ten-minute disk snapshot may legitimately lack a newly added
  /// image. This keeps the cached first paint and then replaces it with the
  /// current catalog without showing a loading state.
  Future<void> revalidateCatalog() => _refreshCatalogInBackground();

  String _catalogFingerprint(List<StoreProduct> rows) =>
      jsonEncode(rows.map((product) => product.toJson()).toList());

  Future<void> loadExtras({bool force = false}) async {
    final epoch = _accountEpoch;
    if (!isMember) {
      favorites = <String>{};
      notifications = const [];
      _extrasLoaded = false;
      notifyListeners();
      return;
    }
    if (_extrasLoaded && !force) return;
    if (loadingExtras) return;

    loadingExtras = true;
    memberError = '';
    notifyListeners();
    try {
      final extras = await repository.extras();
      if (_disposed || epoch != _accountEpoch) return;
      favorites = extras.favorites;
      notifications = extras.notifications;
      _extrasLoaded = true;
    } on JovxApiException catch (e) {
      if (_disposed || epoch != _accountEpoch) return;
      memberError = e.code;
    } catch (_) {
      if (_disposed || epoch != _accountEpoch) return;
      memberError = 'STORE_MEMBER_LOAD_FAILED';
    } finally {
      if (!_disposed && epoch == _accountEpoch) { loadingExtras = false; notifyListeners(); }
    }
  }

  Future<void> loadOrders({bool force = false}) async {
    final epoch = _accountEpoch;
    if (!isMember) {
      orders = const [];
      _ordersLoaded = false;
      notifyListeners();
      return;
    }
    if (_ordersLoaded && !force) return;
    if (loadingOrders) return;

    loadingOrders = true;
    memberError = '';
    notifyListeners();
    try {
      final fetched = await repository.orders();
      if (_disposed || epoch != _accountEpoch) return;
      orders = fetched;
      hasMoreOrders = fetched.length == 50;
      _ordersLoaded = true;
    } on JovxApiException catch (e) {
      if (_disposed || epoch != _accountEpoch) return;
      memberError = e.code;
    } catch (_) {
      if (_disposed || epoch != _accountEpoch) return;
      memberError = 'STORE_MEMBER_LOAD_FAILED';
    } finally {
      if (!_disposed && epoch == _accountEpoch) { loadingOrders = false; notifyListeners(); }
    }
  }

  Future<void> loadMemberData() async {
    await Future.wait([
      loadExtras(force: true),
      loadOrders(force: true),
    ]);
  }

  Future<void> refreshAll() async {
    if (refreshing) return;
    refreshing = true;
    notifyListeners();
    try {
      await loadCatalog(force: true);
      if (isMember && _extrasLoaded) {
        await loadExtras(force: true);
      }
      if (isMember && _ordersLoaded) {
        await loadOrders(force: true);
      }
    } finally {
      refreshing = false;
      notifyListeners();
    }
  }

  StoreProduct? productById(String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  int productPrice(StoreProduct product) =>
      product.effectivePrice(member: isMember);

  int cartTotal() {
    var total = 0;
    for (final entry in cart.entries) {
      final product = productById(entry.key);
      if (product != null) total += productPrice(product) * entry.value;
    }
    return total;
  }

  Map<String, List<StoreCartLine>> cartGroups() {
    final result = <String, List<StoreCartLine>>{};
    for (final entry in cart.entries) {
      final product = productById(entry.key);
      if (product == null || entry.value <= 0) continue;
      result
          .putIfAbsent(product.sellerId, () => <StoreCartLine>[])
          .add(StoreCartLine(product: product, qty: entry.value));
    }
    return result;
  }

  List<String> allowedMethods(List<StoreCartLine> lines) {
    if (lines.isEmpty) return const [];
    if (lines.every((line) => line.product.isDigital)) return const ['digital'];
    final pickup = lines.first.product.sellerPickupEnabled &&
        lines.every((line) =>
            line.product.fulfillment == 'pickup' ||
            line.product.fulfillment == 'both');
    return [if (pickup) 'pickup'];
  }

  bool canOrderProduct(StoreProduct product) =>
      !isFamily && product.sellerType != 'partner' &&
      allowedMethods([StoreCartLine(product: product, qty: 1)]).isNotEmpty;

  String selectedMethod(String sellerId, List<StoreCartLine> lines) {
    final allowed = allowedMethods(lines);
    if (allowed.isEmpty) return '';
    if (allowed.length == 1 && allowed.first == 'digital') return 'digital';
    final saved = delivery[sellerId];
    if (saved != null && allowed.contains(saved)) return saved;
    return allowed.first;
  }

  bool get checkoutHasInvalidFulfillment =>
      cartGroups().entries.any(
        (entry) => allowedMethods(entry.value).isEmpty,
      );

  String get checkoutPaymentMethod {
    final selected = cartGroups().entries
        .map(
          (entry) =>
              selectedMethod(entry.key, entry.value),
        )
        .where((method) => method.isNotEmpty)
        .toSet();

    if (selected.isEmpty) return '';
    if (selected.length != 1) return 'mixed';

    switch (selected.single) {
      case 'pickup':
        return 'cash_on_pickup';
      case 'digital':
        return 'prepay_required';
      default:
        return '';
    }
  }

  bool get checkoutPaymentSupported =>
      checkoutPaymentMethod == 'cash_on_pickup';

  bool isFavorite(String productCode) => favorites.contains(productCode);

  Future<bool> toggleFavorite(String productCode) async {
    final epoch = _accountEpoch;
    if (!isMember) throw JovxApiException('AUTH_REQUIRED');
    if (busyAction) return isFavorite(productCode);
    busyAction = true;
    notifyListeners();
    try {
      final before = isFavorite(productCode);
      final updated = await repository.toggleFavorite(productCode);
      if (_disposed || epoch != _accountEpoch) return false;
      favorites = updated;
      _extrasLoaded = true;
      unawaited(repository.trackEvent(
        before ? 'favorite_remove' : 'favorite_add',
        productCode: productCode,
        sessionId: analyticsSessionId,
      ));
      return isFavorite(productCode);
    } finally {
      busyAction = false;
      notifyListeners();
    }
  }

  Future<bool> addToCart(StoreProduct product) async {
    if (product.sellerType == 'partner') throw JovxApiException('PARTNER_PRODUCTS_DISPLAY_ONLY');
    if (!canOrderProduct(product)) {
      throw JovxApiException('JOVX_STORE_PICKUP_NOT_AVAILABLE');
    }
    if (product.stock <= 0) return false;
    if (product.exclusive && !isMember) throw JovxApiException('AUTH_REQUIRED');
    final current = cart[product.id] ?? 0;
    if (current >= product.stock) return false;
    _cartChangedLocally = true;
    cart = {...cart, product.id: current + 1};
    _resetCheckoutIdempotency();
    notifyListeners();
    await local.saveCart(cart);
    unawaited(repository.trackEvent(
      'add_to_cart',
      productCode: product.id,
      sessionId: analyticsSessionId,
      metadata: {'qty': current + 1},
    ));
    return true;
  }

  Future<void> changeCartQty(String productCode, int delta) async {
    final product = productById(productCode);
    if (product == null) return;
    final current = cart[productCode] ?? 0;
    final next = (current + delta).clamp(0, product.stock).toInt();
    final updated = {...cart};
    if (next <= 0) {
      updated.remove(productCode);
    } else {
      updated[productCode] = next;
    }
    _cartChangedLocally = true;
    cart = updated;
    _resetCheckoutIdempotency();
    notifyListeners();
    await local.saveCart(cart);
  }

  Future<void> clearCart() async {
    _cartChangedLocally = true;
    _deliveryChangedLocally = true;
    cart = <String, int>{};
    delivery = <String, String>{};
    _resetCheckoutIdempotency();
    notifyListeners();
    await Future.wait<void>([
      local.saveCart(cart),
      local.saveDelivery(delivery),
    ]);
  }

  Future<void> markNotificationsRead() async {
    final epoch = _accountEpoch;
    if (!isMember || unreadNotifications == 0 || busyAction) return;
    busyAction = true;
    notifyListeners();
    try {
      final updated = await repository.markNotificationsRead();
      if (_disposed || epoch != _accountEpoch) return;
      notifications = updated;
      _extrasLoaded = true;
    } finally {
      busyAction = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> redeemPoints(StoreProduct product) async {
    if (isFamily) throw JovxApiException('JOVX_FAMILY_POINTS_REDEMPTION_PRIMARY_ONLY');
    if (!isMember) throw JovxApiException('AUTH_REQUIRED');
    if (product.pointsPrice == null || product.pointsPrice! <= 0) {
      throw JovxApiException('JOVX_STORE_POINTS_NOT_AVAILABLE');
    }
    if (memberPoints < product.pointsPrice!) {
      throw JovxApiException('JOVX_POINTS_INSUFFICIENT');
    }
    if (busyAction) throw JovxApiException('STORE_ACTION_BUSY');
    busyAction = true;
    notifyListeners();
    try {
      final result = await repository.redeemPoints(product.id);
      repository.invalidateCatalog();
      await Future.wait([
        loadCatalog(force: true),
        _reloadOrdersOnly(),
        app.refreshMember(),
      ]);
      return result;
    } finally {
      busyAction = false;
      notifyListeners();
    }
  }

  Future<StoreOrder> createOrder() async {
    if (isFamily) throw JovxApiException('JOVX_FAMILY_BROWSE_ONLY');
    if (!isMember) {
      throw JovxApiException('AUTH_REQUIRED');
    }
    if (submittingOrder) {
      throw JovxApiException('STORE_ORDER_SUBMITTING');
    }
    if (cart.isEmpty) {
      throw JovxApiException('STORE_ITEMS_REQUIRED');
    }
    if (checkoutHasInvalidFulfillment) {
      throw JovxApiException(
        'JOVX_STORE_FULFILLMENT_INVALID',
      );
    }
    if (!checkoutPaymentSupported) {
      throw JovxApiException(
        checkoutPaymentMethod == 'mixed'
            ? 'JOVX_STORE_MIXED_CASH_METHODS'
            : 'JOVX_STORE_PREPAY_UNAVAILABLE',
      );
    }
    final cartSnapshot = Map<String, int>.from(cart);
    final deliveryPayload = <String, String>{};

    for (final entry in cartGroups().entries) {
      final method =
          selectedMethod(entry.key, entry.value);
      if (method == 'pickup') {
        deliveryPayload[entry.key] = method;
      }
    }

    final fingerprint = _checkoutFingerprintFor(
      cartSnapshot,
      deliveryPayload,
      const StoreAddress(),
      checkoutPaymentMethod,
    );

    final epoch = _accountEpoch;
    final frozenAddress = const StoreAddress().toJson();
    final frozenPayment = checkoutPaymentMethod;
    final frozenItems = cartSnapshot.entries
        .map((e) => <String, dynamic>{'product_code': e.key, 'qty': e.value}).toList();
    submittingOrder = true;
    notifyListeners();

    try {
      String key;
      try {
        key = _checkoutFingerprint == fingerprint && _checkoutIdempotencyKey != null
            ? _checkoutIdempotencyKey!
            : await local.checkoutKey(fingerprint, _newStoreOrderIdempotencyKey);
      } catch (_) {
        throw JovxApiException('STORE_CHECKOUT_STORAGE_FAILED');
      }
      if (_disposed || epoch != _accountEpoch) throw JovxApiException('AUTH_REQUIRED');
      _checkoutIdempotencyKey = key;
      _checkoutFingerprint = fingerprint;
      Future<StoreOrder> send() async {
        if (_disposed || epoch != _accountEpoch) throw JovxApiException('AUTH_REQUIRED');
        final data = await deliveryRepository.createOrder(
          items: frozenItems, delivery: deliveryPayload, address: frozenAddress,
          paymentMethod: frozenPayment, idempotencyKey: key,
          fulfillmentOptions: const {},
        );
        final order = StoreOrder.fromJson(Map<String, dynamic>.from(data['order'] as Map? ?? const {}));
        if (order.backendId.isEmpty) throw JovxApiException('STORE_ORDER_RESPONSE_INVALID');
        return order;
      }
      StoreOrder created;

      try {
        created = await send();
      } on JovxApiException catch (error) {
        if (error.code != 'NETWORK_TIMEOUT' &&
            error.code != 'NETWORK_ERROR') {
          rethrow;
        }

        await Future<void>.delayed(
          const Duration(milliseconds: 500),
        );

        created = await send();
      }

      if (_disposed || epoch != _accountEpoch) throw JovxApiException('AUTH_REQUIRED');
      lastOrder = created;
      orders = [created, ...orders.where((o) => o.backendId != created.backendId)];
      _resetCheckoutIdempotency();

      try {
        await clearCart();
        if (!_disposed && epoch == _accountEpoch) await local.completeCheckout(fingerprint);
      } catch (_) {
        // The confirmed order remains successful. Retain its retry key if
        // durable cart cleanup failed, so reopening cannot duplicate it.
      }
      repository.invalidateCatalog();

      unawaited(Future.wait([
        loadCatalog(force: true),
        _reloadOrdersOnly(),
      ]).then<void>((_) {}, onError: (Object _, StackTrace __) {}));

      unawaited(
        repository.trackEvent(
          'order_created',
          sessionId: analyticsSessionId,
          metadata: {
            'order_number': created.orderNumber,
            'total': created.total,
            'payment_method': created.payment,
          },
        ),
      );

      return created;
    } finally {
      submittingOrder = false;
      if (!_disposed) notifyListeners();
    }
  }

  String _checkoutFingerprintFor(
    Map<String, int> cartSnapshot,
    Map<String, String> deliverySnapshot,
    StoreAddress currentAddress,
    String paymentMethod,
  ) {
    final cartKeys = cartSnapshot.keys.toList()..sort();
    final deliveryKeys =
        deliverySnapshot.keys.toList()..sort();

    return jsonEncode({
      'cart': {for (final key in cartKeys) key: cartSnapshot[key]},
      'delivery': {for (final key in deliveryKeys) key: deliverySnapshot[key]},
      'payment': paymentMethod,
      'address': currentAddress.toJson(),
    });
  }

  String _newStoreOrderIdempotencyKey() {
    final random = Random.secure()
        .nextInt(0x7fffffff)
        .toRadixString(16);

    return 'APP-${DateTime.now().microsecondsSinceEpoch}-$random';
  }

  void _resetCheckoutIdempotency() {

    _checkoutIdempotencyKey = null;
    _checkoutFingerprint = '';
  }

  Future<void> cancelOrder(StoreOrder order) async {
    if (!order.cancellable) throw JovxApiException('JOVX_STORE_ORDER_NOT_CANCELLABLE');
    if (busyAction) throw JovxApiException('STORE_ACTION_BUSY');
    busyAction = true;
    notifyListeners();
    try {
      await repository.cancelOrder(order.backendId);
      repository.invalidateCatalog();
      await Future.wait([
        loadCatalog(force: true),
        _reloadOrdersOnly(),
      ]);
    } finally {
      busyAction = false;
      notifyListeners();
    }
  }

  Future<void> loadOlderOrders() async {
    if (!isMember || loadingOlderOrders || !hasMoreOrders) return;
    final epoch = _accountEpoch;
    loadingOlderOrders = true;
    notifyListeners();
    try {
      final page = await repository.ordersPage(offset: orders.length);
      if (_disposed || epoch != _accountEpoch) return;
      orders = [...orders, ...page.where((p) => !orders.any((o) => o.backendId == p.backendId))];
      hasMoreOrders = page.length == 50;
      memberError = '';
    } on JovxApiException catch (e) {
      if (!_disposed && epoch == _accountEpoch) memberError = e.code;
    } finally {
      if (!_disposed && epoch == _accountEpoch) { loadingOlderOrders = false; notifyListeners(); }
    }
  }

  Future<void> _reloadOrdersOnly() async {
    if (!isMember) return;
    final epoch = _accountEpoch;
    final fetched = await repository.orders();
    if (_disposed || epoch != _accountEpoch) return;
    orders = fetched;
    _ordersLoaded = true;
    notifyListeners();
  }

  void trackSearch(String query) {
    final clean = query.trim();
    if (clean.isEmpty) return;
    unawaited(repository.trackEvent(
      'search',
      sessionId: analyticsSessionId,
      metadata: {'q': clean.substring(0, clean.length > 80 ? 80 : clean.length)},
    ));
  }

  final Map<String, int> _confirmedViews = {};

  int viewCountFor(StoreProduct product) =>
      max(product.viewCount, _confirmedViews[product.id] ?? 0);

  Future<void> trackProductView(String productCode) async {
    final count = await repository.recordProductView(productCode, analyticsSessionId);
    if (_disposed || count == null || count < 0) return;
    _confirmedViews[productCode] = max(_confirmedViews[productCode] ?? 0, count);
    notifyListeners();
  }

  void trackCheckoutStart() {
    unawaited(repository.trackEvent(
      'checkout_start',
      sessionId: analyticsSessionId,
      metadata: {'items': cartCount, 'total': cartTotal()},
    ));
  }

  void _trackStoreViewOnce() {
    if (_storeViewTracked) return;
    _storeViewTracked = true;
    unawaited(repository.trackEvent(
      'store_view',
      sessionId: analyticsSessionId,
    ));
  }

  void _sanitizeCartAgainstCatalog({List<String>? changes}) {
    final notices = changes ?? <String>[];
    final valid = <String, int>{};
    for (final entry in cart.entries) {
      final product = productById(entry.key);
      if (product == null || product.stock <= 0 || product.sellerType == 'partner') {
        notices.add(product == null
            ? 'أُزيل منتج لم يعد متاحًا من السلة.'
            : 'أُزيل ${product.name} لنفاد المخزون.');
        continue;
      }
      final quantity = entry.value.clamp(1, product.stock).toInt();
      if (quantity != entry.value) {
        notices.add('عُدلت كمية ${product.name} إلى $quantity حسب المتاح.');
      }
      valid[entry.key] = quantity;
    }
    if (notices.isNotEmpty) {
      cartAdjustmentMessage = [cartAdjustmentMessage, ...notices]
          .where((text) => text.isNotEmpty).toSet().join('\n');
    }
    if (!mapEquals(valid, cart)) {
      _resetCheckoutIdempotency();
      cart = valid;
      unawaited(local.saveCart(cart));
    }
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _accountEpoch++;
    app.removeListener(_onAppControllerChanged);
    SessionManager.instance.removeMemberIdentityListener(_onAppControllerChanged);
    super.dispose();
  }
}

class StoreCartLine {
  final StoreProduct product;
  final int qty;
  const StoreCartLine({required this.product, required this.qty});

  int unitPrice({required bool member}) => product.effectivePrice(member: member);
  int lineTotal({required bool member}) => unitPrice(member: member) * qty;
}
