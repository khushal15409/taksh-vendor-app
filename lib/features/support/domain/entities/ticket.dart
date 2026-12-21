class TicketMessage {
  const TicketMessage({
    required this.fromVendor,
    required this.sender,
    required this.text,
    required this.time,
    this.attachmentName,
  });
  final bool fromVendor;
  final String sender;
  final String text;
  final String time;
  final String? attachmentName;
}

class Ticket {
  const Ticket({
    required this.id,
    required this.number,
    required this.subject,
    required this.category,
    required this.status,
    required this.updatedAt,
    required this.messages,
  });
  final String id;
  final String number;
  final String subject;
  final String category;

  /// 'open' or 'closed'.
  final String status;
  final String updatedAt;
  final List<TicketMessage> messages;

  bool get isClosed => status == 'closed';
}
