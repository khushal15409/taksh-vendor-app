import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/domain/entities/registration.dart' show PickedDoc;
import '../../../auth/presentation/widgets/auth_field.dart';
import '../../../auth/presentation/widgets/upload_tile.dart';
import '../../domain/entities/ticket.dart';
import '../bloc/ticket_form_cubit.dart';

/// Raising a ticket. Opened from an order, it says which one, so the vendor does not have to explain it.
class TicketCreatePage extends StatelessWidget {
  const TicketCreatePage({super.key, this.orderId});
  final String? orderId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<TicketFormCubit>(param1: orderId)..load(),
      child: TkScaffold(
        title: 'Ask for help',
        route: AppRoutes.support,
        isRoot: false,
        body: BlocBuilder<TicketFormCubit, TicketFormState>(
          builder: (context, s) => s.options == null
              ? TkLoadOrRetry(error: s.error, onRetry: context.read<TicketFormCubit>().load)
              : _TicketForm(options: s.options!, sending: s.sending, errors: s.fieldErrors),
        ),
      ),
    );
  }
}

class _TicketForm extends StatefulWidget {
  const _TicketForm({required this.options, required this.sending, required this.errors});
  final TicketFormOptions options;
  final bool sending;
  final Map<String, String> errors;

  @override
  State<_TicketForm> createState() => _TicketFormState();
}

class _TicketFormState extends State<_TicketForm> {
  final _formKey = GlobalKey<FormState>();
  late final _subject = TextEditingController(
    text: widget.options.order == null ? '' : 'Help with order ${widget.options.order!.number}',
  );
  final _message = TextEditingController();
  late String? _category = widget.options.order == null ? null : 'orders';
  List<PickedDoc> _file = const [];

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final (id, message) = await context.read<TicketFormCubit>().send(
          subject: _subject.text.trim(),
          category: _category!,
          message: _message.text.trim(),
          file: _file.firstOrNull,
        );
    messenger.showSnackBar(SnackBar(content: Text(message)));
    // Straight to the new ticket, as on the web.
    if (id != null && mounted) context.pushReplacement(AppRoutes.ticketDetailOf(id));
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.options.order;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: TkCard(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tell us what is wrong and we will reply on this ticket. You will see our answer here.',
                  style: TextStyle(fontSize: 13, color: AppColors.slate500)),
              const SizedBox(height: 16),
              if (order != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('This is about order ${order.number}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                      const SizedBox(height: 2),
                      Text('Placed ${order.placedOn}. We will see the order when we read your ticket.',
                          style: const TextStyle(fontSize: 12, color: AppColors.slate700)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              for (final e in widget.errors.values.toSet())
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(e, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.danger)),
                ),
              AuthField(
                label: 'What is it about?',
                controller: _subject,
                hint: 'A short line, like "Customer says the parcel is damaged"',
                required: true,
                maxLength: 255,
                validator: (v) => (v ?? '').trim().isEmpty ? 'Tell us what it is about' : null,
              ),
              const Text.rich(
                TextSpan(
                  text: 'Which part of the panel?',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700),
                  children: [TextSpan(text: ' *', style: TextStyle(color: AppColors.danger))],
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _category,
                isExpanded: true,
                hint: const Text('Select'),
                items: [for (final c in widget.options.categories) DropdownMenuItem(value: c.key, child: Text(c.label))],
                validator: (v) => v == null ? 'Choose the part of the panel' : null,
                onChanged: (v) => setState(() => _category = v),
              ),
              const SizedBox(height: 14),
              AuthField(
                label: 'Tell us what happened',
                controller: _message,
                hint: 'The more you tell us, the faster we can sort it out.',
                required: true,
                maxLines: 6,
                maxLength: 16000,
                keyboardType: TextInputType.multiline,
                validator: (v) => (v ?? '').trim().isEmpty ? 'Tell us what happened' : null,
              ),
              UploadTile(
                label: 'Add a photo or a PDF',
                value: _file,
                maxMb: 5,
                onChanged: (d) => setState(() => _file = d),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: widget.sending ? null : _send,
                  icon: const Icon(Icons.send, size: 18),
                  label: Text(widget.sending ? 'Sending...' : 'Send to support'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
