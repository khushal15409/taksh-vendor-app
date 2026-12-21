import '../../domain/entities/sub_user.dart';

/// Same keys, labels and hints as App\Support\VendorSubUsers::SECTIONS.
const List<PermissionSection> permissionSections = [
  PermissionSection('products', 'Products', 'Add and edit products and attributes'),
  PermissionSection('inventory', 'Inventory', 'Stock and supplies'),
  PermissionSection('orders', 'Orders & returns', 'Accept, pack and ship orders, see returns'),
  PermissionSection('reviews', 'Reviews', 'Read customer reviews'),
  PermissionSection('payments', 'Wallet & bank', 'Earnings, withdrawals and bank details'),
  PermissionSection('settings', 'Shop settings', 'Business profile and shop open or closed'),
  PermissionSection('support', 'Support', 'Tickets with the Taksh team'),
];

const List<SubUser> mockSubUsers = [
  SubUser(
    id: '1',
    name: 'Amit Verma',
    mobile: '9876501234',
    email: 'amit.verma@sharmatraders.in',
    active: true,
    permissions: ['products', 'inventory', 'orders'],
  ),
  SubUser(
    id: '2',
    name: 'Priya Deshmukh',
    mobile: '9822098220',
    email: 'priya.d@sharmatraders.in',
    active: true,
    permissions: ['orders', 'reviews', 'support'],
  ),
  SubUser(
    id: '3',
    name: 'Sunil Patil',
    mobile: '9167745012',
    email: 'sunil.patil@sharmatraders.in',
    active: false,
    permissions: ['inventory'],
  ),
];
