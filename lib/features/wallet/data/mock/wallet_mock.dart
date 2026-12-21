import '../../domain/entities/wallet_entry.dart';

class WalletSummary {
  const WalletSummary({
    required this.pending,
    required this.balance,
    required this.withdrawn,
    required this.waiting,
    required this.lifetime,
  });
  final double pending;
  final double balance;
  final double withdrawn;
  final double waiting;
  final double lifetime;
}

const WalletSummary mockWalletSummary = WalletSummary(
  pending: 8420.50,
  balance: 24650.00,
  withdrawn: 52000.00,
  waiting: 5000.00,
  lifetime: 81650.00,
);

const List<String> walletRanges = ['Today', 'Yesterday', '7 days', 'Month', 'All', 'Custom'];

const List<WalletEntry> mockWalletEntries = [
  WalletEntry(id: 'p1', title: 'Order #TK-10482', subtitle: 'Earned, paid after return window ends 28 Dec', date: '21 Dec 2026', amount: 1249.00, status: 'Pending', tab: 0),
  WalletEntry(id: 'p2', title: 'Order #TK-10477', subtitle: 'Earned, paid after return window ends 27 Dec', date: '20 Dec 2026', amount: 3890.50, status: 'Pending', tab: 0),
  WalletEntry(id: 'p3', title: 'Order #TK-10469', subtitle: 'Earned, paid after return window ends 26 Dec', date: '19 Dec 2026', amount: 3281.00, status: 'Pending', tab: 0),
  WalletEntry(id: 'd1', title: 'Order #TK-10391', subtitle: 'Collected at Pune collection centre', date: '18 Dec 2026', amount: 2150.00, status: 'Paid', tab: 1),
  WalletEntry(id: 'd2', title: 'Order #TK-10388', subtitle: 'Collected at Pune collection centre', date: '17 Dec 2026', amount: 799.00, status: 'Paid', tab: 1),
  WalletEntry(id: 'd3', title: 'Invoice INV-2026-0412', subtitle: 'Other credit: packaging refund', date: '15 Dec 2026', amount: 450.00, status: 'Paid', tab: 1),
  WalletEntry(id: 'w1', title: 'Withdrawal request', subtitle: 'Please send to my registered bank account', date: '20 Dec 2026', amount: 5000.00, status: 'Waiting', tab: 2),
  WalletEntry(id: 'w2', title: 'Withdrawal to HDFC ****4521', subtitle: 'UTR HDFCR52026121100123', date: '10 Dec 2026', amount: 20000.00, status: 'Approved', tab: 2),
  WalletEntry(id: 'w3', title: 'Withdrawal request', subtitle: 'Bank details mismatch', date: '02 Dec 2026', amount: 12000.00, status: 'Rejected', tab: 2),
];
