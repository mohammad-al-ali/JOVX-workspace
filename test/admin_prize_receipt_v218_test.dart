import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/data/admin_repository.dart';
import 'package:jovx_admin_flutter/features/daily_rewards/admin_prize_receipt_screen.dart';
class ReceiptRepo implements AdminRepository {
 final calls=<String>[];bool delivered=false;
 Map<String,dynamic> get item=>{'claim_id':'award','reward_name':'جائزة اختبار','member_name':'عضو تجريبي','state':delivered?'delivered':'ready'};
 @override Future<Map<String,dynamic>> dailyDelivery(String action,[Map<String,dynamic> body=const{}])async{
  calls.add(action);if(action.endsWith('_list'))return {'items':[item],'has_more':false};
  if(action=='confirm')delivered=true;return {'item':item};
 }
 @override dynamic noSuchMethod(Invocation i)=>super.noSuchMethod(i);
}
void main(){
 testWidgets('admin inspects then confirms with separate confirmation',(t)async{
  final repo=ReceiptRepo();await t.pumpWidget(MaterialApp(home:AdminPrizeReceiptScreen(repository:repo)));await t.pumpAndSettle();
  await t.enterText(find.byType(TextField),'JDR1:${'a'*48}');await t.tap(find.text('التحقق من الرمز'));await t.pumpAndSettle();expect(repo.calls,isNot(contains('confirm')));
  await t.ensureVisible(find.widgetWithText(FilledButton,'تأكيد تسليم الجائزة'));await t.tap(find.widgetWithText(FilledButton,'تأكيد تسليم الجائزة'));await t.pumpAndSettle();
  await t.tap(find.text('إلغاء'));await t.pumpAndSettle();expect(repo.calls,isNot(contains('confirm')));
  await t.tap(find.widgetWithText(FilledButton,'تأكيد تسليم الجائزة'));await t.pumpAndSettle();await t.tap(find.text('تم التسليم'));await t.pumpAndSettle();
  expect(repo.calls.where((x)=>x=='confirm').length,1);expect(find.widgetWithText(FilledButton,'تأكيد تسليم الجائزة'),findsNothing);
 });
}
