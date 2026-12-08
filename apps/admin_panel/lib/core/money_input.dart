/// Rupees typed by an admin ("60", "60.5", "1,200.00") → integer paise.
/// Parsed from the text, never through a double, so ₹0.29 can't become 28 paise.
/// Returns null for anything that is not a plain amount with at most 2 decimals.
int? parseRupeesToPaise(String input) {
  final text = input.trim().replaceAll(',', '').replaceFirst('₹', '').trim();
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text);
  if (match == null) return null;
  final rupees = int.parse(match.group(1)!);
  final paise = int.parse((match.group(2) ?? '').padRight(2, '0'));
  return rupees * 100 + paise;
}

/// 6000 → "60", 6050 → "60.50": for pre-filling a rupee text field.
String paiseToRupeesInput(int paise) {
  final whole = paise ~/ 100;
  final frac = paise % 100;
  return frac == 0 ? '$whole' : '$whole.${frac.toString().padLeft(2, '0')}';
}
