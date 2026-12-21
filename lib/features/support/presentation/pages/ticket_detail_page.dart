import 'package:flutter/material.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/support_mock.dart';
import '../../domain/entities/ticket.dart';

class TicketDetailPage extends StatefulWidget {
  const TicketDetailPage({super.key, required this.ticketId});

  final String ticketId;

  @override
  State<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketDetailPage> {
  final reply = TextEditingController();
  late List<TicketMessage> messages;
  late Ticket ticket;
  bool closed = false;
  bool attached = false;

  @override
  void initState() {
    super.initState();
    ticket = mockTickets.firstWhere((t) => t.id == widget.ticketId, orElse: () => mockTickets.first);
    messages = List<TicketMessage>.from(ticket.messages);
    closed = ticket.isClosed;
  }

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> _confirmClose() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Close this ticket?'),
        content: const Text('You can always raise a new one.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Close ticket')),
        ],
      ),
    );
    if (ok == true) setState(() => closed = true);
  }

  void _send() {
    final text = reply.text.trim();
    if (text.isEmpty) return;
    setState(() {
      messages = [
        ...messages,
        TicketMessage(
          fromVendor: true,
          sender: 'You',
          text: text,
          time: 'Just now',
          attachmentName: attached ? 'attachment.png' : null,
        ),
      ];
      reply.clear();
      attached = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: '#${ticket.number}',
      route: AppRoutes.support,
      isRoot: false,
      actions: [
        if (!closed)
          TextButton(
            onPressed: _confirmClose,
            child: const Text('Close ticket', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
          ),
      ],
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.subject, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    TkBadge(closed ? 'Closed' : 'Open', color: closed ? AppColors.slate500 : AppColors.success),
                    const SizedBox(width: 8),
                    Expanded(child: Text(ticket.category, style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (_, i) => _Bubble(message: messages[i]),
            ),
          ),
          if (closed)
            Container(
              width: double.infinity,
              color: AppColors.slateBg,
              padding: const EdgeInsets.all(16),
              child: const Text(
                'This ticket is closed. You can always raise a new one.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.slate500),
              ),
            )
          else
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.borderSoft))),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: () => setState(() => attached = !attached),
                      icon: Icon(Icons.attach_file, color: attached ? AppColors.primary : AppColors.slate500),
                    ),
                    Expanded(
                      child: TextField(
                        controller: reply,
                        minLines: 1,
                        maxLines: 4,
                        decoration: const InputDecoration(hintText: 'Write a reply...'),
                      ),
                    ),
                    IconButton(onPressed: _send, icon: const Icon(Icons.send, color: AppColors.primary)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final TicketMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromVendor;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: mine ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: mine ? AppColors.primary.withValues(alpha: 0.3) : AppColors.borderSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.sender, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
            const SizedBox(height: 4),
            Text(message.text, style: const TextStyle(fontSize: 14, color: AppColors.text, height: 1.4)),
            if (message.attachmentName != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.attach_file, size: 14, color: AppColors.info),
                  const SizedBox(width: 4),
                  Text(message.attachmentName!, style: const TextStyle(fontSize: 12, color: AppColors.info)),
                ],
              ),
            ],
            const SizedBox(height: 6),
            Text(message.time, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}
