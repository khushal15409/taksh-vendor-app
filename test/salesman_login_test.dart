import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/network/session_events.dart';
import 'package:taksh_vendor/core/routing/app_router.dart';
import 'package:taksh_vendor/core/routing/app_routes.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/utils/secure_store.dart';
import 'package:taksh_vendor/core/widgets/widgets.dart';
import 'package:taksh_vendor/features/auth/data/models/vendor_session_model.dart';
import 'package:taksh_vendor/features/auth/di/auth_di.dart';
import 'package:taksh_vendor/features/auth/domain/repositories/auth_repository.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_event.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_state.dart';
import 'package:taksh_vendor/features/auth/presentation/pages/login_page.dart';
import 'package:taksh_vendor/features/salesman/di/salesman_di.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/salesman_dashboard_page.dart';

class _Store implements SecureStore {
  String? token;
  String? session;
  @override
  Future<void> saveToken(String t) async => token = t;
  @override
  Future<String?> getToken() async => token;
  @override
  Future<void> clearToken() async => token = null;
  @override
  Future<void> saveSession(String json) async => session = json;
  @override
  Future<String?> getSession() async => session;
  @override
  Future<void> clearSession() async => session = null;
}

/// Stands in for the server: the vendor and the salesman login, and the salesman dashboard.
class _FakeApi implements ApiClient {
  final List<(String, Object?)> calls = [];
  Object? refuse;
  bool noShops = false;

  Response<dynamic> _ok(Object? data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  static Map<String, Object?> _person(String type) =>
      {'id': 5, 'mobile': '9000000005', 'name': 'Ravi', 'email': 'ravi@example.test', 'user_type': type};
  static final _vendor = {
    'user': _person('vendor'),
    'vendor': {'id': 1, 'shop_name': 'Shop', 'vendor_name': 'Shop'},
    'is_sub_user': false,
    'permissions': null,
  };

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    calls.add((path, data));
    if (refuse != null) throw refuse!;
    if (path == '/salesman/app/login/verify-otp') return _ok({'user': _person('salesman'), 'token': 'S'});
    if (path == '/vendor/login/verify-otp') return _ok({..._vendor, 'token': 'V'});
    return _ok(<String, Object?>{}, 'Code sent.');
  }

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    calls.add((path, null));
    if (refuse != null) throw refuse!;
    if (path == '/salesman/app/me') return _ok({'user': _person('salesman')});
    if (path == '/vendor/me') return _ok(_vendor);
    expect(path, '/salesman/app/dashboard');
    return _ok({
      'name': 'Ravi',
      'counts': noShops
          ? {'all': 0, 'to_visit': 0, 'approved': 0, 'rejected': 0}
          : {'all': 16, 'to_visit': 1, 'approved': 12, 'rejected': 3},
      'latest': noShops
          ? <Object>[]
          : [
              {'id': 1, 'shop_name': 'Shree Kirana', 'mobile': '9000000011', 'address': 'A long road name in a long city name', 'bucket': 'to_visit'},
              {'id': 2, 'shop_name': 'Om Store', 'mobile': null, 'address': null, 'bucket': 'approved'},
            ],
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;
  late _Store store;

  Future<void> start() async {
    SharedPreferences.setMockInitialValues({});
    api = _FakeApi();
    store = _Store();
    await sl.reset();
    sl
      ..registerSingleton<ApiClient>(api)
      ..registerSingleton<SecureStore>(store)
      ..registerSingleton(SessionEvents());
    registerAuth(sl);
    registerSalesman(sl);
  }

  Future<void> show(WidgetTester tester, Widget page, {Size size = const Size(400, 1100)}) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(BlocProvider<AuthBloc>.value(
      value: sl<AuthBloc>(),
      child: MaterialApp(theme: AppTheme.light, home: page),
    ));
    await tester.pumpAndSettle();
  }

  /// Leaves the page, as the router does after a login (its resend timer stops).
  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  Future<void> login(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField), '9000000005');
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(find.byType(TextFormField), '1234');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('the Salesman tab logs in a salesman', (tester) async {
    await start();
    await show(tester, const LoginPage(), size: const Size(340, 700));
    expect(find.text('Vendor Login'), findsOneWidget);
    expect(find.text('Register here'), findsOneWidget);

    await tester.tap(find.text('Salesman'));
    await tester.pumpAndSettle();
    expect(find.text('Salesman Login'), findsOneWidget);
    expect(find.text('Register here'), findsNothing);
    expect(tester.takeException(), isNull);

    await login(tester);
    expect(api.calls.map((c) => c.$1), ['/salesman/app/login/send-otp', '/salesman/app/login/verify-otp']);
    expect(api.calls.last.$2, {'mobile': '9000000005', 'otp': '1234'});
    final auth = sl<AuthBloc>().state;
    expect([auth.status, auth.session!.isSalesman, store.token], [AuthStatus.authenticated, true, 'S']);
    await leave(tester);
  });

  testWidgets('the Vendor tab still logs in a vendor', (tester) async {
    await start();
    await show(tester, const LoginPage());
    await login(tester);
    expect(api.calls.map((c) => c.$1), ['/vendor/login/send-otp', '/vendor/login/verify-otp']);
    expect([sl<AuthBloc>().state.session!.isSalesman, store.token], [false, 'V']);
    await leave(tester);
  });

  testWidgets('salesman by email; changing the tab drops the code step', (tester) async {
    await start();
    await show(tester, const LoginPage());
    await tester.tap(find.text('Salesman'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Email'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'ravi@example.test');
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(api.calls.single.$1, '/salesman/app/login/send-otp-email');
    expect(find.text('Verify OTP'), findsOneWidget);

    await tester.tap(find.text('Vendor'));
    await tester.pump();
    expect(find.text('Verify OTP'), findsNothing);
    expect(find.text('Vendor Login'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a refused login shows why and stays on the page', (tester) async {
    await start();
    api.refuse = const BadRequestException('Your salesman account is inactive. Please contact administrator.', 422);
    await show(tester, const LoginPage());
    await tester.tap(find.text('Salesman'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '9000000005');
    await tester.tap(find.text('Send OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Your salesman account is inactive. Please contact administrator.'), findsOneWidget);
    expect(find.text('Salesman Login'), findsOneWidget);
  });

  test('opening the app again and logging out use the right side', () async {
    for (final (login, me, out) in [(true, '/salesman/app/me', '/salesman/app/logout'), (false, '/vendor/me', '/vendor/logout')]) {
      await start();
      final repo = sl<AuthRepository>();
      await repo.verifyOtp(contact: '9000000005', isEmail: false, otp: '1234', isSalesman: login);
      final back = (await repo.restoreSession()).getOrElse(() => null);
      expect([back!.isSalesman, api.calls.last.$1], [login, me]);

      api.refuse = const NetworkException(); // offline: the saved login is kept
      expect((await repo.restoreSession()).getOrElse(() => null)!.isSalesman, login);

      api.refuse = null;
      await repo.logout();
      expect([api.calls.last.$1, store.token, store.session], [out, null, null]);
    }
  });

  test('a session saved by the older app is a vendor', () {
    final old = VendorSessionModel.fromApi(_FakeApi._vendor).toJson()..remove('isSalesman');
    expect(VendorSessionModel.fromJson(old).isSalesman, isFalse);
  });

  test('each person stays on their own pages', () {
    AuthState of(String type) => AuthState(
        status: AuthStatus.authenticated, session: VendorSessionModel.fromApi({'user': _FakeApi._person(type)}));
    final salesman = of('salesman');
    final vendor = of('vendor');
    for (final at in [AppRoutes.login, AppRoutes.splash, AppRoutes.dashboard, AppRoutes.wallet, '/orders/4']) {
      expect(AppRouter.redirect(salesman, at), AppRoutes.salesmanDashboard);
    }
    expect(AppRouter.redirect(salesman, AppRoutes.salesmanDashboard), isNull);
    expect(AppRouter.redirect(salesman, AppRoutes.documentation), isNull);

    expect(AppRouter.redirect(vendor, AppRoutes.login), AppRoutes.dashboard);
    expect(AppRouter.redirect(vendor, AppRoutes.salesmanDashboard), AppRoutes.dashboard);
    for (final at in [AppRoutes.dashboard, AppRoutes.wallet, '/orders/4', AppRoutes.documentation]) {
      expect(AppRouter.redirect(vendor, at), isNull);
    }
  });

  testWidgets('dashboard: figures, latest shops, own bar and logout', (tester) async {
    await start();
    sl<AuthBloc>().add(const AuthOtpSubmitted(contact: '9000000005', isEmail: false, otp: '1234', isSalesman: true));
    await tester.pump();
    await show(tester, const SalesmanDashboardPage(), size: const Size(320, 1100));
    expect(find.text('Hello, Ravi'), findsOneWidget);
    expect(find.text('1 shop to go and see'), findsOneWidget);
    expect(find.text('See the list'), findsOneWidget);
    for (final n in ['1', '3', '12', '16']) {
      expect(find.text(n), findsOneWidget);
    }
    expect(find.text('Shree Kirana'), findsOneWidget);
    expect(find.text('No number'), findsOneWidget);
    expect(find.byType(CatalogueSwitchesBar), findsNothing);
    expect(find.text('Products'), findsNothing);
    expect(find.text('Orders'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(api.calls.last.$1, '/salesman/app/logout');
    expect(sl<AuthBloc>().state.status, AuthStatus.unauthenticated);
  });

  testWidgets('dashboard: no shops, and a retry when offline', (tester) async {
    await start();
    api.noShops = true;
    api.refuse = const NetworkException();
    await show(tester, const SalesmanDashboardPage());
    api.refuse = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Nothing waiting on a visit'), findsOneWidget);
    expect(find.text('No shops on your list yet'), findsOneWidget);
  });
}
