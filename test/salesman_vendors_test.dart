import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/widgets/widgets.dart';
import 'package:taksh_vendor/features/auth/data/datasources/registration_remote_datasource.dart';
import 'package:taksh_vendor/features/auth/di/registration_di.dart';
import 'package:taksh_vendor/features/auth/domain/entities/registration.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/registration_cubit.dart';
import 'package:taksh_vendor/features/auth/presentation/pages/register_page.dart';
import 'package:taksh_vendor/features/salesman/di/salesman_di.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/salesman_dashboard_page.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/salesman_vendor_page.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/salesman_vendors_page.dart';

/// Stands in for the server: answers like /api/salesman/app/*.
class _FakeApi implements ApiClient {
  bool offline = false;
  final List<(String, bool)> calls = []; // path, public
  List<Map<String, Object?>> shops = [
    _shop(3, 'Shree Kirana', 'to_visit'),
    _shop(2, 'Om Store', 'approved'),
    _shop(1, 'Old Shop', 'rejected'),
  ];

  static Map<String, Object?> _shop(int id, String name, String bucket) => {
        'id': id, 'shop_name': name, 'owner_name': 'Owner $id', 'mobile': '900000000$id', 'address': 'Road $id',
        'pincode': '39500$id', 'added_on': '0$id Dec 2026', 'bucket': bucket,
      };

  Response<dynamic> _ok(Object? data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  int _count(String b) => shops.where((s) => s['bucket'] == b).length;

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    calls.add((path, public));
    if (offline) throw const NetworkException();
    if (path == '/vendor/registration/states') return _ok({'states': ['Gujarat']});
    if (path == '/salesman/app/dashboard') {
      return _ok({
        'name': 'Ravi',
        'counts': {'all': shops.length, for (final b in ['to_visit', 'approved', 'rejected']) b: _count(b)},
        'latest': shops,
      });
    }
    if (path == '/salesman/app/vendors') return _ok({'vendors': shops});
    final shop = shops.firstWhere((s) => path.endsWith('/${s['id']}'));
    return _ok({
      'vendor': {
        ...shop,
        'email': null, 'area': 'Surat, Gujarat', 'map_url': 'https://www.google.com/maps?q=1,2',
        'can_verify': shop['bucket'] == 'to_visit', 'approved_by': 'You', 'approved_at': '03 Dec 2026',
        'papers': [
          {'id': 1, 'name': 'GST certificate', 'number': '24ABCDE1234F1Z5', 'file': 'https://x.test/a.pdf', 'is_verified': true},
          {'id': 2, 'name': 'Shop agreement', 'number': null, 'file': null, 'is_verified': false},
        ],
      },
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    calls.add((path, public));
    if (path.endsWith('/pan') || path.endsWith('/bank')) {
      return Response(requestOptions: RequestOptions(), data: {'status': 'verified', 'message': 'OK'});
    }
    shops = [_shop(4, 'New Shop', 'approved'), ...shops];
    return _ok({'vendor_id': 4}, 'New Shop is added and approved.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, String at, {void Function(_FakeApi)? setUp, double width = 400}) async {
    tester.view
      ..physicalSize = Size(width, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi();
    setUp?.call(api);
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerRegistration(sl);
    registerSalesman(sl);
    final router = GoRouter(initialLocation: at, routes: [
      GoRoute(path: '/salesman/dashboard', builder: (_, __) => const SalesmanDashboardPage()),
      GoRoute(path: '/salesman/vendors', builder: (_, s) => SalesmanVendorsPage(show: s.uri.queryParameters['show'])),
      GoRoute(path: '/salesman/vendors/add', builder: (_, __) => const RegisterPage(salesman: true)),
      GoRoute(path: '/salesman/vendors/:id', builder: (_, s) => SalesmanVendorPage(vendorId: s.pathParameters['id']!)),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(path: '/login', builder: (_, __) => const SizedBox()),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  int selected(WidgetTester tester) => tester.widget<StatusPillGrid>(find.byType(StatusPillGrid)).selected;

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  testWidgets('every part of the dashboard opens its page', (tester) async {
    for (final (what, group) in [('See the list', 1), ('To visit', 1), ('Approved', 2), ('Turned away', 3), ('All yours', 0), ('See all', 0)]) {
      await open(tester, '/salesman/dashboard');
      await tap(tester, find.text(what).first);
      expect(find.byType(SalesmanVendorsPage), findsOneWidget, reason: what);
      expect(selected(tester), group, reason: what);
      expect(find.text('Shree Kirana'), group < 2 ? findsOneWidget : findsNothing, reason: what);
    }

    await open(tester, '/salesman/dashboard');
    await tap(tester, find.text('Om Store'));
    expect(find.byType(SalesmanVendorPage), findsOneWidget);
    expect(find.text('You approved this shop on 03 Dec 2026. They can log in and sell.'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Hello, Ravi'), findsOneWidget);
  });

  testWidgets('list: search, groups, empty group, narrow phone', (tester) async {
    await open(tester, '/salesman/vendors', width: 340);
    expect(tester.takeException(), isNull);
    expect(find.text('Added 03 Dec 2026'), findsOneWidget);
    for (final (typed, name) in [('OM ST', 'Om Store'), ('owner 1', 'Old Shop'), ('9000000003', 'Shree Kirana'), ('road 2', 'Om Store')]) {
      await tester.enterText(find.byType(TextField), typed);
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget, reason: typed);
      expect(find.text(name), findsOneWidget, reason: typed);
    }
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nothing matches what you typed.'), findsOneWidget);

    await open(tester, '/salesman/vendors?show=rejected', setUp: (a) => a.shops.removeLast());
    expect(find.text('Nothing in rejected'), findsOneWidget);
  });

  testWidgets('a shop: papers and what is left to do', (tester) async {
    await open(tester, '/salesman/vendors/3');
    expect(find.textContaining('Go and see the shop'), findsOneWidget);
    expect(find.text('Surat, Gujarat'), findsOneWidget);
    expect(find.text('—'), findsOneWidget); // no email
    expect(find.text('24ABCDE1234F1Z5'), findsOneWidget);
    expect(find.text('No file'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Open in Google Maps'), findsOneWidget);
  });

  testWidgets('adding a shop: saved, then the dashboard counts it', (tester) async {
    await open(tester, '/salesman/dashboard', setUp: (a) => a.shops = []);
    expect(find.text('Nothing waiting on a visit'), findsOneWidget);
    await tap(tester, find.text('Add your first vendor'));
    expect(find.text('Add Vendor'), findsOneWidget);
    expect(find.textContaining('approved the moment you save'), findsOneWidget);

    final form = BlocOf.of(tester);
    await form.submit(const RegistrationSubmission(fields: {}, files: {}));
    await tester.pumpAndSettle();
    expect(api.calls.last, ('/salesman/app/vendors', false));
    expect(find.text('Vendor added'), findsOneWidget);
    expect(find.text('New Shop is added and approved.'), findsOneWidget);
    await tap(tester, find.text('Done'));
    expect(find.text('New Shop'), findsOneWidget);
  });

  testWidgets('the vendor sign-up page is as it was', (tester) async {
    await open(tester, '/register');
    expect(find.text('Vendor Registration'), findsOneWidget);
    expect(find.textContaining('approved the moment you save'), findsNothing);
    await BlocOf.of(tester).submit(const RegistrationSubmission(fields: {}, files: {}));
    await tester.pumpAndSettle();
    expect(api.calls.last, ('/vendor/registration/register', true));
    expect(find.text('Registration submitted'), findsOneWidget);
    expect(find.text('Back to login'), findsOneWidget);
  });

  test('the PAN and bank checks go to the right side', () async {
    for (final (salesman, base) in [(true, '/salesman/app/vendors/verify'), (false, '/vendor/registration/verify')]) {
      final api = _FakeApi();
      final source = RegistrationRemoteDataSourceImpl(api, salesman: salesman);
      await source.verifyPan('ABCDE1234F');
      await source.verifyBank(account: '1', ifsc: 'HDFC0001234', name: 'N');
      expect(api.calls, [('$base/pan', !salesman), ('$base/bank', !salesman)]);
    }
  });

  testWidgets('offline offers a retry', (tester) async {
    for (final at in ['/salesman/vendors', '/salesman/vendors/3', '/salesman/dashboard']) {
      await open(tester, at, setUp: (a) => a.offline = true);
      api.offline = false;
      await tap(tester, find.text('Try again'));
      expect(find.text('Shree Kirana'), findsWidgets, reason: at);
    }
  });
}

/// The form's cubit, read from the page on screen.
class BlocOf {
  static RegistrationCubit of(WidgetTester tester) =>
      BlocProvider.of<RegistrationCubit>(tester.element(find.text('Business check')));
}
