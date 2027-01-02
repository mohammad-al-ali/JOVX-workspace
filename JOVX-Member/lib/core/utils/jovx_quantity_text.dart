/// A product's name with how many of it, for a right-to-left line.
///
/// Each part is isolated: without that, a name that mixes Arabic and Latin
/// letters («كنزbfy») is reordered around the number, and the quantity shows in
/// the middle of the name.
String jovxQuantityText(String name, String quantity) =>
    '\u2068$name\u2069 \u2066×$quantity\u2069';
