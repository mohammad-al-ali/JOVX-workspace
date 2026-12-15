import 'package:flutter/services.dart';

/// What a phone field lets through: digits (Latin, Arabic or Persian), `+` and
/// spaces. What the number means is the server's decision alone; the app never
/// rewrites it before sending.
final jovxPhoneInput = FilteringTextInputFormatter.allow(RegExp('[0-9٠-٩۰-۹+ ]'));
