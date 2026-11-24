import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jovx_flutter_clean/core/network/jovx_api.dart';
import 'package:jovx_flutter_clean/core/storage/session_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/data/daily_delivery_repository.dart';
import 'package:jovx_flutter_clean/features/daily_rewards/presentation/daily_prizes_screen.dart';
class FakeDelivery implements DailyDeliveryRepository {
 final calls=<String>[];bool delivered=false;
 Map<String,dynamic> get item=>{'claim_id':'award','reward_name':'لفة شاورما','member_name':'عضو تجريبي','partner_name':'المحل','pickup_address':'عنوان المحل','state':delivered?'delivered':'ready','expires_at':'2099-01-01T00:00:00Z'};
 @override Future<Map<String,dynamic>> call(String action,[Map<String,dynamic> body=const{}])async{
  calls.add(action);if(action.endsWith('_list'))return {'items':[item],'has_more':false};
  if(action=='issue_token')return {'token':'JDR1:${'a'*48}','token_expires_at':'2099-01-01T00:00:00Z'};
  if(action=='confirm')delivered=true;return {'item':item};
 }
 @override dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
void main(){
 test('delivery uses existing endpoint and customer session',() async {
  FlutterSecureStorage.setMockInitialValues({}); final sessions=SessionStore();
  await sessions.writeMember(const StoredSession(accessToken:'member-test',refreshToken:'r',expiresAt:4102444800));
  final api=JovxApi(sessions:sessions,client:MockClient((req) async {
   expect(req.url.path,endsWith('/member-daily-rewards'));
   expect(req.headers['Authorization'],'Bearer member-test');
   final body=jsonDecode(req.body) as Map;expect(body['action'],'delivery');expect(body['delivery_action'],'member_list');
   return http.Response('{"items":[],"has_more":false}',200);
  }));
  await DailyDeliveryRepository(sessions:sessions,api:api).call('member_list');
 });

 testWidgets('customer finds award and explicitly requests receipt token',(t)async{
  final repo=FakeDelivery();await t.pumpWidget(MaterialApp(home:DailyPrizesScreen(repository:repo)));await t.pumpAndSettle();
  await t.tap(find.text('لفة شاورما'));await t.pumpAndSettle();expect(find.text('العنوان: عنوان المحل'),findsOneWidget);expect(repo.calls,isNot(contains('issue_token')));
  await t.tap(find.widgetWithText(FilledButton,'استلام جائزتي'));await t.pumpAndSettle();expect(repo.calls,contains('issue_token'));await t.drag(find.byType(ListView),const Offset(0,-500));await t.pumpAndSettle();expect(find.text('JDR1:${'a'*48}'),findsOneWidget);
 });
 testWidgets('unassigned and delivered awards cannot issue token',(t)async{
  final repo=FakeDelivery();for(final state in ['unassigned','delivered','expired']){
   await t.pumpWidget(MaterialApp(home:DailyPrizeDetails(key:ValueKey(state),item:{...repo.item,'state':state},repository:repo)));await t.pumpAndSettle();expect(find.byType(FilledButton),findsNothing);
  }expect(repo.calls,isEmpty);
 });
}
