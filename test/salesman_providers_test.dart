import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/widgets/widgets.dart';
import 'package:taksh_vendor/features/auth/domain/entities/registration.dart';
import 'package:taksh_vendor/features/salesman/data/provider_repository.dart';
import 'package:taksh_vendor/features/salesman/di/salesman_di.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/provider_form_page.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/provider_page.dart';
import 'package:taksh_vendor/features/salesman/presentation/pages/providers_page.dart';

/// Stands in for the server: answers like /api/salesman/app/service-providers.
class _FakeApi implements ApiClient {
  static const base = '/salesman/app/service-providers';
  bool offline = false;
  int perPage = 10;
  Map<String, String>? refuse; // the next save is refused with these
  final List<Map<String, dynamic>> lists = []; // queries of the list
  final List<String> calls = []; // everything but the list
  Map<String, String> saved = {}; // fields of the last save
  Map<String, String> savedFiles = {};
  Object? checked; // body of the last bank check
  List<Map<String, Object?>> providers = [
    one(3, 'Karan Patel'),
    one(2, 'Mohan Lal', verification: 'verified'),
    one(1, 'Zed', active: false, verification: 'rejected'),
  ];

  static Map<String, Object?> one(int id, String name, {bool active = true, String verification = 'pending'}) => {
        'id': id, 'name': name, 'business_name': null, 'mobile': '911111111$id', 'image': null, 'pincode': '38001$id',
        'verification': verification, 'is_active': active, 'created_on': '0$id Dec 2026',
        'services_label': 'Electrician', 'areas_label': ['Electrician: 380015, 380052 +1 more'],
      };

  Response<dynamic> _ok(Object? data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    if (path == base) {
      lists.add(query!);
      final page = query['page'] as int;
      final found = [
        for (final p in providers)
          if ('${p['name']}'.toLowerCase().contains('${query['search'] ?? ''}'.toLowerCase()) &&
              (query['verification'] ?? p['verification']) == p['verification'] &&
              (query['status'] ?? (p['is_active'] == true ? 'active' : 'inactive')) == (p['is_active'] == true ? 'active' : 'inactive'))
            p,
      ];
      return _ok({
        'providers': found.skip((page - 1) * perPage).take(perPage).toList(),
        'pagination': {'page': page, 'last_page': (found.length / perPage).ceil().clamp(1, 99), 'total': found.length},
      });
    }
    calls.add('GET $path ${query ?? ''}'.trim());
    if (path == '$base/options') {
      return _ok({
        'services': [{'id': 1, 'name': 'Electrician'}, {'id': 2, 'name': 'Plumber'}],
        'filter_services': [{'id': 3, 'name': 'Cleaning'}, {'id': 1, 'name': 'Electrician'}, {'id': 2, 'name': 'Plumber'}],
        'states': [{'id': 1, 'name': 'Gujarat'}, {'id': 2, 'name': 'Bihar'}],
      });
    }
    if (path == '$base/cities') {
      return _ok({
        'cities': query!['state_id'] == 1
            ? [{'id': 1, 'name': 'Surat'}, for (var i = 10; i < 30; i++) {'id': i, 'name': 'Town $i'}]
            : [{'id': 3, 'name': 'Patna'}],
      });
    }
    if (path.endsWith('/file-link')) throw const BadRequestException('This file is not available.', 404);
    final p = providers.where((x) => path == '$base/${x['id']}').firstOrNull;
    if (p == null) throw const BadRequestException('This service provider is not on your list.', 404);
    return _ok({
      'provider': {
        ...p,
        'email': 'k@b.in', 'bio': null, 'address': 'Ring road', 'state_id': 1, 'state': 'Gujarat', 'city_id': 1, 'city': 'Surat',
        'rejection_reason': p['verification'] == 'rejected' ? 'Blurred PAN' : null,
        'created_at': '01 Dec 2026, 10:00 AM', 'updated_at': '02 Dec 2026, 10:00 AM',
        'services': [
          {'id': 1, 'name': 'Electrician', 'is_active': true, 'assignable': true},
          {'id': 3, 'name': 'Cleaning', 'is_active': false, 'assignable': false},
        ],
        'areas': [
          {'service_id': 1, 'service': 'Electrician', 'pincodes': ['380015', '380052']},
          {'service_id': 3, 'service': 'Cleaning', 'pincodes': ['380001']},
        ],
        'documents': [
          {'id': 7, 'type': 'aadhaar', 'label': 'Aadhaar Card', 'status': 'approved', 'number': 'XXXX XXXX 1234', 'has_file': true, 'reason': null},
          {'id': 8, 'type': 'pan', 'label': 'PAN Card', 'status': 'rejected', 'number': 'XXXXX1234X', 'has_file': true, 'reason': 'Too dark'},
          for (final (t, l) in [('address_proof', 'Address Proof'), ('photo', 'Photo'), ('other', 'Other Document')])
            {'id': null, 'type': t, 'label': l, 'status': null, 'number': null, 'has_file': false, 'reason': null},
        ],
        'bank': {'account_holder': 'Karan', 'bank_name': 'HDFC', 'account_number': 'XXXX XXXX 9012', 'ifsc': 'HDFC0001234', 'has_proof': true, 'is_verified': false},
      },
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    calls.add('POST $path');
    if (path == '$base/verify/bank') {
      checked = data;
      return Response(requestOptions: RequestOptions(), data: {'status': 'verified', 'message': 'KARAN PATEL', 'match': 100});
    }
    if (path.endsWith('/status')) {
      final id = int.parse(path.split('/')[4]);
      providers = [for (final p in providers) p['id'] == id ? {...p, 'is_active': (data as Map)['status'] == 'active'} : p];
      return _ok({'is_active': true}, 'Provider status updated.');
    }
    final form = data as FormData;
    saved = {for (final f in form.fields) f.key: f.value};
    savedFiles = {for (final f in form.files) f.key: f.value.filename ?? ''};
    final refused = refuse;
    refuse = null;
    if (refused != null) throw ValidationException('x', refused, 422);
    if (path != base) return _ok({'id': int.parse(path.split('/').last)}, 'Service provider updated.');
    providers = [one(9, saved['name']!), ...providers];
    return _ok({'id': 9}, 'Service provider added. Admin will verify the KYC.');
  }

  @override
  Future<Response<dynamic>> delete(String path) async {
    calls.add('DELETE $path');
    if (path.endsWith('/2')) {
      throw const BadRequestException('This provider cannot be deleted because it is already in use. Deactivate it instead.', 400);
    }
    providers = [for (final p in providers) if (!path.endsWith('/${p['id']}')) p];
    return _ok([], 'Service provider deleted.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;
  const root = '/salesman/service-providers';

  Future<void> open(WidgetTester tester, String at, {void Function(_FakeApi)? setUp, double width = 440}) async {
    tester.view
      ..physicalSize = Size(width, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi();
    setUp?.call(api);
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerSalesman(sl);
    // The same paths, in the same order, as in the app's router.
    final router = GoRouter(initialLocation: at, routes: [
      GoRoute(path: root, builder: (_, __) => const ProvidersPage()),
      GoRoute(path: '$root/add', builder: (_, __) => const ProviderFormPage()),
      GoRoute(path: '$root/:id', builder: (_, s) => ProviderPage(providerId: s.pathParameters['id']!)),
      GoRoute(path: '$root/:id/edit', builder: (_, s) => ProviderFormPage(providerId: s.pathParameters['id'])),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder what) async {
    await tester.ensureVisible(what);
    await tester.pumpAndSettle();
    await tester.tap(what);
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.descendant(
      of: find.ancestor(of: find.textContaining(label, findRichText: true), matching: find.byType(Column)).first,
      matching: find.byType(TextFormField));

  Future<void> type(WidgetTester tester, String label, String text) async {
    await tester.enterText(field(label).first, text);
    await tester.pumpAndSettle();
  }

  testWidgets('list: search, filters, clear, narrow phone', (tester) async {
    await open(tester, root, width: 340);
    expect(tester.takeException(), isNull);
    expect(find.text('Providers you added (3). Admin verifies their KYC'), findsOneWidget);
    expect(find.textContaining('380015, 380052 +1 more', findRichText: true), findsNWidgets(3));

    await tester.enterText(find.byType(TextField), 'moh');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit'), findsOneWidget);
    expect(api.lists.last, {'search': 'moh', 'page': 1});

    await tap(tester, find.byTooltip('Filter'));
    await tap(tester, find.text('Cleaning'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Rejected'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Inactive'));
    await tap(tester, find.text('Show'));
    expect(api.lists.last, {'search': 'moh', 'service': 3, 'verification': 'rejected', 'status': 'inactive', 'page': 1});
    expect(find.text('No matching service providers found'), findsOneWidget);
    await tap(tester, find.text('Clear search and filters'));
    expect(api.lists.last, {'page': 1});
    expect(find.byTooltip('Edit'), findsNWidgets(3));
  });

  testWidgets('list: more pages, and none at all', (tester) async {
    await open(tester, root, setUp: (a) => a.perPage = 2);
    expect(find.byTooltip('Edit'), findsNWidgets(2));
    await tap(tester, find.text('Load more'));
    expect(find.byTooltip('Edit'), findsNWidgets(3));
    expect(find.text('Load more'), findsNothing);

    await open(tester, root, setUp: (a) => a.providers = []);
    expect(find.text('You have not added any service providers yet'), findsOneWidget);
    await tap(tester, find.text('Add Service Provider'));
    expect(find.text('Basic Information'), findsNWidgets(2));
  });

  testWidgets('list: switch and delete ask first', (tester) async {
    await open(tester, root);
    await tap(tester, find.byType(TkToggle).first);
    expect(find.text('Deactivate "Karan Patel"?'), findsOneWidget);
    await tap(tester, find.text('Cancel'));
    expect(api.calls.where((c) => c.startsWith('POST')), isEmpty);
    await tap(tester, find.byType(TkToggle).first);
    await tap(tester, find.text('Deactivate'));
    expect(find.text('Provider status updated.'), findsOneWidget);
    expect(tester.widget<TkToggle>(find.byType(TkToggle).first).value, isFalse);

    await tap(tester, find.byTooltip('Delete').first);
    expect(find.text('Delete "Karan Patel"?'), findsOneWidget);
    await tap(tester, find.text('Delete'));
    expect(find.text('Karan Patel'), findsNothing);
    await tap(tester, find.byTooltip('Delete').first);
    await tap(tester, find.text('Delete'));
    expect(find.textContaining('already in use'), findsOneWidget);
    expect(find.text('Mohan Lal'), findsOneWidget);
  });

  testWidgets('details', (tester) async {
    await open(tester, '$root/1', width: 340);
    expect(tester.takeException(), isNull);
    for (final text in [
      'Provider ID #1', 'Verification: Rejected', 'Admin rejected this provider: Blurred PAN', 'Cleaning (inactive)', '380052',
      'XXXX XXXX 9012', 'Not verified', 'XXXX XXXX 1234', 'Reason: Too dark', '02 Dec 2026, 10:00 AM',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.text('Not uploaded'), findsNWidgets(3));
    expect(find.text('View Document'), findsNWidgets(3)); // two papers and the bank proof

    await tap(tester, find.text('View Document').first);
    expect(api.calls.last, 'GET ${_FakeApi.base}/1/file-link {document: bank}');
    expect(find.text('This file is not available.'), findsOneWidget);
    await tap(tester, find.text('View Document').last);
    expect(api.calls.last, 'GET ${_FakeApi.base}/1/file-link {document: 8}');
  });

  testWidgets('adding: every step is checked, then saved and shown', (tester) async {
    await open(tester, root);
    await tap(tester, find.text('Add'));
    await tap(tester, find.text('Next'));
    for (final text in ['Provider name is required.', 'Mobile number is required.', 'Pincode is required.', 'Address is required.', 'Please select a city.']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await type(tester, 'Provider Name', 'Nita');
    await type(tester, 'Mobile', '9222222222');
    await type(tester, 'Pincode', '395003');
    await type(tester, 'Address', 'Home');
    // The first state is chosen already; another one empties the city.
    await tap(tester, find.text('Select city'));
    await tester.enterText(find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)), 'sur');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Surat'));
    await tap(tester, find.text('Gujarat'));
    await tap(tester, find.text('Bihar'));
    expect(find.text('Surat'), findsNothing);
    await tap(tester, find.text('Select city'));
    await tap(tester, find.text('Patna'));
    await tap(tester, find.text('Next'));

    await tap(tester, find.text('Next'));
    expect(find.text('Select at least one service.'), findsOneWidget);
    await tap(tester, find.text('Plumber'));
    final pins = find.widgetWithText(TextFormField, 'Pincode');
    await tester.enterText(pins.first, '3800');
    await tap(tester, find.text('Next'));
    expect(find.text('Select a service for this pincode.'), findsOneWidget);
    expect(find.text('Enter a valid 6-digit pincode.'), findsOneWidget);
    await tester.enterText(pins.first, '380015');
    await tap(tester, find.text('Select service'));
    await tap(tester, find.descendant(of: find.byType(BottomSheet), matching: find.text('Plumber')));
    await tap(tester, find.text('Add more'));
    await tester.enterText(pins.at(1), '380015');
    await tap(tester, find.text('Select service').last);
    await tap(tester, find.descendant(of: find.byType(BottomSheet), matching: find.text('Plumber')));
    await tap(tester, find.text('Next'));
    expect(find.text('This pincode is already added for this service.'), findsNWidgets(2));
    await tap(tester, find.byTooltip('Remove').last);
    await tap(tester, find.text('Next'));

    await type(tester, 'Aadhaar Number', '1234');
    await tap(tester, find.text('Next'));
    expect(find.text('Aadhaar number must be exactly 12 digits.'), findsOneWidget);
    await type(tester, 'Aadhaar Number', '1234 1234 1234');
    await tap(tester, find.text('Next'));

    await type(tester, 'Account Holder', 'Nita');
    await tap(tester, find.text('Next'));
    expect(find.text('This field is required when adding bank details.'), findsNWidgets(3));
    await type(tester, 'Bank Name', 'HDFC');
    await type(tester, 'Account Number', '123456789012');
    await type(tester, 'IFSC Code', 'hdfc0001234');
    await tap(tester, find.text('Verify this account'));
    expect(find.text('KARAN PATEL'), findsOneWidget);
    expect(api.checked, {'account': '123456789012', 'ifsc': 'HDFC0001234', 'name': 'Nita'});
    await type(tester, 'IFSC Code', 'HDFC0001235');
    expect(find.text('Details changed — verify again.'), findsOneWidget);
    await tap(tester, find.text('Next'));

    // Done steps can be opened again from the top.
    await tap(tester, find.text('KYC').first);
    expect(find.text('Aadhaar Number'), findsOneWidget);
    expect(find.text('Previous'), findsOneWidget);
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Next'));
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('Submit'));

    expect(api.saved, {
      'name': 'Nita', 'mobile': '9222222222', 'email': '', 'pincode': '395003', 'address': 'Home', 'aadhaar_number': '123412341234', 'pan_number': '',
      'bank_account_holder': 'Nita', 'bank_name': 'HDFC', 'bank_account_number': '123456789012', 'bank_ifsc': 'HDFC0001235',
      'state_id': '2', 'city_id': '3', 'status': 'active', 'services[0]': '2', 'areas[0][service_id]': '2', 'areas[0][pincode]': '380015',
    });
    expect(find.text('Service provider added. Admin will verify the KYC.'), findsOneWidget);
    expect(find.text('Provider ID #9'), findsOneWidget);
    await tap(tester, find.byTooltip('Back'));
    expect(find.text('Providers you added (4). Admin verifies their KYC'), findsOneWidget);
  });

  testWidgets('editing: filled in, refused by the server, then saved', (tester) async {
    await open(tester, '$root/3');
    await tap(tester, find.text('Edit'));
    expect(find.text('Edit Service Provider'), findsOneWidget);
    expect(find.text('Karan Patel'), findsWidgets);
    expect(find.text('Surat'), findsWidgets);

    api.refuse = {'mobile': 'The mobile has already been taken.', 'areas_1_pincode': 'Pincode not found in the pincode master, or it is inactive.'};
    await tap(tester, find.text('Next'));
    expect(find.text('Also assigned (no longer assignable, kept as is): Cleaning'), findsOneWidget);
    expect(find.text('380001'), findsNothing); // an area of the service that is kept as is
    await tap(tester, find.text('Next'));
    expect(find.text('XXXX XXXX 1234'), findsOneWidget);
    expect(find.text('View'), findsNWidgets(2));
    await tap(tester, find.text('Next'));
    expect(find.text('XXXX XXXX 9012'), findsOneWidget);
    await tap(tester, find.text('Next'));
    await tap(tester, find.byType(TkToggle));
    await tap(tester, find.text('Submit'));

    // Back on the first step with a mistake, each text under its own field.
    expect(find.text('2 fields need your attention.'), findsOneWidget);
    expect(find.text('The mobile has already been taken.'), findsOneWidget);
    await type(tester, 'Mobile', '9333333333');
    await tap(tester, find.text('Next'));
    expect(find.text('Pincode not found in the pincode master, or it is inactive.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, '380052'), '380001');
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Next'));
    await tap(tester, find.text('Submit'));
    expect(api.calls.where((c) => c == 'POST ${_FakeApi.base}/3'), hasLength(2));
    expect([api.saved['mobile'], api.saved['status'], api.saved['areas[0][pincode]'], api.saved['areas[1][pincode]'], api.saved['bank_account_number']],
        ['9333333333', 'inactive', '380015', '380001', '']);
    expect(find.text('Service provider updated.'), findsOneWidget);
    expect(find.text('Provider ID #3'), findsOneWidget);
  });

  testWidgets('unticking a service frees its pincodes', (tester) async {
    await open(tester, '$root/3/edit');
    await tap(tester, find.text('Next'));
    await tap(tester, find.widgetWithText(FilterChip, 'Electrician'));
    await tap(tester, find.widgetWithText(FilterChip, 'Plumber'));
    await tap(tester, find.text('Next'));
    expect(find.text('Select a service for this pincode.'), findsNWidgets(2));
  });

  test('a file goes with its field', () async {
    final file = File('${Directory.systemTemp.createTempSync('sp').path}/a.jpg')..writeAsStringSync('x');
    addTearDown(() => file.parent.deleteSync(recursive: true));
    final api = _FakeApi();
    final r = await ProviderRepository(api).save(null, fields: {'name': 'N'}, files: {'pan_file': PickedDoc(path: file.path, name: 'a.jpg', sizeBytes: 1)});
    expect(r.getOrElse(() => (0, '')).$1, 9);
    expect(api.savedFiles, {'pan_file': 'a.jpg'});
  });

  testWidgets('offline offers a retry', (tester) async {
    for (final (at, text) in [(root, 'Zed'), ('$root/3', 'Provider ID #3'), ('$root/3/edit', 'Next')]) {
      await open(tester, at, setUp: (a) => a.offline = true);
      api.offline = false;
      await tap(tester, find.text('Try again'));
      expect(find.text(text), findsOneWidget, reason: at);
    }
  });
}
