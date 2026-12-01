import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/features/grocery/data/grocery_repository.dart';
import 'package:jovx_flutter_clean/features/grocery/domain/grocery_models.dart';
import 'package:jovx_flutter_clean/features/grocery/presentation/grocery_orders_screen.dart';

class _Repository extends GroceryRepository {
  bool quoted=true;
  bool applied=false;
  int accepts=0;
  @override Future<List<GroceryOrder>> orders({int offset=0, int weekOffset=0}) async => [GroceryOrder.fromJson({
    'id':'grocery-order','order_number':'D-123','status':'awaiting_substitution',
    'estimated_total_syp':50000,
    'substitutions':[{'id':'substitution','order_item_id':'item','status':applied?'applied':'proposed','proposed_quantity':2,
      if(quoted)'product_name_snapshot':'بديل معلوم',
      if(quoted)'unit_code_snapshot':'piece',
      if(quoted)'charged_unit_price_snapshot_syp':25000,
      if(quoted)'max_total_snapshot_syp':50000,
    }],
  })];
  @override Future<void> decideSubstitution(String substitutionId,{required bool accept}) async {
    if(accept){accepts++;applied=true;}
  }
}

void main(){
  testWidgets('phone width shows substitute name quantity price and permits explicit consent',(tester) async {
    await tester.binding.setSurfaceSize(const Size(360,800));
    addTearDown(()=>tester.binding.setSurfaceSize(null));
    final repository=_Repository();
    await tester.pumpWidget(MaterialApp(home:GroceryOrdersScreen(repository:repository)));
    await tester.pumpAndSettle();
    expect(find.textContaining('بديل معلوم'),findsOneWidget);
    expect(find.textContaining('25,000'),findsOneWidget);
    expect(repository.accepts,0);
    final accept=find.byTooltip('قبول البديل بالسعر المعروض');
    await tester.ensureVisible(accept);await tester.tap(accept);await tester.pumpAndSettle();
    expect(repository.accepts,1);expect(find.byTooltip('قبول البديل بالسعر المعروض'),findsNothing);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('missing quote cannot be accepted blindly',(tester) async {
    final repository=_Repository()..quoted=false;
    await tester.pumpWidget(MaterialApp(home:GroceryOrdersScreen(repository:repository)));
    await tester.pumpAndSettle();
    expect(find.textContaining('تفاصيل هذا البديل غير مكتملة'),findsOneWidget);
    final acceptButton=find.byWidgetPredicate((widget)=>widget is IconButton && widget.tooltip=='قبول البديل بالسعر المعروض');
    expect(tester.widget<IconButton>(acceptButton).onPressed,isNull);
    expect(repository.accepts,0);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

