import 'package:flutter/material.dart';

import '../routing/app_routes.dart';
import '../theme/app_colors.dart';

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
  VendorMenuItem('KPI Dashboard', Icons.speed_outlined, AppColors.kpi, 'Main', AppRoutes.kpi),
  VendorMenuItem('Products', Icons.inventory_2_outlined, AppColors.products, 'Catalogue', AppRoutes.products),
  VendorMenuItem('Attributes', Icons.sell_outlined, AppColors.attributes, 'Catalogue', AppRoutes.attributes),
  VendorMenuItem('Inventory', Icons.move_to_inbox_outlined, AppColors.inventory, 'Catalogue', AppRoutes.inventory),
  VendorMenuItem('Supplies', Icons.local_shipping_outlined, AppColors.kpi, 'Catalogue', AppRoutes.supplies),
  VendorMenuItem('Order History', Icons.assignment_outlined, AppColors.orders, 'Orders', AppRoutes.orders),
  VendorMenuItem('Return Orders', Icons.keyboard_return, AppColors.returns, 'Orders', AppRoutes.returns),
  VendorMenuItem('Reviews', Icons.star_outline, AppColors.reviews, 'Orders', AppRoutes.reviews),
  VendorMenuItem('Wallet', Icons.account_balance_wallet_outlined, AppColors.primary, 'Invoices & Payments', AppRoutes.wallet),
  VendorMenuItem('Bank Details', Icons.account_balance_outlined, AppColors.attributes, 'Invoices & Payments', AppRoutes.bank),
  VendorMenuItem('Settings', Icons.settings_outlined, AppColors.slate500, 'System', AppRoutes.settings),
  VendorMenuItem('Support', Icons.help_outline, AppColors.support, 'System', AppRoutes.support),
  VendorMenuItem('Documentation', Icons.menu_book_outlined, AppColors.slate900, 'System', AppRoutes.documentation),
  VendorMenuItem('Sub Users', Icons.group_outlined, AppColors.subUsers, 'System', AppRoutes.subUsers),
];
