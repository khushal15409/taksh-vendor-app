/// One item asked for. [sent] is how many admin or a center has sent.
class SupplyLine {
  const SupplyLine({required this.item, required this.qty, this.sent = 0});
  final String item;
  final int qty;
  final int sent;
}

/// The page's tabs, with the web panel's names. [key] is what the API calls them.
enum SupplyStage {
  waiting('pending', 'Waiting', 'Nothing is waiting on admin right now.'),
  approved('approved', 'Approved', 'Nothing has been approved yet.'),
  turnedDown('rejected', 'Turned down', 'Nothing of yours has been turned down.');

  const SupplyStage(this.key, this.label, this.emptyText);
  final String key;
  final String label;
  final String emptyText;
}

class SupplyMessage {
  const SupplyMessage({required this.from, required this.text});

  /// vendor (this shop), admin, system or warehouse (the center).
  final String from;
  final String text;

  String get sender => from == 'vendor'
      ? 'You'
      : from.isEmpty
          ? 'Taksh'
          : '${from[0].toUpperCase()}${from.substring(1)}';
}

class SupplyRequest {
  const SupplyRequest({
    required this.id,
    required this.number,
    required this.date,
    required this.lines,
    required this.totalItems,
    required this.totalAmount,
    required this.status,
    required this.statusLabel,
    required this.canReceive,
    this.receivedOn,
    this.messages = const [],
  });

  final int id;
  final String number;
  final String date;
  final List<SupplyLine> lines;
  final int totalItems;
  final double totalAmount;

  /// Pending | AwaitingCenter | CenterRejected | AwaitingReceipt | Received | Rejected
  final String status;
  final String statusLabel;

  /// The goods are on their way, so they can be marked received.
  final bool canReceive;
  final String? receivedOn;
  final List<SupplyMessage> messages;

  SupplyRequest withMessage(SupplyMessage message) => SupplyRequest(
        id: id,
        number: number,
        date: date,
        lines: lines,
        totalItems: totalItems,
        totalAmount: totalAmount,
        status: status,
        statusLabel: statusLabel,
        canReceive: canReceive,
        receivedOn: receivedOn,
        messages: [...messages, message],
      );
}

/// What the shop held of one item on one day.
class StockRow {
  const StockRow({
    required this.date,
    required this.item,
    required this.opening,
    required this.cameIn,
    required this.total,
    required this.used,
    required this.left,
  });
  final String date;
  final String item;
  final int opening;
  final int cameIn;
  final int total;
  final int used;
  final int left;
}

class SupplyRequestsPage {
  const SupplyRequestsPage({required this.requests, required this.counts, required this.page, required this.lastPage});
  final List<SupplyRequest> requests;
  final Map<SupplyStage, int> counts;
  final int page;
  final int lastPage;
}

class SupplyStockPage {
  const SupplyStockPage({required this.rows, required this.page, required this.lastPage});
  final List<StockRow> rows;
  final int page;
  final int lastPage;
}

/// One line of the "Ask for supplies" form.
class NewSupplyLine {
  const NewSupplyLine({required this.item, required this.qty, required this.rate, required this.description});
  final String item;
  final int qty;
  final double rate;
  final String description;
}
