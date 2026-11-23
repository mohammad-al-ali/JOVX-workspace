import 'package:flutter/animation.dart';

abstract final class JovxMotionSpec {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const emphasis = Duration(milliseconds: 350);
  static const hero = Duration(milliseconds: 450);
  static const valueCount = Duration(milliseconds: 780);

  static const standardCurve = Curves.easeOutCubic;
  static const emphasizedCurve = Curves.easeOutQuart;
}
