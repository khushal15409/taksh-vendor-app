/// The lists of the wallet page. [tab] and [sub] are what the API calls them; [statuses] are its status filter choices.
enum WalletList {
  pending('pending', null, {'waiting': 'Awaiting delivery', 'scheduled': 'Pay date set'}),
  orders('paid', 'orders', {'credit': 'Money in', 'debit': 'Charges'}),
  other('paid', 'other', {'credit': 'Added', 'debit': 'Deducted'}),
  withdrawals('withdrawals', null, {'pending': 'Waiting', 'approved': 'Paid to bank', 'rejected': 'Rejected'});

  const WalletList(this.tab, this.sub, this.statuses);
  final String tab;
  final String? sub;
  final Map<String, String> statuses;

  /// Order search and delivery type only apply to order money.
  bool get hasOrders => this == pending || this == orders;

  /// Pending shows everything; the other lists open on today.
  WalletRange get defaultRange => this == pending ? WalletRange.all : WalletRange.today;
}

enum WalletRange {
  today('today', 'Today'),
  yesterday('yesterday', 'Yesterday'),
  week('7d', 'Last 7 days'),
  month('month', 'This month'),
  all('all', 'All time'),
  custom('custom', 'Custom');

  const WalletRange(this.key, this.label);
  final String key;
  final String label;
}

const Map<String, String> walletDeliveryTypes = {'normal': 'Standard', '30_min': '30 min', '1_day': '1 day'};

/// What the list is narrowed to. [from] and [to] only count for [WalletRange.custom].
class WalletFilter {
  const WalletFilter({required this.range, this.from, this.to, this.type, this.status, this.search = ''});

  final WalletRange range;
  final DateTime? from;
  final DateTime? to;

  /// A [walletDeliveryTypes] key, or null for all.
  final String? type;

  /// A key of the list's statuses, or null for any.
  final String? status;
  final String search;

  WalletFilter withSearch(String text) =>
      WalletFilter(range: range, from: from, to: to, type: type, status: status, search: text);
}

enum WalletTone { green, red, amber, slate }

/// One row of any wallet list, worded by the server.
class WalletEntry {
  const WalletEntry({
    required this.title,
    required this.when,
    required this.amount,
    required this.badge,
    required this.tone,
    this.orderNumber,
    this.deliveryType,
    this.detail,
    this.receiptOrderId,
  });

  final String title;
  final String when;

  /// Below zero when money goes out.
  final double amount;
  final String badge;
  final WalletTone tone;
  final String? orderNumber;
  final String? deliveryType;
  final String? detail;

  /// The order whose payment receipt can be opened; null when there is none.
  final int? receiptOrderId;
}

/// Always: lifetime = balance + withdrawn + waiting.
class WalletSummary {
  const WalletSummary({
    this.pending = 0,
    this.balance = 0,
    this.withdrawn = 0,
    this.waiting = 0,
    this.lifetime = 0,
    this.waitingRequests = 0,
  });

  final double pending;

  /// Free to withdraw.
  final double balance;
  final double withdrawn;

  /// Asked for, not yet approved or rejected by admin.
  final double waiting;
  final double lifetime;
  final int waitingRequests;
}

/// A month the tax summary can be made for: value 2026-12, label December 2026.
class TaxMonth {
  const TaxMonth(this.value, this.label);
  final String value;
  final String label;
}

class WalletPageData {
  const WalletPageData({
    required this.items,
    required this.summary,
    required this.counts,
    required this.taxMonths,
    required this.companyReady,
    required this.page,
    required this.lastPage,
    required this.total,
  });

  final List<WalletEntry> items;
  final WalletSummary summary;

  /// Rows per API tab name, whatever is filtered.
  final Map<String, int> counts;
  final List<TaxMonth> taxMonths;

  /// False while Taksh's own name and GSTIN are missing on the papers.
  final bool companyReady;
  final int page;
  final int lastPage;
  final int total;
}
