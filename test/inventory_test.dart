import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/inventory/di/inventory_di.dart';
import 'package:taksh_vendor/features/inventory/presentation/pages/inventory_page.dart';

/// Stands in for the server: records the queries and answers like GET /api/vendor/app/inventory.
class _FakeApi implements ApiClient {
  final List<Map<String, dynamic>> queries = [];
  bool offline = false;
  int atta = 0;

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    expect(path, '/vendor/app/inventory');
    queries.add(query!);
    if (offline) throw const NetworkException();
    const price = {'you_get': 1148.05, 'selling': 1200, 'charge': 20, 'customer': 1220};
    final page = query['page'] as int;
    final rows = page == 2
        ? [
            {'id': 3, 'product_id': 12, 'name': 'Salt', 'sku': 'SLT-1', 'qty': 60, 'status': 'in_stock', 'price': null},
          ]
        : [
            {'id': 1, 'product_id': 11, 'name': 'Atta', 'sku': 'ATT-5', 'qty': atta, 'status': atta > 5 ? 'in_stock' : 'out_of_stock', 'price': price},
            // 6 pieces is "In Stock" for the server, whatever the app may think.
            {'id': 2, 'product_id': 11, 'name': 'Oil', 'sku': 'OIL-1', 'qty': 6, 'status': 'in_stock', 'price': price},
          ];
    return Response(requestOptions: RequestOptions(), data: {
      'success': true,
      'message': 'ok',
      'data': {
        'items': rows,
        'counts': {'all': 73, 'in_stock': 60, 'low_stock': 9, 'out_of_stock': 4},
        'pagination': {'current_page': page, 'last_page': 2, 'per_page': 2, 'total': 3},
      },
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {bool offline = false}) async {
    tester.view
      ..physicalSize = const Size(360, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi()..offline = offline;
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerInventory(sl);
    final router = GoRouter(initialLocation: '/inventory', routes: [
      GoRoute(path: '/inventory', builder: (_, __) => const InventoryPage()),
      GoRoute(
        path: '/products/:id/edit',
        builder: (context, s) => TextButton(onPressed: () => context.pop(), child: Text('edit ${s.pathParameters['id']}')),
      ),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the stock, prices and counts the server sent, page by page', (tester) async {
    await open(tester);
    for (final t in ['73', '60', '9', '4', 'Atta', 'SKU ATT-5', '\u20B91,200.00', '\u20B920.00', '\u20B91,220.00', 'You get \u20B91,148.05']) {
      expect(find.text(t), findsWidgets, reason: t);
    }
    // The count button and Oil's badge; no row is low.
    expect(find.text('In Stock'), findsNWidgets(2));
    expect(find.text('Low Stock'), findsOneWidget);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Atta'), findsOneWidget);
    expect(find.text('Salt'), findsOneWidget);
    expect(find.text('No price'), findsOneWidget);
  });

  testWidgets('search, filter and sort are asked of the server', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'att');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.warning_amber_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.filter_alt_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quantity: low to high'));
    await tester.pumpAndSettle();
    if (api.queries.last['sort'] == null) {
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
    }
    expect(api.queries.last, {'page': 1, 'status': 'low_stock', 'sort': 'qty_asc', 'search': 'att'});

    await tester.tap(find.byIcon(Icons.widgets_outlined).first);
    await tester.pumpAndSettle();
    expect(api.queries.last.containsKey('status'), isFalse);
  });

  testWidgets('Update Stock opens the product and shows the new stock on return', (tester) async {
    await open(tester);
    expect(find.text('0'), findsOneWidget);
    await tester.tap(find.text('Update Stock').first);
    await tester.pumpAndSettle();
    expect(find.text('edit 11'), findsOneWidget);
    api.atta = 42;
    await tester.tap(find.text('edit 11'));
    await tester.pumpAndSettle();
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('an error offers a retry', (tester) async {
    await open(tester, offline: true);
    expect(find.text('Try again'), findsOneWidget);
    api.offline = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Atta'), findsOneWidget);
  });
}
