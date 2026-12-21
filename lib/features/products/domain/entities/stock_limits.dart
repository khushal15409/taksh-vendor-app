/// Vendor-defined thresholds for the red / yellow / green stock dot.
class StockLimits {
  const StockLimits({this.low = 10, this.high = 50});

  /// Red below this many units.
  final int low;

  /// Green above this many units.
  final int high;
}
