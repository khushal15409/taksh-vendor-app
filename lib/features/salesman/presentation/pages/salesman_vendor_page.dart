import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/salesman_repository.dart';
import '../bloc/load_cubit.dart';
import '../widgets/load_view.dart';
import '../widgets/shop_bits.dart';

/// One shop: what it told us, its papers and where it stands (web: salesman/vendors/show).
/// The web's "Your visit" form is not in the app yet, so a shop waiting on a visit says where to approve it.
class SalesmanVendorPage extends StatelessWidget {
  const SalesmanVendorPage({super.key, required this.vendorId});
  final String vendorId;

  /// Opens a paper or the map in the phone's own app.
  static Future<void> _open(BuildContext context, String url) async {
    var ok = false;
    try {
      ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open that.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<LoadCubit<SalesmanVendor>>(param1: vendorId)..load(),
      child: TkScaffold(
        title: 'Shop',
        route: AppRoutes.salesmanVendors,
        isRoot: false,
        body: LoadView<SalesmanVendor>(
          builder: (context, v) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [_head(v), const SizedBox(height: 12), _details(context, v), const SizedBox(height: 12), _papers(context, v)],
          ),
        ),
      ),
    );
  }

  Widget _head(SalesmanVendor v) {
    final on = v.approvedAt.isEmpty ? '' : ' on ${v.approvedAt}';
    final text = switch (v.shop.bucket) {
      ShopBucket.approved => '${v.approvedBy} approved this shop$on. They can log in and sell.',
      ShopBucket.rejected => 'Admin turned this shop down, so they cannot log in.',
      ShopBucket.toVisit => v.canVerify
          ? 'Go and see the shop and check its papers. For now, add your visit and approve it from the web panel.'
          : 'You have checked this one. Admin has still to decide.',
    };
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShopInitial(v.shop.name),
              const SizedBox(width: 12),
              Expanded(
                child: Text(v.shop.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.slate900)),
              ),
              const SizedBox(width: 8),
              ShopStatus(v.shop.bucket),
            ],
          ),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.slate700)),
        ],
      ),
    );
  }

  Widget _details(BuildContext context, SalesmanVendor v) {
    final rows = {
      'Owner': v.shop.owner,
      'Mobile': v.shop.mobile,
      'Email': v.email,
      'Shop name': v.shop.name,
      'Pincode': v.shop.pincode,
      'Area': v.area,
      'Address': v.shop.address,
    };
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TkSectionTitle('Shop details'),
          for (final r in rows.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 92, child: Text(r.key, style: const TextStyle(fontSize: 13, color: AppColors.slate500))),
                  Expanded(
                    child: Text(r.value.isEmpty ? '—' : r.value,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                  ),
                ],
              ),
            ),
          if (v.mapUrl.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => _open(context, v.mapUrl),
              icon: const Icon(Icons.map_outlined, size: 18),
              label: const Text('Open in Google Maps'),
            ),
        ],
      ),
    );
  }

  Widget _papers(BuildContext context, SalesmanVendor v) {
    return TkCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TkSectionTitle('Their papers'),
          Text(
            v.papers.isEmpty
                ? 'This shop uploaded no papers.'
                : v.canVerify
                    ? 'Open each one and check it against what you see in the shop.'
                    : 'What the shop uploaded when it signed up.',
            style: const TextStyle(fontSize: 13, color: AppColors.slate500),
          ),
          for (final p in v.papers)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Icon(p.verified ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 20,
                      color: p.verified ? AppColors.successDeep : const Color(0xFFCBD5E1),
                      semanticLabel: p.verified ? 'Verified' : 'Not verified'),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
                        if (p.number.isNotEmpty) Text(p.number, style: const TextStyle(fontSize: 12.5, color: AppColors.slate500)),
                      ],
                    ),
                  ),
                  if (p.file.isEmpty)
                    const Text('No file', style: TextStyle(fontSize: 12.5, color: AppColors.slate500))
                  else
                    TextButton(onPressed: () => _open(context, p.file), child: const Text('Open')),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
