import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/support_mock.dart';

class TicketCreatePage extends StatefulWidget {
  const TicketCreatePage({super.key});

  @override
  State<TicketCreatePage> createState() => _TicketCreatePageState();
}

class _TicketCreatePageState extends State<TicketCreatePage> {
  final subject = TextEditingController();
  final message = TextEditingController();
  String? category;
  bool attached = false;

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  void _send() {
    if (subject.text.trim().isEmpty || message.text.trim().isEmpty || category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill the subject, the part of the panel and your message')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket sent to support (demo)')));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.support);
    }
  }

  @override
  Widget build(BuildContext context) {
    return TkScaffold(
      title: 'Ask for help',
      route: AppRoutes.support,
      isRoot: false,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TkCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tell us what you need and our team will reply here.', style: TextStyle(fontSize: 13, color: AppColors.slate500)),
                const SizedBox(height: 16),
                TkTextField(label: 'What is it about? *', hint: 'Short subject', controller: subject, maxLength: 191),
                const SizedBox(height: 12),
                TkDropdown(
                  label: 'Which part of the panel? *',
                  hint: 'Select',
                  items: ticketCategories.values.toList(),
                  value: category,
                  onChanged: (v) => setState(() => category = v),
                ),
                const SizedBox(height: 12),
                TkTextField(label: 'Tell us what happened *', hint: 'Describe the problem in a few lines', controller: message, maxLines: 6),
                const SizedBox(height: 12),
                const Text('Add a photo or a PDF', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => setState(() => attached = !attached),
                  icon: Icon(attached ? Icons.check_circle_outline : Icons.attach_file, size: 18),
                  label: Text(attached ? 'screenshot.png attached' : 'Choose file'),
                ),
                const SizedBox(height: 4),
                const Text('Optional. JPG, PNG or PDF up to 5 MB.', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity, child: TkButton('Send to support', icon: Icons.send, onPressed: _send)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
