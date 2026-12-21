class ReturnStep {
  const ReturnStep(this.label, this.at);
  final String label;

  /// Null when the step has not happened yet.
  final String? at;
}

class ReturnOrder {
  const ReturnOrder({
    required this.id,
    required this.orderNumber,
    required this.product,
    required this.options,
    required this.sku,
    required this.qty,
    required this.reason,
    required this.approvedDate,
    required this.approvedAt,
    required this.arrived,
    required this.returnCharge,
    required this.selling,
    required this.takshCharge,
    required this.youGet,
    required this.steps,
    this.qcStatus,
    this.qcNotes,
  });

  final String id;
  final String orderNumber;
  final String product;
  final String options;
  final String sku;
  final int qty;
  final String reason;
  final String approvedDate;
  final String approvedAt;

  /// true = "Returned" tab (back with the vendor), false = "On the way".
  final bool arrived;
  final double returnCharge;
  final double selling;
  final double takshCharge;
  final double youGet;
  final List<ReturnStep> steps;
  final String? qcStatus;
  final String? qcNotes;
}
