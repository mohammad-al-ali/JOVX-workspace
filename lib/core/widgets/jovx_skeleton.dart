import 'package:flutter/material.dart';
import '../design/jovx_colors.dart';
import '../design/jovx_radius.dart';

class JovxSkeletonBar extends StatefulWidget {
  final double height;
  final double? width;
  final double radius;
  final Color? baseColor;
  final Color? highlightColor;
  const JovxSkeletonBar({
    super.key,
    required this.height,
    this.width,
    this.radius = JovxRadii.sm,
    this.baseColor,
    this.highlightColor,
  });
  @override State<JovxSkeletonBar> createState()=>_JovxSkeletonBarState();
}
class _JovxSkeletonBarState extends State<JovxSkeletonBar> with SingleTickerProviderStateMixin {
  late final AnimationController c=AnimationController(vsync:this,duration:const Duration(milliseconds:900))..repeat(reverse:true);
  @override void dispose(){c.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:c,builder:(_,_)=>Container(
    height:widget.height,width:widget.width,
    decoration:BoxDecoration(color:Color.lerp(widget.baseColor ?? JovxColors.softGray,widget.highlightColor ?? JovxColors.mintSoft,c.value),borderRadius:BorderRadius.circular(widget.radius)),
  ));
}
