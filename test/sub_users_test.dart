import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/routing/app_routes.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/widgets/menu_items.dart';
import 'package:taksh_vendor/features/auth/domain/entities/vendor_session.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_state.dart';
import 'package:taksh_vendor/features/sub_users/di/sub_users_di.dart';
import 'package:taksh_vendor/features/sub_users/presentation/pages/sub_user_form_page.dart';
import 'package:taksh_vendor/features/sub_users/presentation/pages/sub_users_page.dart';

/// Stands in for the server: answers like /api/vendor/app/sub-users.
class _FakeApi implements ApiClient {
  bool offline = false;
  Object? refuse;
  final List<(String, String, Object?)> sent = [];
  final List<Map<String, Object?>> users = [
    {'id': 2, 'name': 'Mina', 'mobile': '9000000002', 'email': 'mina@example.test', 'is_active': true, 'permissions': ['payments', 'orders']},
    {'id': 1, 'name': 'Ravi', 'mobile': '9000000001', 'email': 'ravi@example.test', 'is_active': false, 'permissions': <String>[]},
  ];
  static const _sections = [
    {'key': 'products', 'label': 'Products', 'hint': 'Products and attributes'},
    {'key': 'orders', 'label': 'Orders', 'hint': 'Orders and returns'},
    {'key': 'payments', 'label': 'Payments', 'hint': 'Wallet and bank details'},
  ];

  Response<dynamic> _ok(Object? data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  Map<String, Object?> _one(String path) => users.firstWhere((u) => path.split('/').contains('${u['id']}'));

  void _note(String verb, String path, Object? data) {
    sent.add((verb, path, data));
    if (offline) throw const NetworkException();
    if (refuse != null) throw refuse!;
  }

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    if (path == '/vendor/app/sub-users') return _ok({'sub_users': [for (final u in users) {...u}], 'sections': _sections});
    if (path == '/vendor/app/sub-users/options') return _ok({'sections': _sections});
    return _ok({'sub_user': _one(path), 'sections': _sections});
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    _note('post', path, data);
    if (path.endsWith('/toggle')) {
      final u = _one(path)..['is_active'] = (data! as Map)['is_active'];
      return _ok({'sub_user': u}, '${u['name']} ${u['is_active'] == true ? 'can log in again.' : 'can no longer log in.'}');
    }
    expect(path, '/vendor/app/sub-users');
    users.insert(0, {'id': 3, ...(data! as Map).cast<String, Object?>()});
    return _ok({'sub_user': users.first}, '${users.first['name']} is added. They can log in with their mobile number.');
  }

  @override
  Future<Response<dynamic>> put(String path, {Object? data, Duration? timeout}) async {
    _note('put', path, data);
    final u = _one(path)..addAll((data! as Map).cast<String, Object?>());
    return _ok({'sub_user': u}, '${u['name']} is updated.');
  }

  @override
  Future<Response<dynamic>> delete(String path, {Object? data}) async {
    _note('delete', path, null);
    final u = _one(path);
    users.remove(u);
    return _ok(null, '${u['name']} is removed.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Only its session matters here.
class _FakeAuth implements AuthBloc {
  _FakeAuth(this.state);
  @override
  final AuthState state;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

VendorSession _session({required bool staff, List<String>? permissions}) => VendorSession(
      userId: 7, mobile: '', name: '', email: '', vendorId: 1, shopName: '', vendorName: '', isSubUser: staff, permissions: permissions);

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {String at = '/sub-users', void Function(_FakeApi)? setUp, VendorSession? session}) async {
    tester.view
      ..physicalSize = const Size(400, 1100)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi();
    setUp?.call(api);
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    if (session != null) sl.registerSingleton<AuthBloc>(_FakeAuth(AuthState(session: session)));
    registerSubUsers(sl);
    final router = GoRouter(initialLocation: at, routes: [
      GoRoute(path: '/sub-users', builder: (_, __) => const SubUsersPage()),
      GoRoute(path: '/sub-users/add', builder: (_, __) => const SubUserFormPage()),
      GoRoute(path: '/sub-users/:id/edit', builder: (_, s) => SubUserFormPage(subUserId: s.pathParameters['id'])),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, String label) async {
    final button = find.widgetWithText(ElevatedButton, label);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
  }

  Finder field(int i) => find.byType(TextFormField).at(i);

  testWidgets('lists the staff with their state and sections in the web order', (tester) async {
    await open(tester);
    expect(find.text('Mina'), findsOneWidget);
    expect(find.text('+91 9000000002'), findsOneWidget);
    expect(find.text('mina@example.test'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Switched off'), findsOneWidget);
    expect(find.text('Dashboard only'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Orders').first).dx, lessThan(tester.getTopLeft(find.text('Payments')).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows the empty page, and a retry when offline', (tester) async {
    await open(tester, setUp: (a) => a.offline = true);
    expect(find.text('Try again'), findsOneWidget);
    api
      ..offline = false
      ..users.clear();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No sub users yet'), findsOneWidget);
    expect(find.text('Add your first sub user'), findsOneWidget);
  });

  testWidgets('switches a login off, and keeps it on when that fails', (tester) async {
    await open(tester);
    api.refuse = const ServerException('Please try again.');
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(find.text('Please try again.'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);

    api.refuse = null;
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(api.sent.last.$2, '/vendor/app/sub-users/2/toggle');
    expect(api.sent.last.$3, {'is_active': false});
    expect(find.text('Mina can no longer log in.'), findsOneWidget);
    expect(find.text('Switched off'), findsNWidgets(2));
  });

  testWidgets('removes only after a yes', (tester) async {
    await open(tester);
    await tester.tap(find.text('Remove').first);
    await tester.pumpAndSettle();
    expect(find.text('Remove Mina?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.sent, isEmpty);

    await tester.tap(find.text('Remove').first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Remove')));
    await tester.pumpAndSettle();
    expect(api.sent.single.$1, 'delete');
    expect(api.sent.single.$2, '/vendor/app/sub-users/2');
    expect(find.text('Mina is removed.'), findsOneWidget);
    expect(find.text('Mina'), findsNothing);
  });

  testWidgets('adds one with no sections and comes back to a fresh list', (tester) async {
    await open(tester);
    await tester.tap(find.text('Add sub user'));
    await tester.pumpAndSettle();
    await submit(tester, 'Add sub user');
    await tester.pumpAndSettle();
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('The mobile number must be 10 digits.'), findsOneWidget);
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(api.sent, isEmpty);

    await tester.enterText(field(0), 'Asha');
    await tester.enterText(field(1), '9000000003');
    await tester.enterText(field(2), 'asha@example.test');
    await submit(tester, 'Add sub user');
    await tester.pumpAndSettle();
    expect(api.sent.single.$3, {
      'name': 'Asha',
      'mobile': '9000000003',
      'email': 'asha@example.test',
      'is_active': true,
      'permissions': <String>[],
    });
    expect(find.text('Asha is added. They can log in with their mobile number.'), findsOneWidget);
    expect(find.text('Asha'), findsOneWidget);
    expect(find.text('Dashboard only'), findsNWidgets(2));
  });

  testWidgets('shows what the server refused at its field until it is changed', (tester) async {
    await open(tester, at: '/sub-users/add');
    await tester.enterText(field(0), 'Asha');
    await tester.enterText(field(1), '9000000001');
    await tester.enterText(field(2), 'asha@example.test');
    api.refuse = const ValidationException('Please check the form.', {'mobile': 'That mobile number already has an account.'});
    await submit(tester, 'Add sub user');
    await tester.pumpAndSettle();
    // At the field, back in view.
    expect(find.text('That mobile number already has an account.').hitTestable(), findsOneWidget);

    api.refuse = null;
    await tester.enterText(field(1), '9000000009');
    await submit(tester, 'Add sub user');
    await tester.pumpAndSettle();
    expect((api.sent.last.$3! as Map)['mobile'], '9000000009');
    expect(find.text('Asha'), findsOneWidget);
  });

  testWidgets('changes one, starting from what is saved', (tester) async {
    await open(tester);
    await tester.tap(find.text('Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Mina'), findsOneWidget);
    expect(find.byIcon(Icons.check_box), findsNWidgets(2));
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('Clear all'), findsOneWidget);
    await tester.tap(find.text('Payments'));
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();
    await submit(tester, 'Save changes');
    await tester.pumpAndSettle();
    expect(api.sent.single.$1, 'put');
    expect(api.sent.single.$2, '/vendor/app/sub-users/2');
    expect((api.sent.single.$3! as Map)['permissions'], ['products', 'orders']);
    expect((api.sent.single.$3! as Map)['is_active'], false);
    expect(find.text('Mina is updated.'), findsOneWidget);
  });

  test('the menu shows a staff login only its own sections', () {
    List<String> shown(VendorSession? s) => [for (final m in vendorMenu) if (menuShows(m.route, s)) m.label];
    final all = [for (final m in vendorMenu) m.label];
    expect(shown(null), all);
    expect(shown(_session(staff: false)), all);
    expect(shown(_session(staff: true, permissions: [])), ['Dashboard', 'KPI Dashboard', 'Documentation']);
    expect(shown(_session(staff: true, permissions: ['orders', 'payments'])),
        ['Dashboard', 'KPI Dashboard', 'Order History', 'Return Orders', 'Wallet', 'Bank Details', 'Documentation']);
    expect(menuShows(AppRoutes.notifications, _session(staff: true, permissions: [])), isTrue);
  });

  testWidgets('the bottom bar and More follow the signed-in person', (tester) async {
    await open(tester, session: _session(staff: true, permissions: ['orders', 'payments']));
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Products'), findsNothing);
    expect(find.text('Inventory'), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Return Orders'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Reviews'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
