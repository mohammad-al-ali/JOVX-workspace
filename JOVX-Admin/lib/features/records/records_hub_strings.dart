/// Labels of the records directory.
abstract final class RecordsHubStrings {
  static const intro = 'اختر القسم ثم نوع السجل. تُرتَّب السجلات أسبوعيًا من السبت إلى الجمعة.';
  static String count(int records) => switch (records) {
    1 => 'سجل واحد',
    2 => 'سجلان',
    <= 10 => '$records سجلات',
    _ => '$records سجلًا',
  };
  static const searchHint = 'ابحث عن سجل مثل استبدال أو تجديد';
}
