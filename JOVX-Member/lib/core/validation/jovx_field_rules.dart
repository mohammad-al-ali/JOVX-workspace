import '../utils/jovx_digits_input.dart';

/// What a field refuses before anything is sent, so the person reads the reason at once.
/// A first line only: the server checks everything again and its answer is the last word.
/// Never stricter than the server, or a value it accepts could not be typed.
abstract final class JovxFieldRules {
  /// The largest amount of one sale or price (`SalesModels.MAX_AMOUNT`, `CatalogDtos`).
  static const maxAmount = 1000000000000;

  /// The most points one piece of a product gives in a sale (`SalesDtos.MAX_UNIT_POINTS`).
  static const maxUnitPoints = 1000000000;
  static const maxStock = 1000000;

  static final _pin = RegExp(r'^[0-9]{6}$');

  /// The server's own list (`WeakPins`): a PIN a person chooses may not be one of these.
  static const _weakPins = {
    '000000', '111111', '222222', '333333', '444444', '555555', '666666', '777777', '888888', '999999', //
    '012345', '123456', '234567', '345678', '456789', //
    '987654', '876543', '765432', '654321', '543210',
  };

  static bool isPin(String text) => _pin.hasMatch(text);
  static bool isWeakPin(String text) => _weakPins.contains(text);

  static final _phoneSeparators = RegExp(r'[\s().\-\u200B-\u200F\u202A-\u202E\u2066-\u2069]');
  static final _international = RegExp(r'^[1-9][0-9]{6,14}$');
  static final _syrian = RegExp(r'^0?(?:[59][0-9]{8}|[1-4][0-9]{7,8}|5[0-9]{7})$');

  /// A number with a country code (`+` or `00`), or a Syrian one typed without it. The
  /// shape only: the server knows every country's numbering plan.
  static bool isPhone(String text) {
    if (text.length > 64) return false;
    var digits = JovxDigitsInputFormatter.latin(text).replaceAll(_phoneSeparators, '');
    final withCode = digits.startsWith('+') || digits.startsWith('00');
    if (withCode) digits = digits.substring(digits.startsWith('+') ? 1 : 2);
    final syrian = digits.startsWith('963') && _syrian.hasMatch(digits.substring(3));
    if (withCode) return digits.startsWith('963') ? syrian : _international.hasMatch(digits);
    return syrian || _syrian.hasMatch(digits);
  }

  static final _recoveryCode = RegExp(r'^(?:RC)?[A-Z0-9]{12}$');

  /// `RC-XXXX-XXXX-XXXX`, in any case, with or without the dashes and the prefix.
  static bool isRecoveryCode(String text) =>
      _recoveryCode.hasMatch(text.toUpperCase().replaceAll(RegExp(r'[\s-]'), ''));

  static bool isInstagramLink(String text) => _isLink(text, const ['instagram.com']);
  static bool isFacebookLink(String text) => _isLink(text, const ['facebook.com', 'fb.com', 'fb.me']);
  static bool isWebsiteLink(String text) => _isLink(text, null);

  /// A full http(s) link; on one of [hosts] when they are given.
  static bool _isLink(String text, List<String>? hosts) {
    final value = text.trim();
    if (value.length > 300 || value.contains(RegExp(r'[\s\\]'))) return false;
    final link = Uri.tryParse(value);
    if (link == null || (link.scheme != 'http' && link.scheme != 'https') || link.userInfo.isNotEmpty) return false;
    final host = link.host.toLowerCase();
    return hosts == null
        ? host.contains('.') && !host.startsWith('.') && !host.startsWith('[')
        : hosts.any((h) => host == h || host.endsWith('.$h'));
  }
}
