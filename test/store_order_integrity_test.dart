import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:jovx_flutter_clean/core/app/jovx_controller.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:jovx_flutter_clean/features/store/data/store_local_storage.dart';
import 'package:jovx_flutter_clean/features/store/data/store_repository.dart';
import 'package:jovx_flutter_clean/features/store/presentation/store_controller.dart';
import 'package:jovx_flutter_clean/features/delivery/data/delivery_repository.dart';

class _Sessions extends SessionStore {
  String? identity = 'account-a';
  @override String? get memberIdentity => identity;
}
class _App extends JovxController {
  _App(_Sessions sessions) : super(sessions: sessions);
  @override bool get loggedIn => sessions.memberIdentity != null;
}
class _StoreRepo extends StoreRepository {
  final StoreProduct product;
  _StoreRepo(this.product);
  bool failOrders = false;
  Completer<List<StoreOrder>>? pending;
  @override Future<List<StoreProduct>> catalog({bool force=false}) async => [product];
  @override Future<List<StoreOrder>> orders() async {
    if (failOrders) throw JovxApiException('NETWORK_ERROR');
    return pending == null ? [] : pending!.future;
  }
  @override Future<void> trackEvent(String eventType,{String productCode='',String sessionId='',Map<String,dynamic> metadata=const {}}) async {}
}
class _Delivery extends DeliveryRepository {
  final List<String> keys=[];
  int failures=0;
  @override Future<Map<String,dynamic>> createOrder({required List<Map<String,dynamic>> items,required Map<String,String> delivery,required Map<String,dynamic> address,required String paymentMethod,required String idempotencyKey,required Map<String,Map<String,dynamic>> fulfillmentOptions}) async {
    keys.add(idempotencyKey);
    if (failures-- > 0) throw JovxApiException('NETWORK_TIMEOUT');
    return {'order': {'id':'confirmed-order','order_number':'JX-CONFIRMED','status':'processing','total_syp':204000,'savings_total_syp':36000}};
  }
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  final secure=<String,String>{};
  final row=jsonDecode(File('test/fixtures/farhan_catalog_live_20260912.json').readAsStringSync()) as Map<String,dynamic>;
  final product=StoreProduct.fromJson(row);
  setUp((){
    secure.clear(); SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel,(call) async {
      final args=Map<String,dynamic>.from(call.arguments as Map? ?? {});
      final key=args['key'] as String?;
      if(call.method=='read')return secure[key];
      if(call.method=='write')secure[key!]=args['value'] as String;
      if(call.method=='delete')secure.remove(key);
      return null;
    });
  });

  test('address and uncertain checkout reference survive restart only for their owner',() async {
    String? identity='A';
    final storage=StoreLocalStorage(accountIdentity:()=>identity);
    await storage.saveAddress(const StoreAddress(street:'A private street'));
    expect(await storage.checkoutKey('same-cart',()=>'ATTEMPT-A'),'ATTEMPT-A');
    identity='B';
    expect((await storage.loadAddress()).street,isEmpty);
    expect(await storage.checkoutKey('same-cart',()=>'ATTEMPT-B'),'ATTEMPT-B');
    identity='A';
    final restarted=StoreLocalStorage(accountIdentity:()=>identity);
    expect((await restarted.loadAddress()).street,'A private street');
    expect(await restarted.checkoutKey('same-cart',()=>'WRONG'),'ATTEMPT-A');
    identity=null;
    expect((await restarted.loadAddress()).street,isEmpty);
  });

  test('uncertain pickup checkout reuses one key after controller restart',() async {
    final sessions=_Sessions(),app=_App(_Sessions());
    final repository=_StoreRepo(product),delivery=_Delivery()..failures=2;
    JovxStoreController build()=>JovxStoreController(app:app,repository:repository,deliveryRepository:delivery,local:StoreLocalStorage(accountIdentity:()=>sessions.identity))..products=[product]..cart={product.id:1};
    var store=build();
    await expectLater(store.createOrder(),throwsA(isA<JovxApiException>()));
    expect(delivery.keys.length,2);expect(delivery.keys.toSet().length,1);
    store.dispose();
    store=build();
    final result=await store.createOrder();
    expect(result.backendId,'confirmed-order');expect(delivery.keys.toSet().length,1);
    await Future<void>.delayed(Duration.zero);store.dispose();app.dispose();
  });

  test('pickup policy rejects delivery-only products and stale delivery choices', () async {
    final app = _App(_Sessions());
    final store = JovxStoreController(app: app);
    StoreProduct variant(String method, {bool pickup = true}) =>
        StoreProduct.fromJson({...row, 'fulfillment': method, 'sellerPickupEnabled': pickup});
    final pickup = variant('pickup');
    final both = variant('both');
    final deliveryOnly = variant('delivery');
    expect(store.allowedMethods([StoreCartLine(product: pickup, qty: 1)]), ['pickup']);
    expect(store.allowedMethods([StoreCartLine(product: both, qty: 1)]), ['pickup']);
    expect(store.allowedMethods([StoreCartLine(product: deliveryOnly, qty: 1)]), isEmpty);
    expect(store.allowedMethods([StoreCartLine(product: variant('both', pickup: false), qty: 1)]), isEmpty);
    store.delivery[both.sellerId] = 'delivery';
    expect(store.selectedMethod(both.sellerId, [StoreCartLine(product: both, qty: 1)]), 'pickup');
    await expectLater(store.addToCart(deliveryOnly), throwsA(isA<JovxApiException>()));
    expect(store.cart, isEmpty);
    store.dispose(); app.dispose();
  });

  test('confirmed checkout succeeds even when reloading order list fails',() async {
    final sessions=_Sessions(),app=_App(_Sessions());
    final repository=_StoreRepo(product)..failOrders=true;
    final store=JovxStoreController(app:app,repository:repository,deliveryRepository:_Delivery(),local:StoreLocalStorage(accountIdentity:()=>sessions.identity))..products=[product]..cart={product.id:1};
    final order=await store.createOrder();
    expect(order.total,204000);expect(store.lastOrder?.backendId,'confirmed-order');expect(store.cart,isEmpty);
    await Future<void>.delayed(Duration.zero);store.dispose();app.dispose();
  });

  test('late response from a former account cannot restore private orders or address',() async {
    final sessions=_Sessions();final app=_App(sessions);
    final repository=_StoreRepo(product)..pending=Completer<List<StoreOrder>>();
    final store=JovxStoreController(app:app,repository:repository,deliveryRepository:_Delivery())..address=const StoreAddress(street:'old account');
    final loading=store.loadOrders();
    sessions.identity='account-b';app.notifyListeners();
    expect(store.address.street,isEmpty);
    repository.pending!.complete([StoreOrder.fromJson({'id':'private-A'})]);
    await loading;
    expect(store.orders,isEmpty);expect(store.address.street,isEmpty);expect(store.memberError,isEmpty);
    store.dispose();app.dispose();
  });

  test('cancelled lines are identified separately from the remaining total',(){
    final order=StoreOrder.fromJson({'id':'split','total_syp':204000,'suborders':[{'status':'cancelled'},{'status':'pending'}],'items':[{'name':'Cancelled nuts','suborder_status':'cancelled'}]});
    expect(order.total,204000);expect(order.hasCancelledParts,isTrue);expect(order.items.single.displayName,contains('ملغى'));
  });
}

