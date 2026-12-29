import 'jovx_l10n.dart';

/// Words shared by the common widgets in `core/widgets` (Arabic, RTL).
/// Feature screens keep their own wording in their own strings class and pass
/// it to the widgets; these are only the defaults.
abstract final class JovxCommonStrings {
  /// Label of the retry button of an error state.
  static String get retry => jovxL10n.commonRetry;
}
