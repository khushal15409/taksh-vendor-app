import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../salesman/presentation/bloc/load_cubit.dart';
import '../../../salesman/presentation/widgets/load_view.dart';
import '../../data/documentation_repository.dart';
import '../widgets/doc_blocks.dart';

/// How the panel works, for the shop and the salesman who both sign in here; the web panel's page.
class DocumentationPage extends StatefulWidget {
  const DocumentationPage({super.key});

  @override
  State<DocumentationPage> createState() => _DocumentationPageState();
}

class _DocumentationPageState extends State<DocumentationPage> {
  final _scroll = ScrollController();
  int _tab = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _open(int tab) {
    setState(() => _tab = tab);
    _scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LoadCubit<Documentation>>(
        param1: sl.isRegistered<AuthBloc>() && (sl<AuthBloc>().state.session?.isSalesman ?? false),
      )..load(),
      child: TkScaffold(
        title: 'Documentation',
        route: AppRoutes.documentation,
        isRoot: true,
        body: LoadView<Documentation>(
          builder: (context, page) {
            final tab = _tab < page.tabs.length ? _tab : 0;
            final sections = page.tabs.isEmpty ? const <DocSection>[] : page.tabs[tab].sections;
            return ListView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                _hero(page),
                TkTabPills(labels: [for (final t in page.tabs) t.label], selected: tab, onChanged: _open),
                const SizedBox(height: 12),
                for (final (i, s) in sections.indexed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    // A storage key, so a section stays as it was left when it scrolls away.
                    child: _Collapsible(key: PageStorageKey('doc-$tab-$i'), section: s, initiallyOpen: i == 0),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _hero(Documentation page) => Container(
        margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.slate900, borderRadius: BorderRadius.circular(16)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(page.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
            const SizedBox(height: 6),
            Text(page.intro, style: const TextStyle(fontSize: 13, color: Colors.white70, height: 1.4)),
            for (final p in page.panels) _panel(p),
          ],
        ),
      );

  Widget _panel(DocItem panel) {
    final (color, background) = docTone(panel.tone);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(panel.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(999)),
                child: Text(panel.tag, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(panel.text, style: const TextStyle(fontSize: 12.5, color: AppColors.slate500, height: 1.45)),
        ],
      ),
    );
  }
}

class _Collapsible extends StatelessWidget {
  const _Collapsible({super.key, required this.section, required this.initiallyOpen});
  final DocSection section;
  final bool initiallyOpen;

  static IconData _icon(String key) => switch (key) {
        'orders' => Icons.assignment_outlined,
        'delivery' => Icons.local_shipping_outlined,
        'charges' => Icons.percent,
        'menu' => Icons.menu,
        'shop' => Icons.storefront_outlined,
        'product' => Icons.add_box_outlined,
        'payout' => Icons.payments_outlined,
        'return' => Icons.keyboard_return,
        'salesman' => Icons.badge_outlined,
        'signup' => Icons.person_add_alt_outlined,
        _ => Icons.info_outline,
      };

  @override
  Widget build(BuildContext context) {
    // Material, not a coloured box, so the tap ripple of the title shows.
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderSoft),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyOpen,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8)),
            child: Icon(_icon(section.icon), size: 18, color: AppColors.primary),
          ),
          title: Text(section.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
          children: [
            for (final (i, b) in section.blocks.indexed) ...[
              if (i > 0) const SizedBox(height: 12),
              DocBlockView(b),
            ],
          ],
        ),
      ),
    );
  }
}
