import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/wallet/di/wallet_di.dart';
import 'package:taksh_vendor/features/wallet/presentation/pages/wallet_page.dart';

/// Stands in for the server: records the calls and answers like /api/vendor/app/wallet.
class _FakeApi implements ApiClient {
  final List<Map<String, dynamic>> queries = [];
  final List<Map<String, dynamic>> links = [];
  final List<Object?> sent = [];
  bool offline = false;
  String? refuse;
  double balance = 1000.33;
  double waiting = 500;

  Response<dynamic> _ok(Object data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  Map<String, dynamic> _row(String title, num amount, String badge, String tone, {String? order, int? receipt, String? detail}) => {
        'title': title,
        'order_number': order,
        'delivery_type': order == null ? null : '30 min',
        'detail': detail,
        'when': 'Paid 6 Dec 2026, 1:53 PM',
        'amount': amount,
        'badge': {'text': badge, 'tone': tone},
        'receipt_order_id': receipt,
      };

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    if (path != '/vendor/app/wallet') {
      links.add({'path': path, ...query!});
      return _ok({'url': 'https://example.test/file.pdf'});
    }
    queries.add(query!);
    final page = query['page'] as int;
    final list = query['sub'] ?? query['tab'];
    final today = query['range'] == 'today';
    final items = switch (list) {
      'pending' => [_row('Kurta $page - order A$page', 250.5, 'Awaiting delivery', 'slate', order: 'A$page')],
      _ when today && list != 'withdrawals' => const <Object>[],
      'orders' => [
          _row('Shirt - order B1', 137.38, 'In wallet', 'green', order: 'B1', receipt: 64),
          _row('Return charge - order B2', -60, 'Charge', 'red', order: 'B2', receipt: 65),
        ],
      'other' => [_row('Clear', -190.17, 'Deducted', 'red', detail: 'By Super Admin')],
      _ => [_row('Withdrawal #5', -400, 'Rejected', 'red', detail: 'Why rejected: Bank details wrong')],
    };
    return _ok({
      'summary': {'pending': 501, 'balance': balance, 'withdrawn': 1122.43, 'waiting': waiting, 'lifetime': 2622.76, 'waiting_requests': 1},
      'range': query['range'],
      'items': items,
      'counts': {'pending': 2, 'paid': 2, 'withdrawals': 1},
      'tax_months': [
        {'value': '2026-12', 'label': 'December 2026'},
        {'value': '2026-11', 'label': 'November 2026'},
      ],
      'company_ready': false,
      'pagination': {'current_page': page, 'last_page': list == 'pending' ? 2 : 1, 'per_page': 25, 'total': list == 'pending' ? 2 : items.length},
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    expect(path, '/vendor/app/wallet/requests');
    sent.add(data);
    if (refuse != null) throw ValidationException('Validation error', {'amount': refuse!}, 422);
    return _ok(const [], 'Request sent.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;
  final opened = <String>[];

  Future<void> open(WidgetTester tester, {void Function(_FakeApi)? setUp}) async {
    tester.view
      ..physicalSize = const Size(400, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    opened.clear();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/url_launcher'), (call) async {
      if (call.method == 'launch') opened.add('${(call.arguments as Map)['url']}');
      return true;
    });
    api = _FakeApi();
    setUp?.call(api);
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerWallet(sl);
    final router = GoRouter(initialLocation: '/wallet', routes: [
      GoRoute(path: '/wallet', builder: (_, __) => const WalletPage()),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('opens on pending with the sums, and pages', (tester) async {
    await open(tester);
    expect(api.queries.single, {'tab': 'pending', 'range': 'all', 'page': 1});
    expect(find.text('\u20B91,000.33'), findsOneWidget);
    expect(find.text('Free to withdraw \u00B7 \u20B9500.00 kept aside for 1 waiting request'), findsOneWidget);
    expect(find.text('\u20B91,122.43'), findsOneWidget);
    expect(find.text('Kurta 1 - order A1'), findsOneWidget);
    expect(find.text('#A1 \u00B7 30 min'), findsOneWidget);
    expect(find.text('Awaiting delivery'), findsOneWidget);
    await tapText(tester, 'Load more');
    expect(find.text('Kurta 1 - order A1'), findsOneWidget);
    expect(find.text('Kurta 2 - order A2'), findsOneWidget);
    expect(find.text('2 of 2 \u00B7 Total of these \u20B9501.00'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);
  });

  testWidgets('paid opens on today; other money keeps the dates', (tester) async {
    await open(tester);
    await tapText(tester, 'Paid');
    expect(api.queries.last, {'tab': 'paid', 'sub': 'orders', 'range': 'today', 'page': 1});
    expect(find.textContaining('No payments today.'), findsOneWidget);
    await tapText(tester, 'Show all dates');
    expect(api.queries.last['range'], 'all');
    expect(find.text('+\u20B9137.38'), findsOneWidget);
    expect(find.text('-\u20B960.00'), findsOneWidget);
    expect(find.textContaining('are not set yet'), findsOneWidget);
    await tapText(tester, 'Other');
    expect(api.queries.last, {'tab': 'paid', 'sub': 'other', 'range': 'all', 'page': 1});
    expect(find.text('By Super Admin'), findsOneWidget);
    expect(find.text('Search order number'), findsNothing);
    expect(find.text('Receipt'), findsOneWidget); // only the balance card's
  });

  testWidgets('filters and search go to the server and can be cleared', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'A1');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.queries.last['q'], 'A1');
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Last 7 days');
    await tapText(tester, '30 min');
    await tapText(tester, 'Pay date set');
    await tapText(tester, 'Apply');
    expect(api.queries.last, {'tab': 'pending', 'range': '7d', 'type': '30_min', 'status': 'scheduled', 'q': 'A1', 'page': 1});
    expect(find.text('Last 7 days \u00B7 30 min \u00B7 Pay date set'), findsOneWidget);
    await tapText(tester, 'Clear');
    expect(api.queries.last, {'tab': 'pending', 'range': 'all', 'page': 1});
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
  });

  testWidgets('the totals open their rows', (tester) async {
    await open(tester);
    await tapText(tester, 'Waiting');
    expect(api.queries.last, {'tab': 'withdrawals', 'range': 'all', 'status': 'pending', 'page': 1});
    await tapText(tester, 'Lifetime\nearned');
    expect(api.queries.last, {'tab': 'paid', 'sub': 'orders', 'range': 'all', 'page': 1});
  });

  testWidgets('a withdrawal request is sent and shows in Withdrawals', (tester) async {
    await open(tester);
    await tapText(tester, 'Withdraw');
    await tapText(tester, 'Send request');
    expect(find.text('Enter the amount you want to withdraw.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, '0.00'), '1000.34');
    await tapText(tester, 'Send request');
    expect(find.text('You can ask for up to \u20B91,000.33.'), findsOneWidget);
    expect(api.sent, isEmpty);
    await tapText(tester, '25%');
    await tapText(tester, 'Send request');
    expect(api.sent, [{'amount': '250.08'}]);
    expect(find.text('Withdraw money'), findsNothing);
    expect(find.text('Request sent.'), findsOneWidget);
    expect(api.queries.last, {'tab': 'withdrawals', 'range': 'today', 'page': 1});
    expect(find.text('Why rejected: Bank details wrong'), findsOneWidget);
  });

  testWidgets("the server's refusal stays in the sheet", (tester) async {
    await open(tester, setUp: (a) => a.refuse = 'You can ask for up to \u20B95.00.');
    await tapText(tester, 'Withdraw');
    await tapText(tester, 'All');
    await tapText(tester, 'Send request');
    expect(api.sent, [{'amount': '1000.33'}]);
    expect(find.text('You can ask for up to \u20B95.00.'), findsOneWidget);
    expect(find.text('Send request'), findsOneWidget);
    expect(api.queries.length, 2); // the sums are read again
  });

  testWidgets('nothing free to withdraw', (tester) async {
    await open(tester, setUp: (a) => a.balance = 0);
    await tapText(tester, 'Withdraw');
    expect(find.textContaining('kept aside for waiting requests'), findsOneWidget);
    await tapText(tester, 'Send request');
    expect(api.sent, isEmpty);
  });

  testWidgets('receipt and tax papers ask for their links', (tester) async {
    await open(tester);
    await tapText(tester, 'Receipt');
    expect(api.queries.last, {'tab': 'paid', 'sub': 'orders', 'range': 'all', 'page': 1});
    await tapText(tester, 'Receipt');
    await tapText(tester, 'Excel');
    await tapText(tester, 'November 2026');
    await tapText(tester, 'Tax PDF');
    await tapText(tester, 'December 2026');
    expect(api.links, [
      {'path': '/vendor/app/wallet/receipt-link', 'order_id': 65},
      {'path': '/vendor/app/wallet/tax-link', 'month': '2026-11', 'format': 'excel'},
      {'path': '/vendor/app/wallet/tax-link', 'month': '2026-12', 'format': 'pdf'},
    ]);
    expect(opened, hasLength(3));
  });

  testWidgets('offline shows the reason and tries again', (tester) async {
    await open(tester, setUp: (a) => a.offline = true);
    expect(find.text('No internet connection'), findsOneWidget);
    api.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('Kurta 1 - order A1'), findsOneWidget);
  });
}
