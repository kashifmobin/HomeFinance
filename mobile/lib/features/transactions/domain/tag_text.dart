/// Tag rules (TXN-05), the same on device and server (`transaction_tags_tag_check`).
abstract final class TagText {
  static const int maxLength = 30;
  static const int maxPerEntry = 10;

  /// "  #Eid  Gifts " → "eid gifts". Null when nothing is left.
  static String? normalise(String raw) {
    var t = raw.trim();
    while (t.startsWith('#')) {
      t = t.substring(1).trimLeft();
    }
    t = t.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    return t.isEmpty ? null : t;
  }

  /// Splits typed text on commas (Latin or Urdu `،`) into normalised tags.
  static List<String> parse(String text) => [
    for (final part in text.split(RegExp('[,\u060C]'))) ?normalise(part),
  ];

  /// Normalised, de-duplicated, in first-seen order.
  static List<String> clean(Iterable<String> tags) {
    final out = <String>[];
    for (final t in tags) {
      final n = normalise(t);
      if (n != null && !out.contains(n)) out.add(n);
    }
    return out;
  }
}
