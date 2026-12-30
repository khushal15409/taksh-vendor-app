import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/salesman_repository.dart';
import '../bloc/load_cubit.dart';
import '../widgets/load_view.dart';
import '../widgets/shop_bits.dart';

/// Where a salesman lands after login: the web panel's salesman dashboard. Every number and shop is a way in.
class SalesmanDashboardPage extends StatelessWidget {
  const SalesmanDashboardPage({super.key});

  static void _add(BuildContext context) => openThenReload<SalesmanDashboard>(context, AppRoutes.salesmanVendorAdd);

  /// The Vendors tab, on one group or on all of them.
  static void _list(BuildContext context, [ShopBucket? bucket]) =>
      context.go(bucket == null ? AppRoutes.salesmanVendors : AppRoutes.salesmanVendorsOf(bucket.key));

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LoadCubit<SalesmanDashboard>>()..load(),
      child: TkScaffold(
        title: 'Dashboard',
        route: AppRoutes.salesmanDashboard,
        body: LoadView<SalesmanDashboard>(
          builder: (context, data) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              _hello(context, data),
              const SizedBox(height: 14),
              ..._cards(context, data),
              const SizedBox(height: 4),
              _latest(context, data),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hello(BuildContext context, SalesmanDashboard data) {
    final n = data.counts[ShopBucket.toVisit]!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primaryDark, AppColors.primary]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hello, ${data.name}', style: const TextStyle(fontSize: 14, color: Colors.white)),
          const SizedBox(height: 4),
          Text(n > 0 ? '$n ${n == 1 ? 'shop' : 'shops'} to go and see' : 'Nothing waiting on a visit',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            n > 0
                ? 'Go and see them, photograph the shop, and approve it on the spot.'
                : 'You are all caught up. Add a new shop whenever you find one.',
            style: const TextStyle(fontSize: 13, height: 1.4, color: Colors.white),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primaryDark),
            onPressed: () => n > 0 ? _list(context, ShopBucket.toVisit) : _add(context),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.chevron_right, size: 20),
            label: Text(n > 0 ? 'See the list' : 'Add a vendor', style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  List<Widget> _cards(BuildContext context, SalesmanDashboard data) {
    Widget card(String label, String hint, ShopBucket? bucket) => Expanded(
          child: TkCard(
            onTap: () => _list(context, bucket),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconTile(icon: bucket?.icon ?? Icons.people_outline, color: bucket?.color ?? AppColors.slate500),
                const SizedBox(height: 10),
                Text('${bucket == null ? data.all : data.counts[bucket]}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.slate900)),
                Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate700)),
                Text(hint, style: const TextStyle(fontSize: 12, color: AppColors.slate500)),
              ],
            ),
          ),
        );
    Widget pair(Widget a, Widget b) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(width: 12), b]),
          ),
        );
    return [
      pair(card('To visit', 'Waiting on you', ShopBucket.toVisit), card('Turned away', 'Admin said no', ShopBucket.rejected)),
      pair(card('Approved', 'Selling now', ShopBucket.approved), card('All yours', 'Every shop you handle', null)),
    ];
  }

  Widget _latest(BuildContext context, SalesmanDashboard data) {
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TkSectionTitle(
            'Latest shops',
            trailing: InkWell(
              onTap: () => _list(context),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Text('See all', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ),
          ),
          if (data.latest.isEmpty)
            NoShops(
              title: 'No shops on your list yet',
              text: 'Shops admin sends you will land here, and so will the ones you add.',
              button: 'Add your first vendor',
              onAdd: () => _add(context),
            ),
          for (final (i, shop) in data.latest.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.borderSoft),
            _shop(context, shop),
          ],
        ],
      ),
    );
  }

  Widget _shop(BuildContext context, SalesmanShop shop) {
    return InkWell(
      onTap: () => openThenReload<SalesmanDashboard>(context, AppRoutes.salesmanVendorDetailOf(shop.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            ShopInitial(shop.name),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                  Text([shop.mobile.isEmpty ? 'No number' : shop.mobile, if (shop.address.isNotEmpty) shop.address].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ShopStatus(shop.bucket),
          ],
        ),
      ),
    );
  }
}
