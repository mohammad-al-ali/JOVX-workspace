import '../utils/jovx_currency.dart';
import 'jovx_l10n.dart';

/// What any field says when it refuses what was typed.
abstract final class JovxFieldStrings {
  static String get required => jovxL10n.fieldRequired;
  static String get phoneInvalid => jovxL10n.fieldPhoneInvalid;
  static String get pinSixDigits => jovxL10n.fieldPinSixDigits;
  static String get pinTooWeak => jovxL10n.fieldPinTooWeak;
  static String get recoveryCodeInvalid => jovxL10n.fieldRecoveryCodeInvalid;
  static String atMost(int max) => jovxL10n.fieldAtMost(JovxCurrency.format(max));
}
