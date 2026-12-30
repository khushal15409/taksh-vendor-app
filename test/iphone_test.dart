import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taksh_vendor/core/utils/first_launch.dart';
import 'package:taksh_vendor/core/utils/secure_store.dart';
import 'package:taksh_vendor/core/widgets/tap_to_close_keyboard.dart';

class _FakeStore implements SecureStore {
  String? token = 'old';
  String? session = '{}';

  @override
  Future<void> clearToken() async => token = null;
  @override
  Future<void> clearSession() async => session = null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// What differs between iPhone and Android; Android must stay as it was.
void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iPhone: the first launch after installing forgets the old sign-in, later ones keep it', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = _FakeStore();
    await forgetSignInOfRemovedApp(prefs, store);
    expect([store.token, store.session], [null, null]);

    store.token = 'new';
    await forgetSignInOfRemovedApp(prefs, store);
    expect(store.token, 'new');
  });

  test('Android: an app update keeps the vendor signed in', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    final store = _FakeStore();
    await forgetSignInOfRemovedApp(await SharedPreferences.getInstance(), store);
    expect([store.token, store.session], ['old', '{}']);
  });

  testWidgets('a tap outside closes the keyboard on iPhone only, and buttons still work', (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      builder: (_, child) => TapToCloseKeyboard(child: child!),
      home: Scaffold(
        body: Column(children: [
          const TextField(keyboardType: TextInputType.number),
          TextButton(onPressed: () => taps++, child: const Text('Save')),
        ]),
      ),
    ));
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('Save'));
    expect(taps, 1);
    await tester.tapAt(const Offset(400, 500));
    await tester.pump();
    expect(tester.testTextInput.isVisible, defaultTargetPlatform == TargetPlatform.android);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}));
}
