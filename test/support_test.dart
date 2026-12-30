import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/support/di/support_di.dart';
import 'package:taksh_vendor/features/support/presentation/pages/support_page.dart';
import 'package:taksh_vendor/features/support/presentation/pages/ticket_create_page.dart';
import 'package:taksh_vendor/features/support/presentation/pages/ticket_detail_page.dart';

/// Stands in for the server: answers like /api/vendor/app/support.
class _FakeApi implements ApiClient {
  bool offline = false;
  bool empty = false;
  String status = 'in_progress';
  Object? refuse;
  final List<Map<String, dynamic>> queries = [];
  final List<(String, Map<String, String>, List<String>)> posts = [];
  final List<Map<String, Object?>> messages = [
    {'id': 1, 'mine': true, 'message': 'Parcel is damaged', 'at': '01 Dec 2026, 10:00 AM', 'attachment': {'name': 'photo.jpg', 'url': 'https://example.test/photo.jpg'}},
    {'id': 2, 'mine': false, 'message': 'We are checking', 'at': '01 Dec 2026, 11:00 AM', 'attachment': null},
  ];
  static const _order = {'id': 5, 'order_number': 'TKS-5', 'placed_on': '01 Dec 2026'};

  Response<dynamic> _ok(Object data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  bool get _finished => status == 'closed' || status == 'resolved';

  Map<String, Object?> _row(int id) => {
        'id': id,
        'subject': 'Subject $id',
        'category': 'Orders',
        'status': status,
        'finished': _finished,
        'last_activity': '2 hours ago',
        'messages_count': messages.length,
        'order': id == 1 ? _order : null,
      };

  Response<dynamic> _ticket([String message = 'ok']) =>
      _ok({'ticket': {..._row(1), 'opened_at': '01 Dec 2026, 10:00 AM', 'messages': messages}}, message);

  static const _categories = [
    {'key': 'orders', 'label': 'Orders'},
    {'key': 'payments', 'label': 'Payments & Settlements'},
  ];

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    if (path == '/vendor/app/support/options') return _ok({'categories': _categories, 'order': query?['order'] == '5' ? _order : null});
    if (path == '/vendor/app/support/1') return _ticket();
    expect(path, '/vendor/app/support');
    queries.add(query!);
    final page = query['page'] as int;
    return _ok({
      'tickets': empty ? const [] : [_row(page)],
      'counts': {'all': empty ? 0 : 7, 'open': empty ? 0 : 3, 'closed': empty ? 0 : 4},
      'categories': _categories,
      'pagination': {'current_page': page, 'last_page': empty ? 1 : 2, 'per_page': 15, 'total': 7},
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    final form = data as FormData?;
    posts.add((path, Map.fromEntries(form?.fields ?? const []), [for (final f in form?.files ?? const []) f.key]));
    if (refuse != null) throw refuse!;
    if (path.endsWith('/close')) {
      status = 'closed';
      return _ticket('Ticket closed.');
    }
    if (path.endsWith('/reply')) {
      status = 'open';
      messages.add({'id': 3, 'mine': true, 'message': posts.last.$2['message'], 'at': 'now', 'attachment': null});
      return _ticket('Reply added.');
    }
    expect(path, '/vendor/app/support');
    return _ok({'id': 1}, 'Support ticket created.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Picks one file, as the phone's file picker would.
class _FakePicker extends FilePicker {
  _FakePicker(this.path);
  final String path;

  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true,
    int compressionQuality = 30,
    bool allowMultiple = false,
    bool withData = false,
    bool withReadStream = false,
    bool lockParentWindow = false,
    bool readSequential = false,
  }) async =>
      FilePickerResult([PlatformFile(name: 'bill.pdf', size: 3, path: path)]);
}

void main() {
  late _FakeApi api;
  final opened = <String>[];

  Future<void> open(WidgetTester tester, {String at = '/support', void Function(_FakeApi)? setUp}) async {
    tester.view
      ..physicalSize = const Size(400, 1100)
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
    registerSupport(sl);
    final router = GoRouter(initialLocation: at, routes: [
      GoRoute(path: '/support', builder: (_, __) => const SupportPage()),
      GoRoute(path: '/support/new', builder: (_, s) => TicketCreatePage(orderId: s.uri.queryParameters['order'])),
      GoRoute(path: '/support/:id', builder: (_, s) => TicketDetailPage(ticketId: s.pathParameters['id']!)),
      GoRoute(path: '/orders/:id', builder: (_, s) => Text('order ${s.pathParameters['id']}')),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('the list: counts, tabs, search, category and pages', (tester) async {
    await open(tester);
    for (final t in ['Subject 1', 'Ticket #1', 'We are on it', 'Orders \u00b7 Order TKS-5 \u00b7 2 messages', 'Last activity 2 hours ago', '7', '3', '4']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tapText(tester, 'Load more');
    expect(find.text('Subject 2'), findsOneWidget);
    await tapText(tester, 'Finished');
    expect(api.queries.last, {'filter': 'closed', 'page': 1});
    await tester.enterText(find.byType(TextField), 'parcel');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.queries.last, {'filter': 'closed', 'page': 1, 'search': 'parcel'});
  });

  testWidgets('no tickets yet', (tester) async {
    await open(tester, setUp: (a) => a.empty = true);
    expect(find.textContaining('You have not asked us anything yet.'), findsOneWidget);
    await tapText(tester, 'Finished');
    expect(find.textContaining('Nothing here.'), findsOneWidget);
  });

  testWidgets('offline offers a retry', (tester) async {
    await open(tester, setUp: (a) => a.offline = true);
    api.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('Subject 1'), findsOneWidget);
  });

  testWidgets('a new ticket is sent and opened, and the list is read again', (tester) async {
    await open(tester);
    await tapText(tester, 'Ask for help');
    await tapText(tester, 'Send to support');
    expect(find.text('Tell us what it is about'), findsOneWidget);
    expect(find.text('Choose the part of the panel'), findsOneWidget);
    expect(api.posts, isEmpty);
    await tester.enterText(find.byType(TextFormField).at(0), 'Late payout');
    await tester.enterText(find.byType(TextFormField).at(1), 'Line 1\nLine 2');
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tapText(tester, 'Payments & Settlements');
    final before = api.queries.length;
    await tapText(tester, 'Send to support');
    expect(api.posts.single.$2, {'subject': 'Late payout', 'category': 'payments', 'message': 'Line 1\nLine 2'});
    expect(find.text('Parcel is damaged'), findsOneWidget); // the ticket page
    expect(api.queries.length, before + 1);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Subject 1'), findsOneWidget); // back on the list, not on the form
    expect(find.text('Send to support'), findsNothing);
  });

  testWidgets('from an order, the ticket names it', (tester) async {
    await open(tester, at: '/support/new?order=5');
    expect(find.text('This is about order TKS-5'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'Broken');
    await tapText(tester, 'Send to support');
    expect(api.posts.single.$2, {'subject': 'Help with order TKS-5', 'category': 'orders', 'message': 'Broken', 'order_id': '5'});
  });

  testWidgets("the server's refusal keeps the form", (tester) async {
    await open(tester, at: '/support/new?order=5', setUp: (a) => a.refuse = const ValidationException('Too big.', {'attachment': 'Too big.'}, 422));
    await tester.enterText(find.byType(TextFormField).at(1), 'Broken');
    await tapText(tester, 'Send to support');
    expect(find.text('Too big.'), findsWidgets);
    expect(find.text('Broken'), findsOneWidget);
  });

  testWidgets('the conversation, its order and attachment', (tester) async {
    await open(tester, at: '/support/1');
    for (final t in ['Subject 1', 'You', 'Taksh Support', 'We are checking', 'Orders \u00b7 Opened 01 Dec 2026, 10:00 AM', 'Placed 01 Dec 2026']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tapText(tester, 'photo.jpg');
    expect(opened, ['https://example.test/photo.jpg']);
    await tapText(tester, 'Open order');
    expect(find.text('order 5'), findsOneWidget);
  });

  testWidgets('a reply with a file', (tester) async {
    final file = File('${Directory.systemTemp.createTempSync().path}/bill.pdf')..writeAsStringSync('pdf');
    addTearDown(() => file.parent.deleteSync(recursive: true));
    FilePicker.platform = _FakePicker(file.path);
    await open(tester, at: '/support/1');
    await tester.tap(find.byTooltip('Send reply'));
    await tester.pump();
    expect(api.posts, isEmpty);
    await tester.tap(find.byTooltip('Add a photo or a PDF'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Choose a file (PDF or image)');
    expect(find.text('bill.pdf'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Here is the bill');
    await tester.runAsync(() async {
      await tester.tap(find.byTooltip('Send reply'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(api.posts.single.$2, {'message': 'Here is the bill'});
    expect(api.posts.single.$3, ['attachment']);
    expect(find.text('Here is the bill'), findsOneWidget); // in the conversation; the box is empty
    expect(find.text('bill.pdf'), findsNothing);
    expect(find.text('Waiting on us'), findsOneWidget);
  });

  testWidgets('a reply refused because support finished the ticket', (tester) async {
    await open(tester, at: '/support/1');
    api
      ..status = 'resolved'
      ..refuse = const BadRequestException('This ticket is closed.', 422);
    await tester.enterText(find.byType(TextField), 'Hello?');
    await tester.tap(find.byTooltip('Send reply'));
    await tester.pumpAndSettle();
    expect(find.text('This ticket is closed.'), findsOneWidget);
    expect(find.text('Resolved'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Raise a new one'), findsOneWidget);
  });

  testWidgets('closing asks first', (tester) async {
    await open(tester, at: '/support/1');
    await tapText(tester, 'Close ticket');
    await tapText(tester, 'Cancel');
    expect(api.posts, isEmpty);
    await tapText(tester, 'Close ticket');
    await tapText(tester, 'Close ticket');
    expect(api.posts.single.$1, '/vendor/app/support/1/close');
    expect(find.text('Closed'), findsOneWidget);
    expect(find.text('Close ticket'), findsNothing);
  });
}
