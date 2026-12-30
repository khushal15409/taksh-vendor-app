import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taksh_vendor/core/di/injector.dart';
import 'package:taksh_vendor/core/error/exceptions.dart';
import 'package:taksh_vendor/core/network/api_client.dart';
import 'package:taksh_vendor/core/theme/app_theme.dart';
import 'package:taksh_vendor/core/widgets/widgets.dart';
import 'package:taksh_vendor/features/auth/domain/entities/registration.dart';
import 'package:taksh_vendor/features/auth/presentation/widgets/business_check_form.dart';
import 'package:taksh_vendor/features/auth/presentation/widgets/upload_tile.dart';
import 'package:taksh_vendor/features/settings/di/settings_di.dart';
import 'package:taksh_vendor/features/settings/presentation/pages/settings_page.dart';

const _gstPlan = {
  'mode': 'gst',
  'fill': {'gst_number': '24ABCDE1234F1Z5', 'shop_name': 'Asha Stores'},
  'summary': {'GSTIN': '24ABCDE1234F1Z5', 'Business name': 'Asha Stores'},
};
const _eidPlan = {
  'mode': 'non_gst',
  'fill': {'pan_number': 'ABCDE1234F', 'pan_verified': '1', 'eid_number': 'EID000000000001', 'owner_pincode': '380001'},
  'summary': {'PAN': 'ABCDE1234F', 'Name as per PAN': 'Asha Patel', 'EID': 'EID000000000001'},
};

/// Stands in for the server: answers like /api/vendor/app/settings.
class _FakeApi implements ApiClient {
  bool offline = false;
  Map<String, Object?>? plan;
  String? gstNumber = '27AAPFS1234C1Z5';
  String? pan = 'AAPFS1234C';
  bool panVerified = false;
  Map<String, Object?>? gstFile = {'url': 'https://example.test/gst.pdf', 'verified': false};
  Map<String, Object?> panCheck = {'status': 'verified', 'message': 'PAN belongs to ASHA.', 'match': null};
  Map<String, String>? refuse;
  String? checkRefusal;
  final List<(String, Object?)> checks = [];
  final List<(String, Map<String, String>, List<String>)> saved = [];

  Response<dynamic> _ok(Object data, [String message = 'ok']) =>
      Response(requestOptions: RequestOptions(), data: {'success': true, 'message': message, 'data': data});

  @override
  Future<Response<dynamic>> get(String path, {Map<String, dynamic>? query, bool public = false}) async {
    if (offline) throw const NetworkException();
    expect(path, '/vendor/app/settings');
    return _ok({
      'supplier': {
        'vendor_name': 'Asha Traders Pvt Ltd',
        'owner_name': 'Asha Patel',
        'shop_name': 'Asha Stores',
        'email': 'asha@example.test',
        'mobile_number': '9800000001',
        'pincode': null,
        'address': '12 MG Road',
        'shop_address': 'Shop 4',
      },
      'gst': {'plan': plan, 'gst_number': gstNumber, 'gst_file': gstFile, 'non_gst_file': null},
      'pan': {'pan_number': pan, 'verified': panVerified, 'locked': plan?['mode'] == 'non_gst', 'pan_file': null},
    });
  }

  @override
  Future<Response<dynamic>> post(String path, {Object? data, bool public = false, Duration? timeout}) async {
    expect(public, isFalse);
    switch (path) {
      case '/vendor/app/settings/gst-check/gst' || '/vendor/app/settings/gst-check/non-gst':
        checks.add((path.split('/').last, data));
        if (checkRefusal != null) throw ValidationException(checkRefusal!, const {}, 422);
        return _ok({...path.endsWith('non-gst') ? _eidPlan : _gstPlan, 'token': 'tok-1'});
      case '/vendor/app/settings/pan/verify':
        checks.add(('pan', data));
        return _ok(panCheck);
    }
    final form = data! as FormData;
    final fields = Map.fromEntries(form.fields);
    saved.add((path.split('/').last, fields, [for (final f in form.files) f.key]));
    if (refuse != null) throw ValidationException(refuse!.values.first, refuse!, 422);
    if (path == '/vendor/app/settings/gst') {
      if (fields['gst_plan'] == 'tok-1') {
        plan = checks.last.$1 == 'gst' ? _gstPlan : _eidPlan;
        if (checks.last.$1 == 'non-gst') {
          pan = 'ABCDE1234F';
          panVerified = true;
        }
      }
      gstNumber = fields['gst_number'];
      return _ok(const [], 'GST details updated successfully.');
    }
    expect(path, '/vendor/app/settings/pan');
    pan = fields['pan_number'];
    panVerified = true;
    return _ok(const [], 'PAN details updated successfully.');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeApi api;
  final opened = <String>[];

  Future<void> openTab(WidgetTester tester, String tab) async {
    // The tabs scroll sideways.
    await tester.drag(find.byType(TkTabPills), Offset(tab == 'PAN Details' ? -300 : 300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(TkTabPills), matching: find.text(tab)));
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, {void Function(_FakeApi)? setUp, String? tab}) async {
    tester.view
      ..physicalSize = const Size(400, 1800)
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
    registerSettings(sl);
    final router = GoRouter(initialLocation: '/settings', routes: [
      GoRoute(path: '/settings', builder: (_, __) => const SettingsPage()),
    ]);
    await tester.pumpWidget(MaterialApp.router(theme: AppTheme.light, routerConfig: router));
    await tester.pumpAndSettle();
    if (tab != null) await openTab(tester, tab);
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  /// The field under [label].
  Finder field(String label) => find.descendant(
        of: find.ancestor(of: find.textContaining(label, findRichText: true), matching: find.byType(Column)).first,
        matching: find.byType(EditableText),
      );
  EditableText box(WidgetTester tester, String label) => tester.widget<EditableText>(field(label).first);

  testWidgets('supplier details are the real ones, and only shown', (tester) async {
    await open(tester);
    for (final t in ['Asha Traders Pvt Ltd', 'Asha Patel', 'Asha Stores', 'asha@example.test', '9800000001', '12 MG Road', 'Shop 4']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.textContaining('Save'), findsNothing);
    expect(tester.widgetList<EditableText>(find.byType(EditableText)).every((e) => e.readOnly), isTrue);
    expect(find.text('null'), findsNothing);
  });

  testWidgets('GST not checked: the number can be typed and saved', (tester) async {
    await open(tester, tab: 'GST Details');
    expect(find.text('GST not checked yet'), findsOneWidget);
    expect(find.text('Not verified'), findsOneWidget);
    expect(box(tester, 'Non-GST EID Number').readOnly, isTrue);
    expect(find.text('Pending Review'), findsOneWidget);
    await tapText(tester, 'View current certificate');
    expect(opened, ['https://example.test/gst.pdf']);
    await tester.enterText(find.widgetWithText(TextFormField, '27AAPFS1234C1Z5'), '24abcde1234f1z5');
    await tapText(tester, 'Save GST Details');
    expect(api.saved.single.$2, {'gst_number': '24ABCDE1234F1Z5', 'gst_plan': ''});
    expect(find.text('GST details updated successfully.'), findsOneWidget);
    expect(find.text('24ABCDE1234F1Z5'), findsOneWidget);
  });

  testWidgets('a passed GST check locks the number and is saved with the form', (tester) async {
    await open(tester, tab: 'GST Details');
    await tapText(tester, 'Run the check');
    expect(find.text('Do you have a GST number?'), findsOneWidget);
    expect(find.text('Save GST Details'), findsNothing);
    expect(find.text('27AAPFS1234C1Z5'), findsOneWidget); // starts from the number on file
    await tapText(tester, 'Verify GSTIN');
    expect(api.checks.single.$1, 'gst');
    expect(api.checks.single.$2, {'gstin': '27AAPFS1234C1Z5'});
    expect(find.text('GST verified'), findsOneWidget);
    expect(find.text('Not verified'), findsOneWidget); // not saved yet
    expect(box(tester, 'GST Number').readOnly, isTrue);
    expect(find.text('Non-GST EID Number', findRichText: true), findsNothing);
    await tapText(tester, 'Save GST Details');
    expect(api.saved.single.$2, {'gst_number': '24ABCDE1234F1Z5', 'gst_plan': 'tok-1'});
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('selling without GST: checked, saved, and the PAN gets locked', (tester) async {
    await open(tester, tab: 'GST Details');
    await tapText(tester, 'Run the check');
    await tapText(tester, 'No, I do not have GST');
    await tapText(tester, 'Verify PAN');
    expect(api.checks, isEmpty); // the address is missing
    for (final (label, v) in [
      ('PAN number', 'abcde1234f'),
      ('Pincode', '380001'),
      ('District', 'Ahmedabad'),
      ('City', 'Ahmedabad'),
      ('Room / floor / building', '4'),
      ('Street / locality / landmark', 'MG Road'),
      ('EID number', 'eid000000000001'),
    ]) {
      final f = find.byWidgetPredicate((w) => w is Column && w.children.first is Text && (w.children.first as Text).textSpan?.toPlainText().startsWith(label) == true);
      await tester.enterText(find.descendant(of: f.last, matching: find.byType(TextFormField)), v);
    }
    await tapText(tester, 'Choose a state');
    await tapText(tester, 'Andhra Pradesh');
    await tapText(tester, 'Verify PAN');
    expect(api.checks.single.$2, {
      'pan': 'ABCDE1234F', 'name': 'Asha Patel', 'email': 'asha@example.test', 'state': 'Andhra Pradesh', 'pincode': '380001',
      'district': 'Ahmedabad', 'city': 'Ahmedabad', 'building': '4', 'street': 'MG Road', 'eid': 'EID000000000001',
    });
    expect(find.text('EID Certificate', findRichText: true), findsOneWidget);
    expect(find.text('GST Certificate', findRichText: true), findsNothing);
    // The paper goes along under the server's name for it.
    final file = File('${Directory.systemTemp.createTempSync().path}/eid.pdf')..writeAsStringSync('x');
    addTearDown(() => file.parent.deleteSync(recursive: true));
    final state = tester.state<FormFieldState<List<PickedDoc>>>(find.byType(UploadTile));
    (state.widget.builder(state) as dynamic).onPicked([PickedDoc(path: file.path, name: 'eid.pdf', sizeBytes: 1)]);
    await tester.pumpAndSettle();
    expect(find.text('eid.pdf'), findsOneWidget);
    await tester.ensureVisible(find.text('Save GST Details'));
    await tester.runAsync(() async {
      await tester.tap(find.text('Save GST Details'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(api.saved.single.$2, {'gst_number': '', 'gst_plan': 'tok-1'});
    expect(api.saved.single.$3, ['non_gst_file']);

    await openTab(tester, 'PAN Details');
    expect(find.text('ABCDE1234F'), findsOneWidget);
    expect(box(tester, 'PAN Number').readOnly, isTrue);
    expect(find.textContaining('Locked by your non-GST check'), findsOneWidget);
    expect(find.text('Verified earlier.'), findsOneWidget);
  });

  testWidgets('a refused check is shown; keeping goes back to what is on file', (tester) async {
    await open(tester, tab: 'GST Details', setUp: (a) => a
      ..plan = _gstPlan
      ..checkRefusal = 'This GSTIN is cancelled.');
    expect(find.text('GST verified'), findsOneWidget);
    await tapText(tester, 'Change');
    await tapText(tester, 'Verify GSTIN');
    expect(find.text('This GSTIN is cancelled.'), findsOneWidget);
    await tapText(tester, 'Keep the checked details');
    expect(find.text('GST verified'), findsOneWidget);
    expect(find.text('This GSTIN is cancelled.'), findsNothing);
  });

  testWidgets('dropping a check brings the number on file back', (tester) async {
    await open(tester, tab: 'GST Details');
    await tapText(tester, 'Run the check');
    await tapText(tester, 'Verify GSTIN');
    await tapText(tester, 'Change');
    await tapText(tester, 'Skip for now and fill in by hand');
    expect(find.text('27AAPFS1234C1Z5'), findsOneWidget);
    expect(box(tester, 'GST Number').readOnly, isFalse);
  });

  testWidgets("the server's refusal of a save is shown and the check kept", (tester) async {
    await open(tester, tab: 'GST Details', setUp: (a) => a.refuse = {'gst_file': 'Upload the GST certificate.'});
    await tapText(tester, 'Run the check');
    await tapText(tester, 'Verify GSTIN');
    await tapText(tester, 'Save GST Details');
    expect(find.text('Upload the GST certificate.'), findsWidgets);
    expect(find.text('GST verified'), findsOneWidget);
  });

  testWidgets('PAN: checked, edited, checked again and saved', (tester) async {
    await open(tester, tab: 'PAN Details');
    await tapText(tester, 'Verify PAN');
    expect(api.checks.single.$2, {'pan': 'AAPFS1234C'});
    expect(find.text('PAN belongs to ASHA.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'AAPFS1234C'), 'abc');
    await tester.pump();
    expect(find.textContaining('verify again'), findsOneWidget);
    await tapText(tester, 'Save PAN Details');
    expect(api.saved, isEmpty);
    await tester.enterText(find.widgetWithText(TextFormField, 'ABC'), 'abcde1234f');
    await tapText(tester, 'Verify PAN');
    await tapText(tester, 'Save PAN Details');
    expect(api.saved.single.$2, {'pan_number': 'ABCDE1234F'});
    expect(find.text('Verified earlier.'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('what is typed survives a look at another tab', (tester) async {
    await open(tester, tab: 'PAN Details');
    await tester.enterText(find.widgetWithText(TextFormField, 'AAPFS1234C'), 'ABCDE');
    await openTab(tester, 'GST Details');
    await openTab(tester, 'PAN Details');
    expect(find.text('ABCDE'), findsOneWidget);
  });

  testWidgets('offline offers a retry', (tester) async {
    await open(tester, setUp: (a) => a.offline = true);
    expect(find.text('No internet connection'), findsOneWidget);
    api.offline = false;
    await tapText(tester, 'Try again');
    expect(find.text('Asha Traders Pvt Ltd'), findsOneWidget);
  });

  testWidgets('the shared check form keeps what was typed while a check is passed', (tester) async {
    Widget form(Widget? passed) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: BusinessCheckForm(checking: false, onGst: (_) {}, onNonGst: (_) {}, passed: passed),
            ),
          ),
        );
    await tester.pumpWidget(form(null));
    expect(find.textContaining('step 2'), findsOneWidget); // the registration's wording
    await tester.enterText(find.byType(TextFormField), '24ABCDE1234F1Z5');
    await tester.pumpWidget(form(const Text('passed')));
    expect(find.byType(TextFormField), findsNothing);
    await tester.pumpWidget(form(null));
    expect(tester.widget<EditableText>(find.byType(EditableText)).controller.text, '24ABCDE1234F1Z5');
  });
}
