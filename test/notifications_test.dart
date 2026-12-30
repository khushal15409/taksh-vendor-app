import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/widgets/widgets.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_state.dart';
import 'package:taksh_vendor/features/notifications/data/repositories/notifications_repository.dart';
import 'package:taksh_vendor/features/notifications/di/notifications_di.dart';
import 'package:taksh_vendor/features/notifications/presentation/bloc/unread_cubit.dart';
import 'package:taksh_vendor/features/notifications/presentation/pages/notifications_page.dart';

/// Stands in for the server: keeps the rows and answers like /api/vendor/app/notifications.
class _FakeApi implements ApiClient {
  bool offline = false;
  bool refusePosts = false;
  final List<Map<String, dynamic>> queries = [];
  final List<String> posts = [];
  List<Map<String, Object?>> rows = [
    _row(3, 'Order Accepted', read: false),
    _row(2, 'Payout processed', read: false),
    _row(1, 'Ticket Closed', read: true),
  ];

  static Map<String, Object?> _row(int id, String title, {required bool read}) =>
      {'id': id, 'title': title, 'message': 'Message $id', 'time_ago': '$id hours ago', 'is_read': read};

  Response<dynamic> _ok(Object? data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  int get _unread => rows.where((r) => r['is_read'] == false).length;
  Map<String, int> get _counts => {'all': rows.length, 'unread': _unread, 'read': rows.length - _unread};

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    if (path == '/vendor/app/notifications/unread-count') return _ok({'unread_count': _unread});
    expect(path, '/vendor/app/notifications');
    queries.add(query!);
    final search = '${query['search'] ?? ''}'.toLowerCase();
    var found = [
      for (final r in rows)
        if (query['filter'] == 'all' || (query['filter'] == 'read') == r['is_read'])
          if ('${r['title']} ${r['message']}'.toLowerCase().contains(search)) {...r},
    ];
    if (query['sort'] == 'oldest') found = found.reversed.toList();
    final size = query['per_page'] as int;
    return _ok({
      'notifications': found.skip(((query['page'] as int) - 1) * size).take(size).toList(),
      'counts': _counts,
      'pagination': {'total': found.length},
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    posts.add(path);
    if (refusePosts) throw const ServerException('Please try again.');
    final all = path == '/vendor/app/notifications/read-all';
    for (final r in rows) {
      if (all || path == '/vendor/app/notifications/${r['id']}/read') r['is_read'] = true;
    }
    return _ok({'counts': _counts}, all ? 'All notifications marked as read.' : 'Notification marked as read.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {void Function(_FakeApi)? setUp}) async {
    tester.view
      ..physicalSize = const Size(400, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi();
    setUp?.call(api);
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerNotifications(sl);
    final router = GoRouter(initialLocation: '/notifications', routes: [
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsPage()),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Finder inBar(String text) => find.descendant(of: find.byType(TkBottomNav), matching: find.text(text));
  Finder tab(String text) => find.descendant(of: find.byType(StatusPillGrid), matching: find.text(text));

  testWidgets('lists what the server has, with counts and the number on the bar', (tester) async {
    await open(tester);
    expect(find.text('Order Accepted'), findsOneWidget);
    expect(find.text('Message 3'), findsOneWidget);
    expect(find.text('3 hours ago'), findsOneWidget);
    expect(find.text('Mark as read'), findsNWidgets(2));
    expect(tab('3'), findsOneWidget);
    expect(tab('2'), findsOneWidget);
    expect(tab('1'), findsOneWidget);
    expect(inBar('2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('marks one read; on the Unread tab it leaves the list', (tester) async {
    await open(tester);
    await tester.tap(find.text('Mark as read').first);
    await tester.pumpAndSettle();
    expect(api.posts, ['/vendor/app/notifications/3/read']);
    expect(find.text('Order Accepted'), findsOneWidget);
    expect(find.text('Mark as read'), findsOneWidget);
    expect(inBar('1'), findsOneWidget);

    await tester.tap(tab('Unread'));
    await tester.pumpAndSettle();
    expect(find.text('Order Accepted'), findsNothing);
    await tester.tap(find.text('Mark as read'));
    await tester.pumpAndSettle();
    expect(find.text("You're all caught up"), findsOneWidget);
    expect(find.text('No unread notifications right now.'), findsOneWidget);
    expect(find.text('Mark all as read'), findsNothing);
    expect(inBar('0'), findsNothing);
  });

  testWidgets('marks all read, and changes nothing when that fails', (tester) async {
    await open(tester);
    api.refusePosts = true;
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(find.text('Please try again.'), findsOneWidget);
    expect(find.text('Mark as read'), findsNWidgets(2));

    api.refusePosts = false;
    await tester.tap(find.text('Mark all as read'));
    await tester.pumpAndSettle();
    expect(api.posts.last, '/vendor/app/notifications/read-all');
    expect(find.text('All notifications marked as read.'), findsOneWidget);
    expect(find.text('Mark as read'), findsNothing);
    expect(inBar('2'), findsNothing);
  });

  testWidgets('tabs, search and order are asked of the server', (tester) async {
    await open(tester);
    await tester.tap(tab('Read'));
    await tester.pumpAndSettle();
    expect(find.text('Ticket Closed'), findsOneWidget);
    expect(find.text('Order Accepted'), findsNothing);

    await tester.tap(tab('All'));
    await tester.enterText(find.byType(TextField), 'payout');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.queries.last['search'], 'payout');
    expect(find.text('Payout processed'), findsOneWidget);
    expect(find.text('Order Accepted'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest first'));
    await tester.pumpAndSettle();
    expect(api.queries.last['sort'], 'oldest');
    expect(tester.getTopLeft(find.text('Ticket Closed')).dy, lessThan(tester.getTopLeft(find.text('Order Accepted')).dy));
  });

  testWidgets('pages on the Unread tab miss nothing while rows are being read', (tester) async {
    await open(tester, setUp: (a) => a.rows = [for (var i = 45; i > 0; i--) _FakeApi._row(i, 'N$i', read: false)]);
    expect(inBar('9+'), findsOneWidget);
    await tester.tap(tab('Unread'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Mark as read').first);
      await tester.pumpAndSettle();
    }
    final seen = <String>{};
    for (var i = 0; i < 60; i++) {
      seen.addAll([for (final t in tester.widgetList<Text>(find.byType(Text))) if (RegExp(r'^N\d+$').hasMatch(t.data ?? '')) t.data!]);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(seen, {for (var i = 42; i > 0; i--) 'N$i'});
    expect(find.text('Load more'), findsNothing);
  });

  testWidgets('empty shop, and a retry when offline', (tester) async {
    await open(tester, setUp: (a) => a
      ..offline = true
      ..rows = []);
    expect(find.text('Try again'), findsOneWidget);
    api.offline = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No notifications'), findsOneWidget);
    expect(find.text("We'll let you know when something needs your attention."), findsOneWidget);
  });

  test('the number is cleared on sign out', () async {
    await sl.reset();
    sl.registerSingleton<ApiClient>(_FakeApi());
    registerNotifications(sl);
    final auth = StreamController<AuthState>();
    final unread = UnreadCubit(sl<NotificationsRepository>(), auth: auth.stream);
    await unread.refresh();
    expect(unread.state, 2);
    auth.add(const AuthState());
    await Future<void>.delayed(Duration.zero);
    expect(unread.state, 0);
    await unread.close();
    await auth.close();
  });
}
