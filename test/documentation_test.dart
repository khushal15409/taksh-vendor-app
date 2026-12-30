import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/routing/app_routes.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/auth/domain/entities/vendor_session.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taksh_vendor/features/auth/presentation/bloc/auth_state.dart';
import 'package:taksh_vendor/features/documentation/di/documentation_di.dart';
import 'package:taksh_vendor/features/documentation/presentation/pages/documentation_page.dart';

/// Stands in for the server: answers like /api/{vendor,salesman}/app/documentation.
class _FakeApi implements ApiClient {
  bool offline = false;
  String title = 'How this panel works';
  final List<String> calls = [];

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (!path.endsWith('/documentation')) throw const NetworkException(); // the bell
    calls.add(path);
    if (offline) throw const NetworkException();
    Map<String, Object?> section(String title, List<Object?> blocks) => {'title': title, 'icon': 'new-icon', 'blocks': blocks};
    return Response(requestOptions: RequestOptions(), data: {
      'success': true,
      'message': 'ok',
      'data': {
        'title': title,
        'intro': 'Intro',
        'panels': [
          {'tag': 'You are here', 'tone': 'blue', 'title': 'The shop', 'text': 'Your shop'},
        ],
        'tabs': [
          {'key': 'a', 'label': 'Overview', 'sections': [
            section('Life of an order', [
              {'type': 'hologram', 'text': 'From a later version'},
              {'type': 'flow', 'boxes': [
                {'title': 'Placed', 'text': 'customer app', 'tone': 'grey'},
                {'title': 'Wallet', 'text': 'withdrawable', 'tone': 'orange'},
              ], 'out': 'Way out', 'back': 'Way back', 'text': 'Paid early', 'caption': null},
              {'type': 'note', 'text': 'Into your **Wallet** then'},
            ]),
            section('Charges', [
              {'type': 'heading', 'text': 'GST included'},
              {'type': 'table', 'head': ['Line', 'What it is'], 'items': [{'title': 'GST', 'text': 'Split out'}]},
            ]),
          ]},
          {'key': 'b', 'label': 'Salesman panel', 'sections': [
            section('Signing up', [
              {'type': 'lead', 'text': 'With the owner'},
              {'type': 'steps', 'items': ['**Fill** the form', '**Submit.**']},
              {'type': 'menu', 'items': [{'title': 'Vendors', 'text': 'Your shops'}]},
            ]),
          ]},
        ],
      },
    });
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Auth implements AuthBloc {
  _Auth(this.salesman);
  final bool salesman;
  @override
  AuthState get state => AuthState(
        status: AuthStatus.authenticated,
        session: VendorSession(userId: 1, mobile: '', name: 'Demo', email: '', vendorId: 1, shopName: '', vendorName: '', isSubUser: false, isSalesman: salesman),
      );
  @override
  Stream<AuthState> get stream => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester, {bool salesman = true}) async {
    tester.view
      ..physicalSize = const Size(400, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await sl.reset();
    sl
      ..registerSingleton<ApiClient>(api)
      ..registerSingleton<AuthBloc>(_Auth(salesman));
    registerDocumentation(sl);
    await tester.pumpWidget(BlocProvider<AuthBloc>.value(
      value: sl<AuthBloc>(),
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: GoRouter(initialLocation: AppRoutes.documentation, routes: [
          GoRoute(path: AppRoutes.documentation, builder: (_, __) => const DocumentationPage()),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
  }

  setUp(() => api = _FakeApi());
  tearDown(() => sl.reset());

  testWidgets('shows what the server sends, and skips a block it does not know', (tester) async {
    await open(tester);
    expect(api.calls, ['/salesman/app/documentation']);
    for (final t in ['How this panel works', 'You are here', 'Placed', 'withdrawable', 'Way out', 'Way back', 'Paid early']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.text('Into your Wallet then'), findsOneWidget); // no stars left
    expect(find.text('From a later version'), findsNothing);

    // Only the first section starts open.
    expect(find.text('GST included'), findsNothing);
    await tester.tap(find.text('Charges'));
    await tester.pumpAndSettle();
    expect(find.text('LINE'), findsOneWidget);
    expect(find.text('Split out'), findsOneWidget);
  });

  testWidgets('the tabs change the sections', (tester) async {
    await open(tester);
    await tester.tap(find.text('Salesman panel'));
    await tester.pumpAndSettle();
    expect(find.text('Life of an order'), findsNothing);
    for (final t in ['With the owner', '1', 'Fill the form', '2', 'Submit.', 'Your shops']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('a shop asks with its own login', (tester) async {
    await open(tester, salesman: false);
    expect(api.calls, ['/vendor/app/documentation']);
    expect(find.text('Placed'), findsOneWidget);
  });

  testWidgets('offline offers a retry, and pulling down loads the new text', (tester) async {
    api.offline = true;
    await open(tester);
    api.offline = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('How this panel works'), findsOneWidget);

    api.title = 'Changed on the server';
    await tester.fling(find.text('How this panel works'), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Changed on the server'), findsOneWidget);

    // A failed refresh keeps the page.
    api.offline = true;
    await tester.fling(find.text('Changed on the server'), const Offset(0, 500), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Changed on the server'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
