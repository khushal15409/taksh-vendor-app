import '../../domain/entities/ticket.dart';

/// value -> label, same as TicketController::categories().
const Map<String, String> ticketCategories = {
  'orders': 'Orders',
  'products': 'Products',
  'payments': 'Payments & Settlements',
  'account': 'Account & Settings',
  'general': 'General',
};

const List<Ticket> mockTickets = [
  Ticket(
    id: '1',
    number: 'TKT-1042',
    subject: 'Payout for order TK-10391 not received',
    category: 'Payments & Settlements',
    status: 'open',
    updatedAt: '21 Dec 2026, 10:42 AM',
    messages: [
      TicketMessage(fromVendor: true, sender: 'You', text: 'The parcel was collected on 18 Dec but the amount is not in my wallet yet. Please check.', time: '20 Dec 2026, 6:15 PM'),
      TicketMessage(fromVendor: false, sender: 'Taksh Support', text: 'Hello Rajesh, we are checking with the collection centre. Could you share the collection receipt?', time: '21 Dec 2026, 10:42 AM'),
    ],
  ),
  Ticket(
    id: '2',
    number: 'TKT-1031',
    subject: 'Product approval pending for 3 days',
    category: 'Products',
    status: 'open',
    updatedAt: '19 Dec 2026, 4:10 PM',
    messages: [
      TicketMessage(fromVendor: true, sender: 'You', text: 'My product "Bluetooth Speaker 20W" is still under review.', time: '18 Dec 2026, 11:00 AM'),
      TicketMessage(fromVendor: false, sender: 'Taksh Support', text: 'We have escalated it to the catalogue team.', time: '19 Dec 2026, 4:10 PM'),
    ],
  ),
  Ticket(
    id: '3',
    number: 'TKT-0987',
    subject: 'Change registered mobile number',
    category: 'Account & Settings',
    status: 'closed',
    updatedAt: '02 Dec 2026, 1:05 PM',
    messages: [
      TicketMessage(fromVendor: true, sender: 'You', text: 'Please update my business mobile to 9822012345.', time: '01 Dec 2026, 9:30 AM'),
      TicketMessage(fromVendor: false, sender: 'Taksh Support', text: 'Done. Your mobile number has been updated.', time: '02 Dec 2026, 1:05 PM'),
    ],
  ),
];
