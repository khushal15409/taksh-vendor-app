/// One row in the wallet (an earning, a payout or a withdrawal request).
class WalletEntry {
  const WalletEntry({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.amount,
    required this.status,
    required this.tab,
  });

  final String id;
  final String title;
  final String subtitle;
  final String date;
  final double amount;

  /// Badge text, e.g. Pending, Paid, Approved, Waiting, Rejected.
  final String status;

  /// 0 = Pending, 1 = Paid, 2 = Withdrawals.
  final int tab;
}
