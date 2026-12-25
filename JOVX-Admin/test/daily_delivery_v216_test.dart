import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/daily_rewards/daily_delivery_admin_screen.dart';
class DeliveryAdminRepo implements AdminRepository {
 final calls=<Map<String,dynamic>>[];bool assigned=false;
 @override dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
 @override Future<Map<String,dynamic>> dailyDelivery(String action,[Map<String,dynamic> body=const{}])async{
  calls.add({'action':action,...body});if(action=='options')return {'partners':[{'id':'partner','name':'محل الاختبار'}]};
  if(action=='configure'){assigned=true;return {'ok':true};}
  return {'items':[{'claim_id':'claim','reward_item_id':'reward','reward_name':'لفة شاورما','state':assigned?'ready':'unassigned'}],'has_more':false};
 }
}
void main(){testWidgets('admin assigns historical award after valid details',(t)async{
 final repo=DeliveryAdminRepo();await t.pumpWidget(MaterialApp(home:DailyDeliveryAdminScreen(repository:repo)));await t.pumpAndSettle();
 await t.tap(find.text('تحديد جهة الاستلام'));await t.pumpAndSettle();await t.tap(find.text('حفظ وتفعيل الاستلام'));await t.pumpAndSettle();
 expect(repo.calls.where((c)=>c['action']=='configure'),isEmpty);
 expect(find.byType(DropdownButtonFormField<String>),findsNothing);
 await t.enterText(find.byType(TextField).first,'شارع الاختبار');await t.enterText(find.byType(TextField).last,'٤٥');await t.tap(find.text('حفظ وتفعيل الاستلام'));await t.pumpAndSettle();
 expect(repo.calls.singleWhere((c)=>c['action']=='configure')['pickup_days'],45);expect(find.textContaining('جاهزة للاستلام'),findsOneWidget);
});}
