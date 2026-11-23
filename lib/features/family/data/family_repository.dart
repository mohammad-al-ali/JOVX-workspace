import '../../../core/network/jovx_api.dart';
import '../../../core/network/jovx_endpoints.dart';
import '../../../core/storage/session_store.dart';

class FamilyRepository {
  final JovxApi api; final SessionStore sessions;
  FamilyRepository({JovxApi? api, SessionStore? sessions})
      : api=api??JovxApi(), sessions=sessions??SessionStore();

  Future<Map<String,dynamic>> load() async {
    final s=await sessions.readMember(); if(s==null) throw JovxApiException('AUTH_REQUIRED');
    return api.function(JovxEndpoints.memberFamily, method:'GET', session:s);
  }
  Future<Map<String,dynamic>> invite(String name,String phone,String relation) async {
    final s=await sessions.readMember(); if(s==null) throw JovxApiException('AUTH_REQUIRED');
    return api.function(JovxEndpoints.memberFamily, session:s,
      body:{'action':'invite','name':name,'phone':phone,'relation':relation});
  }
  Future<Map<String,dynamic>> remove(String id) async {
    final s=await sessions.readMember(); if(s==null) throw JovxApiException('AUTH_REQUIRED');
    return api.function(JovxEndpoints.memberFamily, session:s,
      body:{'action':'remove','family_link_id':id});
  }
}
