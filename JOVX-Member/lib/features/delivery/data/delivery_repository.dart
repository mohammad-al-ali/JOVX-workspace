import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';
import '../domain/delivery_models.dart';

class DeliveryRepository {
  final JovxApi api;
  final SessionStore sessions;
  DeliveryRepository({JovxApi? api,SessionStore? sessions}):api=api??JovxApi(),sessions=sessions??SessionStore();

  Future<dynamic> _session() async {
    final session=await sessions.readMember();
    if(session==null) throw JovxApiException('AUTH_REQUIRED');
    return session;
  }

  Future<Map<String,dynamic>> handoffCode(String suborderId) async {
    final session=await _session();
    return api.function(
      JovxEndpoints.memberFulfillment,
      session:session,
      body:{'action':'handoff_code','suborder_id':suborderId},
    );
  }

  Future<List<JovxSavedAddress>> addresses() async {
    final session=await _session();
    final data=await api.function(JovxEndpoints.memberCheckout,method:'GET',session:session);
    return (data['addresses'] as List? ?? const []).whereType<Map>().map((e)=>JovxSavedAddress.fromJson(Map<String,dynamic>.from(e))).toList();
  }

  Future<JovxSavedAddress> saveAddress(Map<String,dynamic> address,{String? id}) async {
    final session=await _session();
    final data=await api.function(JovxEndpoints.memberCheckout,session:session,body:{'action':'save_address','id':id,'address':address});
    final raw=Map<String,dynamic>.from(data['address'] as Map? ?? const {});
    if(raw.isEmpty) throw JovxApiException('ADDRESS_SAVE_FAILED');
    return JovxSavedAddress.fromJson(raw);
  }

  Future<void> deleteAddress(String id) async {
    final session=await _session();
    await api.function(JovxEndpoints.memberCheckout,session:session,body:{'action':'delete_address','id':id});
  }

  Future<JovxDeliveryQuote> quote({required List<Map<String,dynamic>> items,required Map<String,String> delivery,required Map<String,dynamic> address,required Map<String,Map<String,dynamic>> fulfillmentOptions}) async {
    final session=await _session();
    final data=await api.function(JovxEndpoints.memberCheckout,session:session,body:{'action':'quote','items':items,'delivery':delivery,'address':address,'fulfillment_options':fulfillmentOptions});
    return JovxDeliveryQuote.fromJson(data);
  }

  Future<Map<String,dynamic>> createOrder({required List<Map<String,dynamic>> items,required Map<String,String> delivery,required Map<String,dynamic> address,required String paymentMethod,required String idempotencyKey,required Map<String,Map<String,dynamic>> fulfillmentOptions}) async {
    final session=await _session();
    return api.function(JovxEndpoints.memberCheckout,session:session,body:{'action':'create_order','items':items,'delivery':delivery,'address':address,'payment_method':paymentMethod,'idempotency_key':idempotencyKey,'fulfillment_options':fulfillmentOptions});
  }
}
