import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/salesman_repository.dart';
import '../bloc/load_cubit.dart';

/// Opens a page over this one, and loads this page's [T] again on the way back (a shop may have been added).
Future<void> openThenReload<T>(BuildContext context, String route) async {
  final cubit = context.read<LoadCubit<T>>();
  await context.push(route);
  if (!cubit.isClosed) await cubit.load();
}

extension ShopBucketLook on ShopBucket {
  String get label => switch (this) {
        ShopBucket.toVisit => 'To visit',
        ShopBucket.approved => 'Approved',
        ShopBucket.rejected => 'Rejected',
      };

  Color get color => switch (this) {
        ShopBucket.toVisit => const Color(0xFFB45309),
        ShopBucket.approved => const Color(0xFF15803D),
        ShopBucket.rejected => const Color(0xFFB91C1C),
      };

  IconData get icon => switch (this) {
        ShopBucket.toVisit => Icons.location_on_outlined,
        ShopBucket.approved => Icons.check_circle_outline,
        ShopBucket.rejected => Icons.cancel_outlined,
      };
}

/// The shop's first letter.
class ShopInitial extends StatelessWidget {
  const ShopInitial(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 20,
        backgroundColor: AppColors.primarySoft,
        child: Text(name.characters.take(1).toString().toUpperCase(),
            style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primaryDark)),
      );
}

/// Nothing to list, and the way to add a shop.
class NoShops extends StatelessWidget {
  const NoShops({super.key, required this.title, required this.text, required this.button, required this.onAdd});
  final String title;
  final String text;
  final String button;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            const Icon(Icons.storefront_outlined, size: 44, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 10),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.slate900)),
            const SizedBox(height: 4),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: AppColors.slate500)),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: Text(button),
            ),
          ],
        ),
      );
}

/// The same line as on the web list: shop status as a coloured pill.
class ShopStatus extends StatelessWidget {
  const ShopStatus(this.bucket, {super.key});
  final ShopBucket bucket;

  @override
  Widget build(BuildContext context) => TkBadge(bucket.label, color: bucket.color);
}
