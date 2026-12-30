import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/vendor_session.dart';
import '../routing/app_routes.dart';
import '../theme/app_colors.dart';

/// Small tinted square behind an icon (like the web panel's sidebar icons).
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, required this.color, this.size = 36, this.onDark = false});
  final IconData icon;
  final Color color;
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? Colors.white.withValues(alpha: 0.25) : color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(size * 0.26),
      ),
      child: Icon(icon, size: size * 0.58, color: onDark ? Colors.white : color),
    );
  }
}

class VendorMenuItem {
  const VendorMenuItem(this.label, this.icon, this.color, this.group, this.route);
  final String label;
  final IconData icon;
  final Color color;
  final String group;
  final String route;
}

/// Same items, order, groups and accent colours as the web panel sidebar
/// (taksh-vendor/resources/views/components/seller/navigation.blade.php).
const List<String> menuGroups = ['Main', 'Catalogue', 'Orders', 'Invoices & Payments', 'System'];

const List<VendorMenuItem> vendorMenu = [
  VendorMenuItem('Dashboard', Icons.home_outlined, AppColors.primary, 'Main', AppRoutes.dashboard),
  VendorMenuItem('KPI Dashboard', Icons.signal_cellular_alt, Color(0xFF16A34A), 'Main', AppRoutes.kpi),
  VendorMenuItem('Products', Icons.inventory_2_outlined, AppColors.products, 'Catalogue', AppRoutes.products),
  VendorMenuItem('Attributes', Icons.sell_outlined, Color(0xFF9333EA), 'Catalogue', AppRoutes.attributes),
  VendorMenuItem('Inventory', Icons.widgets_outlined, AppColors.inventory, 'Catalogue', AppRoutes.inventory),
  VendorMenuItem('Supplies', Icons.local_shipping_outlined, Color(0xFFF97316), 'Catalogue', AppRoutes.supplies),
  VendorMenuItem('Order History', Icons.assignment_outlined, AppColors.orders, 'Orders', AppRoutes.orders),
  VendorMenuItem('Return Orders', Icons.undo, Color(0xFFEF2D2D), 'Orders', AppRoutes.returns),
  VendorMenuItem('Reviews', Icons.star_outline, AppColors.reviews, 'Orders', AppRoutes.reviews),
  VendorMenuItem('Wallet', Icons.account_balance_wallet_outlined, Color(0xFFF97316), 'Invoices & Payments', AppRoutes.wallet),
  VendorMenuItem('Bank Details', Icons.account_balance_outlined, Color(0xFF16A34A), 'Invoices & Payments', AppRoutes.bank),
  VendorMenuItem('Settings', Icons.settings_outlined, Color(0xFF64748B), 'System', AppRoutes.settings),
  VendorMenuItem('Support', Icons.headset_mic_outlined, Color(0xFF16A34A), 'System', AppRoutes.support),
  VendorMenuItem('Documentation', Icons.menu_book_outlined, Color(0xFF2563EB), 'System', AppRoutes.documentation),
  VendorMenuItem('Sub Users', Icons.people_outline, Color(0xFF2563EB), 'System', AppRoutes.subUsers),
];

/// The section each page belongs to, as in the web panel's App\Support\VendorAccess.
/// Pages not listed are open to every staff login; Sub Users is for the owner only.
const Map<String, String> _menuSections = {
  AppRoutes.products: 'products',
  AppRoutes.attributes: 'products',
  AppRoutes.inventory: 'inventory',
  AppRoutes.supplies: 'inventory',
  AppRoutes.orders: 'orders',
  AppRoutes.returns: 'orders',
  AppRoutes.reviews: 'reviews',
  AppRoutes.wallet: 'payments',
  AppRoutes.bank: 'payments',
  AppRoutes.settings: 'settings',
  AppRoutes.support: 'support',
};

/// Whether the menu shows this page to the person signed in. The server checks it again on every call.
bool menuShows(String route, VendorSession? session) {
  if (session == null || !session.isSubUser) return true;
  if (route == AppRoutes.subUsers) return false;
  final section = _menuSections[route];
  return section == null || session.can(section);
}
