/// Keeps digits only, turning Urdu/Arabic-Indic digits (۰–۹, ٠–٩) into 0–9, since Urdu
/// keyboards type those by default. Stops after [max] digits when given.
String asciiDigits(String input, {int? max}) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    if (max != null && out.length >= max) break;
    final digit = switch (rune) {
      >= 0x30 && <= 0x39 => rune - 0x30, // 0-9
      >= 0x06F0 && <= 0x06F9 => rune - 0x06F0, // ۰-۹ (Urdu, Persian)
      >= 0x0660 && <= 0x0669 => rune - 0x0660, // ٠-٩ (Arabic)
      _ => null,
    };
    if (digit != null) out.write(digit);
  }
  return out.toString();
}
