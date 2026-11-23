/// Match Arabic search words regardless of order, accents or tatweel.
String normalizeStoreSearch(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool matchesStoreSearch(String text, String query) {
  final haystack = normalizeStoreSearch(text);
  final words = normalizeStoreSearch(query);
  return words.isEmpty || words.split(' ').every(haystack.contains);
}
