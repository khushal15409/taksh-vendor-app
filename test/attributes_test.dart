import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/features/attributes/di/attributes_di.dart';
import 'package:taksh_vendor/features/attributes/presentation/pages/attribute_form_page.dart';
import 'package:taksh_vendor/features/attributes/presentation/pages/attributes_page.dart';

/// Stands in for the server: records every call and answers in the API's envelope.
class _FakeApi implements ApiClient {
  final List<String> calls = [];
  Object? sent;
  AppException? failSave;

  static const _categories = [
    {'id': 1, 'name': 'Fashion', 'parent_id': null},
    {'id': 2, 'name': 'Shirts', 'parent_id': 1},
  ];

  Response<dynamic> _ok(Object data, [String message = 'ok']) => Response(
        requestOptions: RequestOptions(),
        data: {'success': true, 'message': message, 'data': data},
      );

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    calls.add('GET $path ${query ?? ''}'.trim());
    if (path.endsWith('/options')) return _ok({'categories': _categories});
    if (path.endsWith('/7')) {
      return _ok({
        'categories': _categories,
        'attribute': {
          'id': 7,
          'name': 'Size',
          'category_ids': [1],
          'values': [
            {'id': 70, 'value': 'M', 'locked': true, 'category_ids': [2]},
            {'id': 71, 'value': 'S', 'locked': false, 'category_ids': <int>[]},
          ],
        },
      });
    }
    final none = query?['search'] == 'zzz';
    return _ok({
      'attributes': none
          ? <dynamic>[]
          : [
              {'id': 7, 'name': 'Size', 'values_count': 10, 'values': ['L', 'M', 'S', 'XL', '6', '7', '8', '9'], 'categories': ['Fashion']},
              {'id': 8, 'name': 'Colour', 'values_count': 0, 'values': <String>[], 'categories': <String>[]},
            ],
      'pagination': {'current_page': 1, 'last_page': 1, 'per_page': 15, 'total': none ? 0 : 2},
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    calls.add('POST $path');
    sent = data;
    if (failSave != null) throw failSave!;
    return _ok({'id': 9}, 'Attribute added.');
  }

  @override
  Future<Response<dynamic>> put(String path, {Object? data, Duration? timeout}) async {
    calls.add('PUT $path');
    sent = data;
    return _ok({'id': 7}, 'Attribute updated.');
  }

  @override
  Future<Response<dynamic>> delete(String path) async {
    calls.add('DELETE $path');
    throw const BadRequestException('This attribute is used by products, so it cannot be deleted.', 422);
  }
}

void main() {
  late _FakeApi api;

  Future<void> open(WidgetTester tester) async {
    tester.view
      // Wide, because the test font is about twice as wide as the real one.
      ..physicalSize = const Size(600, 1400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    api = _FakeApi();
    await sl.reset();
    sl.registerSingleton<ApiClient>(api);
    registerAttributes(sl);
    final router = GoRouter(initialLocation: '/attributes', routes: [
      GoRoute(path: '/attributes', builder: (_, __) => const AttributesPage()),
      GoRoute(path: '/attributes/add', builder: (_, __) => const AttributeFormPage()),
      GoRoute(path: '/attributes/:id/edit', builder: (_, s) => AttributeFormPage(attributeId: s.pathParameters['id'])),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('lists what the server sent and searches there', (tester) async {
    await open(tester);
    for (final t in ['2 attributes', 'Size', '+2 more', 'Fashion', 'Colour', 'No values', 'All categories']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(api.calls.last, contains('search: zzz'));
    expect(find.text('No attribute matches "zzz". Try another name.'), findsOneWidget);
  });

  testWidgets('a refused delete says why and keeps the row', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(api.calls.last, 'DELETE /vendor/app/attributes/7');
    expect(find.text('This attribute is used by products, so it cannot be deleted.'), findsOneWidget);
    expect(find.text('Size'), findsOneWidget);
  });

  testWidgets('adds an attribute limited to a searched category', (tester) async {
    await open(tester);
    await tester.tap(find.text('Add attribute'));
    await tester.pumpAndSettle();

    // Nothing is sent without a name.
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add attribute'));
    await tester.pumpAndSettle();
    expect(find.text('Attribute name is required.'), findsWidgets);
    expect(api.sent, isNull);

    await tester.enterText(find.byType(TextField).at(0), ' Fit ');
    await tester.enterText(find.byType(TextField).at(1), 'Slim');
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search and pick categories'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Search categories'), 'shir');
    await tester.pumpAndSettle();
    expect(find.text('in Fashion'), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Shirts'), findsOneWidget);

    // A refused name is shown at the field.
    await tester.pump(const Duration(seconds: 5));
    api.failSave = const ValidationException('This attribute already exists.', {'name': 'This attribute already exists.'}, 422);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add attribute'));
    await tester.pumpAndSettle();
    expect(find.text('This attribute already exists.'), findsNWidgets(2));

    api.failSave = null;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Add attribute'));
    await tester.pumpAndSettle();
    expect(api.sent, {'name': 'Fit', 'limit_to_categories': true, 'categories': [2], 'values': ['Slim']});
    // Back on the list, which was loaded again.
    expect(find.text('2 attributes'), findsOneWidget);
    expect(api.calls.last, startsWith('GET /vendor/app/attributes '));
  });

  testWidgets('edits values: rename, remove, add; a used value stays', (tester) async {
    await open(tester);
    await tester.tap(find.text('Size'));
    await tester.pumpAndSettle();
    expect(find.text('Used by products, cannot be removed'), findsOneWidget);
    expect(find.text('Categories: Shirts'), findsOneWidget);
    expect(tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.close).first).onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextField, 'M'), 'Medium');
    await tester.tap(find.widgetWithIcon(IconButton, Icons.close).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add value'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'L');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('PUT /vendor/app/attributes/7'));
    expect(api.sent, {
      'name': 'Size',
      'limit_to_categories': true,
      'categories': [1],
      'existing_values': {'70': 'Medium'},
      'value_categories': {'70': [2]},
      'remove_values': [71],
      'new_values': ['L'],
    });
  });
}
