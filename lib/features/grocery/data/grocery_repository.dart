import '../../../core/storage/member_snapshot_cache.dart';
import '../../../core/network/jovx_api.dart';
import '../../../core/storage/session_store.dart';
import '../domain/grocery_models.dart';
import '../domain/grocery_checkout_rules.dart';

class GroceryRepository {
  static final _catalogCache = MemberSnapshotCache<GroceryCatalog>();
  GroceryCatalog? get cachedCatalog => _catalogCache.snapshot;
  final JovxApi api;
  final SessionStore sessions;

  GroceryRepository({JovxApi? api,SessionStore? sessions}) : api=api??JovxApi(),sessions=sessions??SessionStore();

  Future<StoredSession> _session() async {
    final session=await sessions.readMember();
    if(session==null) throw JovxApiException('AUTH_REQUIRED',status:401);
    return session;
  }

  Future<GroceryCatalog> catalog() async {
    await _session();
    return _catalogCache.refresh(_fetchCatalog);
  }

  Future<GroceryCatalog> _fetchCatalog() async {
    final session=await _session();
    final data=await api.function('admin-grocery-orders',method:'GET',session:session,query:const {'section':'member_catalog'});
    // Defense in depth: a catalog item without a positive current price must never
    // be rendered as a free product even if an older backend version returns it.
    final safe=Map<String,dynamic>.from(data);
    safe['products']=(data['products'] as List? ?? const []).where((row) {
      if (row is! Map) return false;
      return hasPositiveCatalogPrice(row);
    }).toList(growable:false);
    return GroceryCatalog.fromJson(safe);
  }

  Future<GroceryDeliveryQuote> deliveryQuote({required String city, required String area, required int subtotalSyp}) async {
    final session=await _session();
    final data=await api.rpc(
      'grocery_delivery_quote_v1',
      session:session,
      body:{'p_city':city,'p_area':area,'p_subtotal_syp':subtotalSyp},
    );
    final nested=data['data'];
    final raw=nested is Map ? Map<String,dynamic>.from(nested) : data;
    return GroceryDeliveryQuote.fromJson(raw);
  }

  Future<List<Map<String,dynamic>>> deliveryOptions() async {
    final session=await _session();
    final data=await api.function('admin-grocery-orders',method:'GET',session:session,query:const {'section':'delivery_options'});
    return (data['rows'] as List? ?? const []).whereType<Map>().map((x)=>Map<String,dynamic>.from(x)).toList(growable:false);
  }

  Future<List<GroceryOrder>> orders({int offset=0, int weekOffset=0}) async {
    final session=await _session();
    final data=await api.function('admin-grocery-orders',method:'GET',session:session,query:{'section':'member_orders','offset':'$offset','week_offset':'$weekOffset'});
    return (data['rows'] as List? ?? const []).whereType<Map>().map((x)=>GroceryOrder.fromJson(Map<String,dynamic>.from(x))).toList();
  }

  Future<GroceryOrder> createOrder({
    required List<Map<String,dynamic>> items,
    required Map<String,dynamic> address,
    String substitutionPolicy='no_substitution',
    String paymentMethod='cash_on_delivery',
    String customerNote='',
    required String idempotencyKey,
  }) async {
    final session=await _session();
    final data=await api.function('admin-grocery-orders',session:session,body:{
      'action':'member_create_order','items':items,'address':address,'substitution_policy':substitutionPolicy,'payment_method':paymentMethod,'customer_note':customerNote,'idempotency_key':idempotencyKey,
    });
    final order=data['order'];
    if(order is! Map) throw JovxApiException('GROCERY_ORDER_RESPONSE_INVALID',data:data);
    return GroceryOrder.fromJson(Map<String,dynamic>.from(order));
  }

  Future<void> cancelOrder(String orderId,{String reason=''}) async {
    final session=await _session();
    await api.function('admin-grocery-orders',session:session,body:{'action':'member_cancel_order','order_id':orderId,'reason':reason});
  }

  Future<void> decideSubstitution(String substitutionId,{required bool accept}) async {
    final session=await _session();
    await api.function('admin-grocery-orders',session:session,body:{'action':'member_decide_substitution','substitution_id':substitutionId,'accept':accept});
  }
}
