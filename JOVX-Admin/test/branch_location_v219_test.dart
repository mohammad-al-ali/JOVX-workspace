import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_admin_flutter/features/store_locations/presentation/branch_location_picker_screen.dart';
void main(){testWidgets('branch map needs explicit location before saving',(t) async {
 await t.pumpWidget(const MaterialApp(home:BranchLocationPickerScreen()));
 await t.pump();
 final button=t.widget<FilledButton>(find.widgetWithText(FilledButton,'اعتماد الموقع'));
 expect(button.onPressed,isNull);
 expect(find.byTooltip('إدخال الإحداثيات'),findsOneWidget);
 await t.pumpWidget(const SizedBox());
});}
