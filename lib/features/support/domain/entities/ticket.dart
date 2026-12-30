/// The order a ticket is about.
class TicketOrder {
  const TicketOrder({required this.id, required this.number, required this.placedOn});
  final int id;
  final String number;
  final String placedOn;
}

class TicketMessage {
  const TicketMessage({required this.mine, required this.text, required this.time, this.attachmentName, this.attachmentUrl});

  /// Written by the shop; otherwise by Taksh Support.
  final bool mine;
  final String text;
  final String time;
  final String? attachmentName;
  final String? attachmentUrl;
}

/// A question to the Taksh team, as the list shows it.
class Ticket {
  const Ticket({
    required this.id,
    required this.subject,
    required this.category,
    required this.status,
    required this.finished,
    required this.lastActivity,
    this.messagesCount = 0,
    this.order,
  });

  final int id;
  final String subject;
  final String category;

  /// open, in_progress, resolved or closed.
  final String status;

  /// Resolved or closed: no more replies.
  final bool finished;
  final String lastActivity;
  final int messagesCount;
  final TicketOrder? order;

  /// The web panel's words for it.
  String get statusLabel => switch (status) {
        'open' => 'Waiting on us',
        'in_progress' => 'We are on it',
        'resolved' => 'Resolved',
        'closed' => 'Closed',
        _ => status,
      };
}

/// One ticket with its conversation.
class TicketDetail {
  const TicketDetail({required this.ticket, required this.openedAt, required this.messages});
  final Ticket ticket;
  final String openedAt;
  final List<TicketMessage> messages;
}

/// The list's tabs. [key] is what the API calls them.
enum TicketFilter {
  all('all', 'All'),
  open('open', 'Open'),
  finished('closed', 'Finished');

  const TicketFilter(this.key, this.label);
  final String key;
  final String label;
}

class TicketCategory {
  const TicketCategory(this.key, this.label);
  final String key;
  final String label;
}

class TicketsPageData {
  const TicketsPageData({
    required this.items,
    required this.counts,
    required this.categories,
    required this.page,
    required this.lastPage,
  });
  final List<Ticket> items;
  final Map<TicketFilter, int> counts;
  final List<TicketCategory> categories;
  final int page;
  final int lastPage;
}

/// What the new ticket form needs.
class TicketFormOptions {
  const TicketFormOptions({required this.categories, this.order});
  final List<TicketCategory> categories;
  final TicketOrder? order;
}
