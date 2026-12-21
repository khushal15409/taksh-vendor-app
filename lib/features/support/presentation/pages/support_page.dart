import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/mock/support_mock.dart';
import '../../domain/entities/ticket.dart';

class SupportPage extends StatefulWidget {
  const SupportPage({super.key});

  @override
  State<SupportPage> createState() => _SupportPageState();
}

class _SupportPageState extends State<SupportPage> {
  int filter = 0;

  @override
  Widget build(BuildContext context) {
    final List<Ticket> tickets = mockTickets.where((t) {
      if (filter == 1) return !t.isClosed;
      if (filter == 2) return t.isClosed;
      return true;
    }).toList();
    final counts = <int>[
      mockTickets.length,
      mockTickets.where((t) => !t.isClosed).length,
      mockTickets.where((t) => t.isClosed).length,
    ];
    return TkScaffold(
      title: 'Support',
      route: AppRoutes.support,
      isRoot: true,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push(AppRoutes.ticketCreate),
        icon: const Icon(Icons.add),
        label: const Text('New ticket'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          TkTabPills(
            labels: const ['All', 'Open', 'Closed'],
            counts: counts,
            selected: filter,
            onChanged: (i) => setState(() => filter = i),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: tickets.isEmpty
                ? const TkEmptyState(message: 'No tickets yet. Tap New ticket to ask for help.', icon: Icons.support_agent)
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                    itemCount: tickets.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final t = tickets[i];
                      return TkCard(
                        onTap: () => context.push(AppRoutes.ticketDetailOf(t.id)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('#${t.number}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.slate500)),
                                const Spacer(),
                                TkBadge(t.isClosed ? 'Closed' : 'Open', color: t.isClosed ? AppColors.slate500 : AppColors.success),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(t.subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.folder_outlined, size: 14, color: AppColors.slate500),
                                const SizedBox(width: 4),
                                Expanded(child: Text(t.category, style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
                                Text(t.updatedAt, style: const TextStyle(fontSize: 11, color: AppColors.slate500)),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
