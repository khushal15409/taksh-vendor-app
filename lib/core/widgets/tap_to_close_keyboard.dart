import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// iPhone only: its number keyboard has no "done" key and there is no back button, so a tap outside the
/// field closes the keyboard. Android stays as it is.
class TapToCloseKeyboard extends StatelessWidget {
  const TapToCloseKeyboard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) return child;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      excludeFromSemantics: true,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: child,
    );
  }
}
