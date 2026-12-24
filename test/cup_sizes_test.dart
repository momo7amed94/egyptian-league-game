import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/extra/cup_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppState.I.loadDemo();
  });

  Widget wrap(Widget child) => MaterialApp(
    theme: buildTheme(),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );

  for (final size in const [
    Size(1280, 900),
    Size(900, 300),
    Size(844, 390),
  ]) {
    testWidgets('the cup fits at ${size.width.toInt()}x${size.height.toInt()}',
        (t) async {
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(wrap(const CupScreen()));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
    });
  }
}
