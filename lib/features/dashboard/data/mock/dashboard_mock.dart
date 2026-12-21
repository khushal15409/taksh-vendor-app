import '../../domain/entities/vendor_order.dart';

const List<VendorOrder> kMockOrders = <VendorOrder>[
  VendorOrder(id: 1042, number: 'TKS-100542', createdAt: '21 Dec 2026, 10:42 AM', status: OrderStatus.received, isQuick: false, amount: 1249, items: 3, customer: 'Aarav Sharma'),
  VendorOrder(id: 1041, number: 'TKS-100541', createdAt: '21 Dec 2026, 10:15 AM', status: OrderStatus.received, isQuick: true, amount: 389, items: 2, customer: 'Priya Nair'),
  VendorOrder(id: 1040, number: 'TKS-100540', createdAt: '21 Dec 2026, 09:58 AM', status: OrderStatus.received, isQuick: false, amount: 2599, items: 1, customer: 'Rohan Mehta'),
  VendorOrder(id: 1039, number: 'TKS-100539', createdAt: '21 Dec 2026, 09:20 AM', status: OrderStatus.accepted, isQuick: false, amount: 899, items: 2, customer: 'Sneha Iyer'),
  VendorOrder(id: 1038, number: 'TKS-100538', createdAt: '20 Dec 2026, 08:05 PM', status: OrderStatus.accepted, isQuick: true, amount: 245, items: 4, customer: 'Vikram Singh'),
  VendorOrder(id: 1037, number: 'TKS-100537', createdAt: '20 Dec 2026, 06:44 PM', status: OrderStatus.ready, isQuick: false, amount: 1799, items: 1, customer: 'Neha Gupta'),
  VendorOrder(id: 1036, number: 'TKS-100536', createdAt: '20 Dec 2026, 04:30 PM', status: OrderStatus.ready, isQuick: true, amount: 520, items: 3, customer: 'Karan Patel'),
  VendorOrder(id: 1035, number: 'TKS-100535', createdAt: '20 Dec 2026, 02:10 PM', status: OrderStatus.onTheWay, isQuick: false, amount: 3150, items: 2, customer: 'Meera Reddy'),
  VendorOrder(id: 1034, number: 'TKS-100534', createdAt: '20 Dec 2026, 11:02 AM', status: OrderStatus.onTheWay, isQuick: true, amount: 410, items: 2, customer: 'Arjun Das'),
  VendorOrder(id: 1033, number: 'TKS-100533', createdAt: '19 Dec 2026, 07:18 PM', status: OrderStatus.delivered, isQuick: false, amount: 1599, items: 1, customer: 'Divya Joshi'),
  VendorOrder(id: 1032, number: 'TKS-100532', createdAt: '19 Dec 2026, 03:40 PM', status: OrderStatus.delivered, isQuick: false, amount: 749, items: 2, customer: 'Sanjay Verma'),
  VendorOrder(id: 1031, number: 'TKS-100531', createdAt: '19 Dec 2026, 12:25 PM', status: OrderStatus.delivered, isQuick: true, amount: 299, items: 1, customer: 'Anjali Kulkarni'),
  VendorOrder(id: 1030, number: 'TKS-100530', createdAt: '18 Dec 2026, 05:55 PM', status: OrderStatus.cancelled, isQuick: false, amount: 1099, items: 1, customer: 'Rahul Bansal'),
  VendorOrder(id: 1029, number: 'TKS-100529', createdAt: '18 Dec 2026, 01:12 PM', status: OrderStatus.cancelled, isQuick: true, amount: 199, items: 1, customer: 'Pooja Desai'),
];

/// (label, value, change, icon) tiles from the web seller dashboard.
class DashMetric {
  const DashMetric(this.label, this.value, this.change, this.teal);
  final String label;
  final String value;
  final String change;
  final bool teal;
}

const List<DashMetric> kMockMetrics = <DashMetric>[
  DashMetric('Total Products', '248', '+12%', true),
  DashMetric('Active Products', '192', '+8%', true),
  DashMetric('Pending Orders', '37', '+4%', false),
  DashMetric('Completed Orders', '1,204', '+16%', false),
  DashMetric('Total Sales', '\u20B952.8K', '+21%', false),
  DashMetric('Total Earnings', '\u20B918.4K', '+14%', true),
];

/// Sales for the Today / This week / This month toggle.
class SalesPeriod {
  const SalesPeriod(this.label, this.amount, this.orders, this.change);
  final String label;
  final double amount;
  final int orders;
  final String change;
}

const List<SalesPeriod> kMockSalesPeriods = <SalesPeriod>[
  SalesPeriod('Today', 8450, 9, '+6%'),
  SalesPeriod('This week', 46200, 52, '+11%'),
  SalesPeriod('This month', 184500, 214, '+14%'),
];

const List<String> kMockWeekDays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const List<double> kMockWeekSales = <double>[5200, 7800, 6100, 9400, 8300, 11200, 8450];
