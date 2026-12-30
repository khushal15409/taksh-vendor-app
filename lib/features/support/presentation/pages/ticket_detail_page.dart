import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/domain/entities/registration.dart' show PickedDoc;
import '../../../auth/presentation/widgets/upload_tile.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/ticket_cubit.dart';
import '../widgets/ticket_status_badge.dart';

/// One ticket: the conversation with Taksh Support, a reply box, and closing it.
class TicketDetailPage extends StatelessWidget {
  const TicketDetailPage({super.key, required this.ticketId});
  final String ticketId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => sl<TicketCubit>(param1: ticketId)..load(), child: _TicketView(ticketId));
  }
}

/// Above the reply box, so the vendor can go on writing.
void _say(BuildContext context, String text) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(
    content: Text(text),
    behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
  ));

/// Opens an attachment in the phone's browser / viewer.
Future<void> _openFile(BuildContext context, String url) async {
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) _say(context, 'Could not open the file.');
}

class _TicketView extends StatefulWidget {
  const _TicketView(this.ticketId);
  final String ticketId;

  @override
  State<_TicketView> createState() => _TicketViewState();
}

class _TicketViewState extends State<_TicketView> {
  final _reply = TextEditingController();
  final _scroll = ScrollController();
  PickedDoc? _file;

  TicketCubit get _cubit => context.read<TicketCubit>();

  @override
  void dispose() {
    _reply.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// On the newest message, the way a chat should be.
  void _toNewest() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });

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
    if (ok != true || !mounted) return;
    final (_, message) = await _cubit.closeTicket();
    if (mounted) _say(context, message);
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty) return;
    final (sent, message) = await _cubit.reply(text, _file);
    if (!mounted) return;
    if (sent) {
      _reply.clear();
      setState(() => _file = null);
    }
    _say(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TicketCubit, TicketState>(
      listenWhen: (p, c) => (p.detail?.messages.length ?? 0) != (c.detail?.messages.length ?? 0),
      listener: (_, __) => _toNewest(),
      builder: (context, s) {
        final d = s.detail;
        return TkScaffold(
          title: 'Ticket #${widget.ticketId}',
          route: AppRoutes.support,
          isRoot: false,
          actions: [
            if (d != null && !d.ticket.finished)
              TextButton(
                onPressed: s.busy ? null : _confirmClose,
                child: const Text('Close ticket', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)),
              ),
          ],
          body: d == null
              ? TkLoadOrRetry(error: s.error, onRetry: _cubit.load)
              : Column(
                  children: [
                    _header(d),
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async {
                          final error = await _cubit.load();
                          if (error != null && context.mounted) _say(context, error);
                        },
                        child: SingleChildScrollView(
                          controller: _scroll,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (d.ticket.order != null) _OrderCard(order: d.ticket.order!),
                              for (final m in d.messages) _Bubble(message: m),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (d.ticket.finished) _finished() else _replyBox(s.busy),
                  ],
                ),
        );
      },
    );
  }

  Widget _header(TicketDetail d) => Container(
        width: double.infinity,
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(d.ticket.subject, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 6),
            Row(
              children: [
                TicketStatusBadge(d.ticket),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [if (d.ticket.category.isNotEmpty) d.ticket.category, 'Opened ${d.openedAt}'].join(' \u00b7 '),
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _finished() => SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          color: AppColors.slateBg,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            children: [
              const Text('This ticket is finished, so you cannot reply on it.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.slate500)),
              TextButton(onPressed: () => context.push(AppRoutes.ticketCreate), child: const Text('Raise a new one')),
            ],
          ),
        ),
      );

  Widget _replyBox(bool busy) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.borderSoft))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_file != null)
                Row(
                  children: [
                    const SizedBox(width: 12),
                    const Icon(Icons.check_circle, size: 16, color: AppColors.success),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_file!.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                    ),
                    IconButton(
                      tooltip: 'Remove the file',
                      onPressed: busy ? null : () => setState(() => _file = null),
                      icon: const Icon(Icons.close, size: 18, color: AppColors.slate500),
                    ),
                  ],
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'Add a photo or a PDF',
                    onPressed: busy ? null : () => pickDocument(context, onPicked: (d) => setState(() => _file = d)),
                    icon: Icon(Icons.attach_file, color: _file != null ? AppColors.primary : AppColors.slate500),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _reply,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 16000,
                      readOnly: busy,
                      decoration: const InputDecoration(hintText: 'Write your reply\u2026', counterText: ''),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Send reply',
                    onPressed: busy ? null : _send,
                    icon: busy
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                        : const Icon(Icons.send, color: AppColors.primary),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

/// The order the ticket is about.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});
  final TicketOrder order;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TkCard(
          onTap: () => context.push(AppRoutes.orderDetailOf(order.id)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('About this order', style: TextStyle(fontSize: 11, color: AppColors.slate500)),
                    const SizedBox(height: 2),
                    Text(order.number, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    Text('Placed ${order.placedOn}', style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
                  ],
                ),
              ),
              const Text('Open order', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
            ],
          ),
        ),
      );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});
  final TicketMessage message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: m.mine ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: m.mine ? AppColors.primary.withValues(alpha: 0.3) : AppColors.borderSoft),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(m.mine ? 'You' : 'Taksh Support',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.slate500)),
            const SizedBox(height: 4),
            Text(m.text, style: const TextStyle(fontSize: 14, color: AppColors.text, height: 1.4)),
            if (m.attachmentName != null)
              InkWell(
                onTap: m.attachmentUrl == null ? null : () => _openFile(context, m.attachmentUrl!),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.attach_file, size: 14, color: AppColors.info),
                      const SizedBox(width: 4),
                      Flexible(child: Text(m.attachmentName!, style: const TextStyle(fontSize: 12, color: AppColors.info))),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 4),
            Text(m.time, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}
