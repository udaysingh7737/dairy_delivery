import 'package:intl/intl.dart';

/// Money is integer paise everywhere (₹1 = 100 paise). Never a double.
/// Only this file turns paise into text.
final NumberFormat _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2);

/// 6000 → '₹60.00', 14000000 → '₹1,40,000.00' (Indian digit grouping).
String formatPaise(int paise) => _inr.format(paise / 100);

/// Whole rupees without paise when they're zero: 200000 → '₹2,000', 6050 → '₹60.50'.
String formatPaiseShort(int paise) {
  if (paise % 100 != 0) return formatPaise(paise);
  return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(paise ~/ 100);
}

/// Rupee chip amounts (₹500/₹1000/₹2000) → paise for the API.
int rupeesToPaise(int rupees) => rupees * 100;
