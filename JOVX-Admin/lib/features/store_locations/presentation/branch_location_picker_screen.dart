import '../../../core/location/jovx_location.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/admin_tokens.dart';
import '../../../core/utils/admin_numbers.dart';

class BranchLocationPickerScreen extends StatefulWidget {
  final LatLng? initial;
  const BranchLocationPickerScreen({super.key, this.initial});

  @override
  State<BranchLocationPickerScreen> createState() => _BranchLocationPickerScreenState();
}

class _BranchLocationPickerScreenState extends State<BranchLocationPickerScreen> {
  late LatLng selected = widget.initial ?? const LatLng(36.5024, 40.7477);
  late bool chosen = widget.initial != null;
  bool locating = false;
  final mapController = MapController();
  @override void dispose(){mapController.dispose();super.dispose();}
  Future<void> locate() async {
    if(locating)return;setState(()=>locating=true);
    try{final p=await locateJovx(maximumAccuracy:100);if(!mounted)return;setState((){selected=LatLng(p.latitude,p.longitude);chosen=true;});mapController.move(selected,16);}
    catch(e){if(mounted)showJovxLocationError(context,e);}
    finally{if(mounted)setState(()=>locating=false);}
  }
  Future<void> enterCoordinates() async {
    final lat=TextEditingController(text:chosen?'${selected.latitude}':''),lng=TextEditingController(text:chosen?'${selected.longitude}':'');
    String error='';
    final point=await showDialog<LatLng>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setLocal)=>AlertDialog(title:const Text('إدخال إحداثيات الفرع'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:lat,inputFormatters:const [AdminDecimalInputFormatter(signed:true)],keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),decoration:const InputDecoration(labelText:'خط العرض Latitude')),TextField(controller:lng,inputFormatters:const [AdminDecimalInputFormatter(signed:true)],keyboardType:const TextInputType.numberWithOptions(decimal:true,signed:true),decoration:const InputDecoration(labelText:'خط الطول Longitude')),if(error.isNotEmpty)Text(error)]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('إلغاء')),FilledButton(onPressed:(){final a=double.tryParse(lat.text.trim()),b=double.tryParse(lng.text.trim());if(!validCoordinates(a,b)){setLocal(()=>error='أدخل إحداثيات صحيحة: العرض ±90 والطول ±180.');return;}Navigator.pop(ctx,LatLng(a!,b!));},child:const Text('اعتماد'))])));
    // Dialog controllers are disposed after the closing animation.
    await Future<void>.delayed(const Duration(milliseconds:300));lat.dispose();lng.dispose();
    if(point!=null&&mounted){setState((){selected=point;chosen=true;});mapController.move(point,16);}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تحديد موقع الفرع'),actions:[IconButton(onPressed:locating?null:locate,tooltip:'موقعي الحالي',icon:const Icon(Icons.my_location)),IconButton(onPressed:enterCoordinates,tooltip:'إدخال الإحداثيات',icon:const Icon(Icons.edit_location_alt_outlined))]),
      body: Stack(
        children: [
          FlutterMap(
            mapController: mapController,
            options: MapOptions(
              initialCenter: selected,
              initialZoom: widget.initial == null ? 12 : 15,
              onTap: (_, point) => setState(() {selected = point;chosen=true;}),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.jovx.admin',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: selected,
                    width: 48,
                    height: 48,
                    child: const Icon(Icons.location_pin, color: AdminPalette.danger, size: 46),
                  ),
                ],
              ),
            ],
          ),
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: 16,
            child: SafeArea(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(
                      chosen ? '${selected.latitude.toStringAsFixed(6)}, ${selected.longitude.toStringAsFixed(6)}' : 'اضغط موقع الفرع على الخريطة أو أدخل إحداثياته',
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: chosen && !locating ? () => Navigator.pop(context, selected) : null,
                      icon: const Icon(Icons.check),
                      label: const Text('اعتماد الموقع'),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
