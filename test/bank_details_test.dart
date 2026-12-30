import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/settings/di/bank_di.dart';
import 'package:taksh_vendor/features/settings/presentation/pages/bank_details_page.dart';

/// Stands in for the server: answers like /api/vendor/app/bank.
class _FakeApi implements ApiClient {
  bool offline = false;
  bool locked = true;
  String? file = 'https://example.test/cheque.jpg';
  Map<String, Object?> check = {'status': 'verified', 'message': 'Account belongs to ASHA.', 'match': 100};
  Map<String, String>? refuse;
  final List<Object?> checks = [];
  final List<Map<String, String>> saved = [];

  Response<dynamic> _ok(Object data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    expect(path, '/vendor/app/bank');
    return _ok({
      'bank': {
        'bank_account_number': locked ? '50100123' : '',
        'ifsc_code': locked ? 'HDFC0001234' : '',
        'bank_holder_name': 'Asha Patel',
        'bank_name': locked ? 'HDFC Bank' : '',
        'bank_branch': locked ? 'Pune' : null,
        'upi': null,
        'file_url': file,
      },
      'verified': locked,
      'locked': locked,
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    if (path == '/vendor/app/bank/verify') {
      checks.add(data);
      return _ok(check);
    }
    expect(path, '/vendor/app/bank');
    saved.add(Map.fromEntries((data! as FormData).fields));
    if (refuse != null) throw ValidationException(refuse!.values.first, refuse!, 422);
    locked = true;
    return _ok(const [], 'Bank details updated successfully.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;
  final opened = <String>[];

  Future<void> open(WidgetTester tester, {void Function(_FakeApi)? setUp}) async {
    tester.view
      ..physicalSize = const Size(400, 1500)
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
    registerBank(sl);
    final router = GoRouter(initialLocation: '/bank', routes: [
      GoRoute(path: '/bank', builder: (_, __) => const BankDetailsPage()),
      GoRoute(path: '/support/new', builder: (_, __) => const Text('new ticket')),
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

  Future<void> fill(WidgetTester tester) async {
    for (final (i, v) in ['50100123', 'hdfc0001234', 'Asha Patel', 'HDFC Bank', 'Pune'].indexed) {
      await tester.enterText(find.byType(TextFormField).at(i), v);
    }
    await tester.pump();
  }

  testWidgets('an account on file is only shown', (tester) async {
    await open(tester);
    for (final t in ['50100123', 'HDFC0001234', 'Asha Patel', 'HDFC Bank', 'Pune', '\u2014', 'Verified']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.byType(TextFormField), findsNothing);
    expect(find.textContaining('Preview'), findsNothing);
    await tapText(tester, 'View passbook or cheque');
    expect(opened, ['https://example.test/cheque.jpg']);
    await tapText(tester, 'Raise a support ticket');
    expect(find.text('new ticket'), findsOneWidget);
  });

  testWidgets('a first account is checked, then saved, then locked', (tester) async {
    await open(tester, setUp: (a) => a.locked = false);
    expect(find.text('Not verified'), findsOneWidget);
    await tapText(tester, 'Save Bank Details');
    expect(find.text('Account number is required'), findsOneWidget);
    await tapText(tester, 'Verify account');
    expect(api.checks, isEmpty);

    await fill(tester);
    await tapText(tester, 'Save Bank Details');
    expect(api.saved, isEmpty); // not checked yet
    await tapText(tester, 'Verify account');
    expect(api.checks, [{'account': '50100123', 'ifsc': 'HDFC0001234', 'name': 'Asha Patel'}]);
    expect(find.text('Account belongs to ASHA.'), findsOneWidget);

    // Editing the account drops the tick.
    await tester.enterText(find.byType(TextFormField).first, '50100124');
    await tester.pump();
    expect(find.textContaining('verify again'), findsOneWidget);
    await tapText(tester, 'Save Bank Details');
    expect(api.saved, isEmpty);
    await tapText(tester, 'Verify account');
    await tapText(tester, 'Save Bank Details');
    expect(api.saved, [
      {'bank_account_number': '50100124', 'ifsc_code': 'HDFC0001234', 'bank_holder_name': 'Asha Patel', 'bank_name': 'HDFC Bank', 'bank_branch': 'Pune'}
    ]);
    expect(find.textContaining('cannot be changed once they are on file'), findsOneWidget);
    expect(find.byType(TextFormField), findsNothing);
  });

  testWidgets('the file is needed when none is on file; a failed check is shown', (tester) async {
    await open(tester, setUp: (a) => a
      ..locked = false
      ..file = null
      ..check = {'status': 'failed', 'message': 'INVALID_ACCOUNT', 'match': null});
    await fill(tester);
    await tapText(tester, 'Verify account');
    expect(find.text('INVALID_ACCOUNT'), findsOneWidget);
    await tapText(tester, 'Save Bank Details');
    expect(find.text('Attach the passbook or cancelled cheque'), findsOneWidget);
    expect(api.saved, isEmpty);
  });

  testWidgets("the server's refusal is shown and the form kept", (tester) async {
    await open(tester, setUp: (a) => a
      ..locked = false
      ..refuse = {'bank_verified': 'The bank account has not been verified.'});
    await fill(tester);
    await tapText(tester, 'Verify account');
    await tapText(tester, 'Save Bank Details');
    expect(find.text('The bank account has not been verified.'), findsWidgets);
    expect(find.text('50100123'), findsOneWidget);
    expect(find.text('Save Bank Details'), findsOneWidget);
  });

  testWidgets('a name that does not match is a warning, not a stop', (tester) async {
    await open(tester, setUp: (a) => a
      ..locked = false
      ..check = {'status': 'verified', 'message': 'Account belongs to RAVI.', 'match': 10});
    await fill(tester);
    await tapText(tester, 'Verify account');
    expect(find.textContaining('does not look like the one on this form'), findsOneWidget);
    await tapText(tester, 'Save Bank Details');
    expect(api.saved, hasLength(1));
  });

  testWidgets('offline offers a retry', (tester) async {
    await open(tester, setUp: (a) => a.offline = true);
    expect(find.text('No internet connection'), findsOneWidget);
    api.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('50100123'), findsOneWidget);
  });
}
