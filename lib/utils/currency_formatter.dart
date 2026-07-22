import 'package:intl/intl.dart';

final NumberFormat _wholeNumberFormat = NumberFormat('#,##0', 'en_US');
final NumberFormat _decimalNumberFormat = NumberFormat('#,##0.00', 'en_US');

/// Formats amount in Pakistani Rupees (Rs.).
/// Examples:
/// - 150000 -> "Rs. 150,000"
/// - 250.5  -> "Rs. 250.50"
/// - 0      -> "Rs. 0"
String formatCurrency(num amount, {bool showSymbol = true}) {
  final isWhole = (amount % 1) == 0;
  final formattedStr = isWhole
      ? _wholeNumberFormat.format(amount)
      : _decimalNumberFormat.format(amount);

  return showSymbol ? 'Rs. $formattedStr' : formattedStr;
}

/// Compact currency format for huge numbers if needed
String formatCompactCurrency(num amount) {
  if (amount >= 10000000) {
    return 'Rs. ${(amount / 10000000).toStringAsFixed(2)} Cr';
  } else if (amount >= 100000) {
    return 'Rs. ${(amount / 100000).toStringAsFixed(2)} Lakh';
  } else {
    return formatCurrency(amount);
  }
}
