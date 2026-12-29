import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';

AppLocalizations _current = lookupAppLocalizations(const Locale('ar'));

/// The texts of the chosen language, for widgets and for code that has no
/// [BuildContext] (controllers, repositories, notification handlers).
AppLocalizations get jovxL10n => _current;

/// The direction the chosen language is written in, as its .arb file says.
TextDirection get jovxTextDirection =>
    _current.textDirection == 'ltr' ? TextDirection.ltr : TextDirection.rtl;

void useJovxLanguage(String code) => _current = lookupAppLocalizations(Locale(code));
