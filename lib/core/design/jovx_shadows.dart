import 'package:flutter/material.dart';

abstract final class JovxShadows {
  static const hero = <BoxShadow>[
    BoxShadow(color: Color(0x120D1110), blurRadius: 22, offset: Offset(0, 8)),
  ];
  static const card = <BoxShadow>[
    BoxShadow(color: Color(0x080D1110), blurRadius: 12, offset: Offset(0, 4)),
  ];
  static const floating = <BoxShadow>[
    BoxShadow(color: Color(0x0D0D1110), blurRadius: 16, offset: Offset(0, 6)),
  ];

  // Lifted surfaces (moved from the former JovxElevation; values unchanged).
  static const premiumLift = <BoxShadow>[
    BoxShadow(color: Color(0x160D1110), blurRadius: 28, offset: Offset(0, 12)),
  ];
  static const softLift = <BoxShadow>[
    BoxShadow(color: Color(0x0A0D1110), blurRadius: 16, offset: Offset(0, 7)),
  ];

  // V3 semantic aliases. Keep these names stable for shared chrome.
  static const soft = card;
  static const premium = hero;
}
