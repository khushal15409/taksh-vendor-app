import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/failures.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/utils/typedef.dart';
import 'package:taksh_vendor/features/dashboard/data/kpi_mapper.dart';
import 'package:taksh_vendor/features/dashboard/data/repositories/kpi_repository.dart';
import 'package:taksh_vendor/features/dashboard/domain/entities/kpi_dashboard.dart';
import 'package:taksh_vendor/features/dashboard/presentation/bloc/kpi_cubit.dart';
import 'package:taksh_vendor/features/dashboard/presentation/pages/kpi_dashboard_page.dart';

class _FakeRepo implements KpiRepository {
  _FakeRepo(this.answers);
  final List<Either<Failure, KpiDashboard>> answers;

  @override
  ResultFuture<KpiDashboard> fetch() async => answers.length > 1 ? answers.removeAt(0) : answers.first;
}

/// The shape of GET /api/vendor/kpi-dashboard.
Map<String, dynamic> _busy() => {
      'store_status': 'open',
      'money': {
        'today': 1250.5, 'this_month': 84230, 'last_month': 70000, 'month_change': 20,
        'all_time': 412650.25, 'delivered': 300000, 'wallet': 27400, 'on_hold': 1000, 'available': 26400, 'waiting': 0,
      },
      'orders': {
        'received': 7, 'accepted': 2, 'ready': 1, 'on_the_way': 5, 'delivered': 1204, 'cancelled': 18,
        'returned': 3, 'total': 1240, 'this_month': 214, 'today': 1,
      },
      'quality': {
        'finished': 1225, 'delivered_rate': 98.3, 'cancelled_rate': 1.5, 'returned_rate': 0.2,
        'per_order': 337.7, 'rating': 4.6, 'review_count': 328,
      },
      'trend': {
        'days': [
          for (var i = 0; i < 14; i++) {'date': '${17 + i} Dec', 'label': 'Day ${17 + i} Dec', 'earned': i * 100},
        ],
        'peak': 1300, 'total': 9100,
      },
      'catalogue': {'total': 248, 'active': 192, 'inactive': 41, 'rejected': 15},
      'stock': {
        'threshold': 5, 'out_count': 1, 'low_count': 1,
        'items': [
          {'product_id': 1, 'product_name': 'Atta 5 kg', 'sku': 'ATT-5', 'available': 0},
          {'product_id': 2, 'product_name': 'Oil 1 L', 'sku': 'OIL-1', 'available': 4},
        ],
      },
      'todo': [
        {'urgency': 'high', 'text': '7 orders are waiting for you to accept.', 'action': 'Open orders', 'screen': 'orders', 'status': 'received'},
      ],
    };

/// A new shop: the server sends null where there is nothing to compare.
Map<String, dynamic> _newShop() => {
      'store_status': 'closed',
      'money': {'today': 0, 'month_change': null},
      'orders': {'total': 0},
      'quality': {'finished': 0, 'delivered_rate': null, 'cancelled_rate': null, 'returned_rate': null, 'review_count': 0},
      'trend': {
        'days': [for (var i = 0; i < 14; i++) {'date': '$i', 'label': '$i', 'earned': 0}],
        'peak': 0, 'total': 0,
      },
      'catalogue': {'active': 0},
      'stock': {'out_count': 0, 'low_count': 0, 'items': <dynamic>[]},
      'todo': <dynamic>[],
    };

void main() {
  Future<GoRouter> open(WidgetTester tester, List<Either<Failure, KpiDashboard>> answers) async {
    // A small phone's width, tall enough that the whole page is built.
    tester.view
      ..physicalSize = const Size(360, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await sl.reset();
    sl.registerFactory(() => KpiCubit(_FakeRepo(answers)));
    final router = GoRouter(initialLocation: '/kpi', routes: [
      GoRoute(path: '/kpi', builder: (_, __) => const KpiDashboardPage()),
      GoRoute(path: '/orders', builder: (_, s) => Text('orders ${s.uri.queryParameters['status']}')),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('shows the figures the server sent', (tester) async {
    await open(tester, [Right(kpiDashboardFromApi(_busy()))]);
    for (final text in [
      'Store open', '\u20B91,250.50', '\u20B984,230.00', '\u20B94,12,650.25', '\u20B926,400.00',
      '1 order', '+20% vs last month', '\u20B93,00,000.00 on delivered orders', '\u20B91,000.00 already requested',
      '\u20B99,100.00', '214 this month \u00B7 1,240 all time', '1,204', '98.3%', 'of 1,225 finished orders',
      '\u20B9337.70', '4.6 / 5', '328 reviews', '192', '1 thing', '1 out of stock', '1 running low', 'Out', '4 left',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  testWidgets('a new shop gets the empty messages', (tester) async {
    await open(tester, [Right(kpiDashboardFromApi(_newShop()))]);
    for (final text in [
      'Store closed', 'Nothing last month to compare', 'No orders in the last 14 days.',
      'No orders have finished yet, so there is nothing to measure.', 'No reviews yet',
      'Nothing needs you right now.', 'Everything is in stock.',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('a task and an order count open that tab of the orders page', (tester) async {
    final router = await open(tester, [Right(kpiDashboardFromApi(_busy()))]);
    await tester.tap(find.text('Open orders'));
    await tester.pumpAndSettle();
    expect(find.text('orders received'), findsOneWidget);

    router.go('/kpi');
    await tester.pumpAndSettle();
    await tester.tap(find.text('1,204'));
    await tester.pumpAndSettle();
    expect(find.text('orders delivered'), findsOneWidget);
  });

  testWidgets('an error offers a retry', (tester) async {
    await open(tester, [const Left(NetworkFailure('No internet')), Right(kpiDashboardFromApi(_busy()))]);
    expect(find.text('No internet'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Store open'), findsOneWidget);
  });
}
