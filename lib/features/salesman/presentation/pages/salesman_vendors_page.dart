import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/salesman_repository.dart';
import '../bloc/load_cubit.dart';
import '../widgets/load_view.dart';
import '../widgets/shop_bits.dart';

/// The salesman's shops: all of them or one group, with a search (web: salesman/vendors).
class SalesmanVendorsPage extends StatefulWidget {
  const SalesmanVendorsPage({super.key, this.show});

  /// The group to open with (a [ShopBucket] key); anything else is all of them.
  final String? show;

  @override
  State<SalesmanVendorsPage> createState() => _SalesmanVendorsPageState();
}

class _SalesmanVendorsPageState extends State<SalesmanVendorsPage> {
  /// 0 = all, then the groups.
  static const List<String> _labels = ['All vendors', 'To visit', 'Approved', 'Rejected'];
  static const List<String> _blurbs = [
    'Shops you were sent to check, and the ones you signed up yourself',
    'Go and see these, photograph them, and approve them',
    'These are approved. They are selling now',
    'Admin turned these down',
  ];

  late int _tab = ShopBucket.values.indexWhere((b) => b.key == widget.show) + 1;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  ShopBucket? get _bucket => _tab == 0 ? null : ShopBucket.values[_tab - 1];

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LoadCubit<List<SalesmanShop>>>()..load(),
      child: TkScaffold(
        title: 'My Vendors',
        route: AppRoutes.salesmanVendors,
        actions: [
          Builder(
            builder: (context) => ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: () => _add(context),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Vendor'),
            ),
          ),
        ],
        body: LoadView<List<SalesmanShop>>(builder: _list),
      ),
    );
  }

  static void _add(BuildContext context) => openThenReload<List<SalesmanShop>>(context, AppRoutes.salesmanVendorAdd);

  Widget _list(BuildContext context, List<SalesmanShop> all) {
    final group = [for (final s in all) if (_bucket == null || s.bucket == _bucket) s];
    final found = [for (final s in group) if (s.matches(_search.text)) s];
    return TkStickyCountsList(
      name: 'salesman-vendors',
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      counts: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: StatusPillGrid(
          columns: 2,
          labels: _labels,
          icons: [Icons.people_outline, for (final b in ShopBucket.values) b.icon],
          colors: [AppColors.info, for (final b in ShopBucket.values) b.color],
          counts: [all.length, for (final b in ShopBucket.values) all.where((s) => s.bucket == b).length],
          selected: _tab,
          onChanged: (i) => setState(() => _tab = i),
        ),
      ),
      children: [
        Text(_blurbs[_tab], style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
        const SizedBox(height: 10),
        if (group.isEmpty)
          TkCard(
            child: NoShops(
              title: _tab == 0 ? 'No shops on your list yet' : 'Nothing in ${_labels[_tab].toLowerCase()}',
              text: _tab == 0
                  ? 'Shops admin sends you will land here, and so will the ones you add.'
                  : 'Try another group above.',
              button: 'Add a vendor',
              onAdd: () => _add(context),
            ),
          )
        else ...[
          TkSearchBar(
            controller: _search,
            hint: 'Search shop, owner, mobile or address',
            onChanged: (_) => setState(() {}),
            filterActive: _tab != 0,
            onFilter: () async {
              final i = await showTkFilterSheet(context, title: 'Show', options: _labels, selected: _tab);
              if (i != null && mounted) setState(() => _tab = i);
            },
          ),
          const SizedBox(height: 12),
          if (found.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Text('Nothing matches what you typed.',
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.slate500)),
            ),
          for (final s in found) _card(context, s),
        ],
      ],
    );
  }

  Widget _card(BuildContext context, SalesmanShop s) {
    String or(String v) => v.isEmpty ? '—' : v;
    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text.rich(
            TextSpan(
              text: '$label  ',
              style: const TextStyle(fontSize: 12.5, color: AppColors.slate500),
              children: [TextSpan(text: value, style: const TextStyle(fontSize: 13, color: AppColors.slate700))],
            ),
          ),
        );
    return TkCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => openThenReload<List<SalesmanShop>>(context, AppRoutes.salesmanVendorDetailOf(s.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShopInitial(s.name),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(s.name,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                    ),
                    const SizedBox(width: 8),
                    ShopStatus(s.bucket),
                  ],
                ),
                line('Owner', or(s.owner)),
                line('Mobile', or(s.mobile)),
                line('Address', [or(s.address), if (s.pincode.isNotEmpty) s.pincode].join(' · ')),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: Text('Added ${s.addedOn}', style: const TextStyle(fontSize: 12, color: AppColors.slate500))),
                    const Text('Open', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                    const Icon(Icons.chevron_right, size: 18, color: AppColors.primary),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
