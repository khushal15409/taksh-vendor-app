import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/returns/di/returns_di.dart';
import 'package:taksh_vendor/features/returns/presentation/pages/return_detail_page.dart';
import 'package:taksh_vendor/features/returns/presentation/pages/returns_page.dart';

/// Stands in for the server: records the queries and answers like /api/vendor/app/returns.
class _FakeApi implements ApiClient {
  final List<Map<String, dynamic>> queries = [];
  bool offline = false;
  bool lineGone = false;

  Response<dynamic> _ok(Object data) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': 'ok', 'data': data});

  Map<String, dynamic> _row(int id, {num charge = 60}) => {
        'id': id,
        'order_number': 'TKS-$id',
        'product': 'Cotton Kurta $id',
        'image': null,
        'qty': 3,
        'returned_qty': 1,
        'reason': id == 1 ? 'Too small' : null,
        'approved_on': '17 Dec 2026',
        'charge': charge,
      };

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    if (path == '/vendor/app/returns/1') {
      return _ok({
        'return': {
          ..._row(1),
          'approved_at': '17 Dec 2026, 11:20 AM',
          'arrived': true,
          'options': 'Blue / L',
          'sku': 'KRT-BL-L',
          'qc_status': 'passed',
          'qc_notes': 'Tags intact',
          'price': lineGone ? null : {'you_get': 700.5, 'selling': 899, 'charge': 60, 'customer': 950},
          'steps': [
            {'label': 'Admin approved the return', 'at': '17 Dec 2026, 11:20 AM'},
            {'label': 'Return closed', 'at': null},
          ],
        },
      });
    }
    expect(path, '/vendor/app/returns');
    queries.add(query!);
    final page = query['page'] as int;
    final onTheWay = query['tab'] == 'on_the_way';
    return _ok({
      'returns': onTheWay ? [_row(page, charge: page == 1 ? 60 : 0)] : const [],
      'counts': {'on_the_way': 26, 'returned': 0},
      'charge': onTheWay ? 1234.5 : 0,
      'pagination': {'current_page': page, 'last_page': onTheWay ? 2 : 1, 'per_page': 20, 'total': 26},
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {String at = '/returns', bool offline = false, bool lineGone = false}) async {
    tester.view
      ..physicalSize = const Size(400, 1300)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi()
      ..offline = offline
      ..lineGone = lineGone;
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerReturns(sl);
    final router = GoRouter(initialLocation: at, routes: [
      GoRoute(path: '/returns', builder: (_, __) => const ReturnsPage()),
      GoRoute(path: '/returns/:id', builder: (_, s) => ReturnDetailPage(returnId: s.pathParameters['id']!)),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the returns, counts and charge the server sent, page by page and tab by tab', (tester) async {
    await open(tester);
    expect(find.text('26'), findsNWidgets(2)); // On the way, and Returns shown
    for (final t in ['\u20B91,234.50', 'TKS-1', 'Cotton Kurta 1', 'Qty 1 of 3', 'Reason: Too small', 'Approved 17 Dec 2026', '-\u20B960.00']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tapText(tester, 'Load more');
    expect(find.text('TKS-1'), findsOneWidget);
    expect(find.text('TKS-2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.inventory_2_outlined).first);
    await tester.pumpAndSettle();
    expect(find.text('No return has reached you yet.'), findsOneWidget);
    expect(find.text('\u20B90.00'), findsOneWidget);
  });

  testWidgets('search and sort are asked of the server', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'kurta');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.filter_alt_outlined));
    await tester.pumpAndSettle();
    await tapText(tester, 'Return charge: high to low');
    expect(api.queries.last, {'tab': 'on_the_way', 'page': 1, 'sort': 'charge_desc', 'search': 'kurta'});
  });

  testWidgets('View opens the details from the server', (tester) async {
    await open(tester);
    await tapText(tester, 'View');
    for (final t in [
      'This return is back with you',
      'Approved 17 Dec 2026, 11:20 AM',
      'Blue / L',
      'KRT-BL-L',
      '1 of 3',
      'Passed - Tags intact',
      'You get \u20B9700.50',
      '-\u20B960.00',
      'Not yet',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // The customer's amount is the server's, not selling + charge.
    expect(find.textContaining('Customer pays \u20B9950.00', findRichText: true), findsOneWidget);
  });

  testWidgets('says so when the order line is gone', (tester) async {
    await open(tester, at: '/returns/1', lineGone: true);
    expect(find.textContaining('no longer available'), findsOneWidget);
  });

  testWidgets('an error offers a retry on both pages', (tester) async {
    for (final (at, shows) in [('/returns', 'TKS-1'), ('/returns/1', 'KRT-BL-L')]) {
      await tester.pumpWidget(const SizedBox());
      await open(tester, at: at, offline: true);
      api.offline = false;
      await tapText(tester, 'Try again');
      expect(find.text(shows), findsOneWidget);
    }
  });
}
