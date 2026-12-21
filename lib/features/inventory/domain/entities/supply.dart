class SupplyLine {
  const SupplyLine({required this.item, required this.qty, this.sent = 0});
  final String item;
  final int qty;
  final int sent;
}

/// status: Pending | AwaitingReceipt | Received | Rejected | CenterRejected
class SupplyRequest {
  SupplyRequest({
    required this.number,
    required this.date,
    required this.lines,
    required this.totalAmount,
    required this.status,
    this.receivedOn,
    List<String>? messages,
  }) : messages = messages ?? <String>[];

  final String number;
  final String date;
  final List<SupplyLine> lines;
  final double totalAmount;
  String status;
  String? receivedOn;
  final List<String> messages;

  int get totalItems => lines.fold<int>(0, (s, l) => s + l.qty);

  /// pending | approved | rejected
  String get stage {
    switch (status) {
      case 'Pending':
        return 'pending';
      case 'AwaitingReceipt':
      case 'Received':
        return 'approved';
      default:
        return 'rejected';
    }
  }
}

class StockRow {
  const StockRow({
    required this.date,
    required this.item,
    required this.opening,
    required this.cameIn,
    required this.used,
  });
  final String date;
  final String item;
  final int opening;
  final int cameIn;
  final int used;

  int get total => opening + cameIn;
  int get left => total - used;
}
