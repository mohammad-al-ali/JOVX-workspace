import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jovx_flutter_clean/core/design/jovx_theme.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_savings_card.dart';
import 'package:jovx_flutter_clean/features/home/presentation/home_v3_widgets.dart';
void main(){testWidgets('render actual IBM nested homepage card',(t)async{
 t.view.physicalSize=const Size(390,760);t.view.devicePixelRatio=1;
 addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
 final fonts=FontLoader('IBMPlexSansArabic')..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Regular.ttf'))..addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-Bold.ttf'));await fonts.load();
 final icons=FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));await icons.load();
 final key=GlobalKey();
 await t.pumpWidget(MaterialApp(theme:JovxPremiumTheme.light,home:Directionality(textDirection:TextDirection.rtl,child:RepaintBoundary(key:key,child:Scaffold(body:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
  const HomeV3Header(notificationBell:Icon(Icons.notifications_none)),
  const HomeSavingsCard(personalSavings:125000,familySavings:412500,cardPrice:190000,pointsBalance:1850,hasActivity:true,loading:false,unavailable:false,stale:false),
 ])))))));
 await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds:200)));
 await t.pump(const Duration(seconds:2));expect(t.takeException(),isNull);
 if(Platform.environment['HOME_PREVIEW']=='1')await t.runAsync(()async{
  final image=await (key.currentContext!.findRenderObject() as RenderRepaintBoundary).toImage(pixelRatio:2);
  final bytes=await image.toByteData(format:ui.ImageByteFormat.png);await File('/tmp/home1784-preview.png').writeAsBytes(bytes!.buffer.asUint8List());image.dispose();
 });
 await t.pumpWidget(const SizedBox());
});}
