/// Groups a count the Indian way, e.g. 1204 -> "1,204".
String grouped(int value) => inr(value, decimals: 0).replaceFirst('\u20B9', '');

/// Drops a needless ".0": 94.0 -> "94", 94.1 -> "94.1".
String trimmed(double value) =>
    value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

/// Formats [value] as Indian-grouped rupees, e.g. 184500 -> "₹1,84,500.00".
String inr(num value, {int decimals = 2}) {
  final fixed = value.toStringAsFixed(decimals);
  final parts = fixed.split('.');
  var whole = parts[0];
  final negative = whole.startsWith('-');
  if (negative) whole = whole.substring(1);
  String grouped;
  if (whole.length <= 3) {
    grouped = whole;
  } else {
    final last3 = whole.substring(whole.length - 3);
    var rest = whole.substring(0, whole.length - 3);
    final buf = <String>[];
    while (rest.length > 2) {
      buf.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) buf.insert(0, rest);
    grouped = '${buf.join(',')},$last3';
  }
  final frac = parts.length > 1 ? '.${parts[1]}' : '';
  return '${negative ? '-' : ''}\u20B9$grouped$frac';
}
