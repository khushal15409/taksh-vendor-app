import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/inventory/di/inventory_di.dart';
import 'package:taksh_vendor/features/inventory/presentation/pages/supplies_page.dart';

/// Stands in for the server: records the calls and answers like /api/vendor/app/supplies.
class _FakeApi implements ApiClient {
  final List<Map<String, dynamic>> queries = [];
  final List<(String, Object?)> posts = [];
  bool offline = false;
  bool received = false;
  String? refuse;

  Response<dynamic> _ok(Object data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  Map<String, dynamic> _request(int id, String status, String label, {int sent = 0, List<Object> messages = const []}) => {
        'id': id,
        'number': 'VINV-$id',
        'date': '10 Dec 2026',
        'items': [
          {'item': 'Bag seal', 'qty': 500, 'sent': sent},
        ],
        'total_items': 500,
        'total_amount': 1850.5,
        'status': status,
        'status_label': label,
        'received_on': status == 'Received' ? '30 Dec 2026' : null,
        'can_receive': status == 'AwaitingReceipt',
        'messages': messages,
      };

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    const onePage = {'current_page': 1, 'last_page': 1, 'per_page': 20, 'total': 1};
    if (path == '/vendor/app/supplies/stock') {
      return _ok({
        'stock': [
          {'id': 1, 'date': '30 Dec 2026', 'item': 'Poly bag', 'opening': 12, 'came_in': 3, 'total': 15, 'used': 4, 'left': 11},
        ],
        'pagination': onePage,
      });
    }
    expect(path, '/vendor/app/supplies');
    queries.add(query!);
    final page = query['page'] as int;
    return _ok({
      'requests': switch (query['stage']) {
        'pending' => [
            page == 1
                ? _request(1, 'CenterRejected', 'Center could not supply', messages: [
                    {'from': 'admin', 'message': 'Looking for another center'},
                  ])
                : _request(9, 'Pending', 'Waiting for admin'),
          ],
        'approved' => [
            received
                ? _request(2, 'Received', 'Received', sent: 300)
                : _request(2, 'AwaitingReceipt', 'On its way to you', sent: 300),
          ],
        _ => const [],
      },
      'counts': {'pending': 21, 'approved': 34, 'rejected': 0},
      'pagination': query['stage'] == 'pending' ? {...onePage, 'current_page': page, 'last_page': 2} : onePage,
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    if (refuse != null) throw BadRequestException(refuse!, 422);
    posts.add((path, data));
    if (path.endsWith('/received')) received = true;
    return _ok(const [], 'Server says done');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {bool offline = false}) async {
    tester.view
      ..physicalSize = const Size(360, 1100)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi()..offline = offline;
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerInventory(sl);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const SuppliesPage()));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('shows the requests, counts and names the server sent, tab by tab', (tester) async {
    await open(tester);
    for (final t in ['21', '34', 'VINV-1', 'Center could not supply', '500 items', '\u20B91,850.50', 'Admin: Looking for another center']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Mark received'), findsNothing);
    await tapText(tester, 'Load more');
    expect(find.text('VINV-1'), findsOneWidget);
    expect(find.text('VINV-9'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.cancel_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Nothing of yours has been turned down.'), findsOneWidget);

    await tapText(tester, 'What I hold');
    for (final t in ['Poly bag', '12', '3', '15', '4', '11']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('search and dates are asked of the server', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField).first, 'VINV');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.filter_alt_outlined));
    await tester.pumpAndSettle();
    await tapText(tester, 'From: Select date');
    await tapText(tester, 'OK'); // today
    final today = DateTime.now().toIso8601String().substring(0, 10);
    expect(api.queries.last, {'stage': 'pending', 'page': 1, 'search': 'VINV', 'from': today});
  });

  testWidgets('marks received after a confirmation and shows the new state', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.check_circle_outline));
    await tester.pumpAndSettle();
    expect(find.text('300 sent'), findsOneWidget);
    await tapText(tester, 'Mark received');
    await tapText(tester, 'Cancel');
    expect(api.posts, isEmpty);
    await tapText(tester, 'Mark received');
    await tapText(tester, 'Confirm');
    expect(api.posts.single.$1, '/vendor/app/supplies/2/received');
    expect(find.text('10 Dec 2026  |  received on 30 Dec 2026'), findsOneWidget);
    expect(find.text('Mark received'), findsNothing);
  });

  testWidgets('a message is sent and shown; a refused one stays in the box', (tester) async {
    await open(tester);
    api.refuse = 'Not now';
    await tester.enterText(find.widgetWithText(TextField, 'Add a message'), 'Need it soon');
    await tapText(tester, 'Send');
    expect(find.text('Not now'), findsOneWidget);
    expect(find.text('Need it soon'), findsOneWidget);
    api.refuse = null;
    await tapText(tester, 'Send');
    expect(api.posts.single.$1, '/vendor/app/supplies/1/messages');
    expect(api.posts.single.$2, {'message': 'Need it soon'});
    expect(find.text('You: Need it soon'), findsOneWidget);
    expect(find.text('Need it soon'), findsNothing);
  });

  testWidgets('a new request is checked, kept when refused, then sent', (tester) async {
    await open(tester);
    await tapText(tester, 'New request');
    await tapText(tester, 'Send request');
    expect(find.text('Required'), findsNWidgets(2));

    await tester.enterText(find.widgetWithText(TextFormField, 'Item'), 'Bag seal');
    await tester.enterText(find.widgetWithText(TextFormField, 'Quantity'), '20');
    await tester.enterText(find.widgetWithText(TextFormField, 'Rate'), '1.5');
    await tester.enterText(find.widgetWithText(TextFormField, 'What it is for'), 'Sealing');
    api.refuse = 'Server refused';
    await tapText(tester, 'Send request');
    expect(find.text('Server refused'), findsOneWidget);

    api.refuse = null;
    final before = api.queries.length;
    await tapText(tester, 'Send request');
    expect(find.text('Ask for supplies'), findsNothing);
    final (path, form) = api.posts.single;
    expect(path, '/vendor/app/supplies');
    expect(Map.fromEntries((form as FormData).fields), {
      'items[0][item]': 'Bag seal',
      'items[0][qty]': '20',
      'items[0][rate]': '1.5',
      'items[0][description]': 'Sealing',
    });
    expect(api.queries.length, before + 1); // the list is loaded again
  });

  testWidgets('an error offers a retry', (tester) async {
    await open(tester, offline: true);
    api.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('VINV-1'), findsOneWidget);
  });
}
