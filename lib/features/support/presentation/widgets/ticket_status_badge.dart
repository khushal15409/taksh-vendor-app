import 'package:flutter/material.dart';

import '../../../../core/widgets/widgets.dart';
import '../../domain/entities/ticket.dart';

/// Where the ticket stands, in the web panel's words and colours.
class TicketStatusBadge extends StatelessWidget {
  const TicketStatusBadge(this.ticket, {super.key});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) => TkBadge(
        ticket.statusLabel,
        color: switch (ticket.status) {
          'open' => const Color(0xFFB45309),
          'in_progress' => const Color(0xFF1D4ED8),
          'resolved' => const Color(0xFF15803D),
          _ => const Color(0xFF475569),
        },
      );
}
