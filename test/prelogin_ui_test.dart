import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/onboarding/club_pick_screen.dart';
import 'package:egyptleague/features/auth/login_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await AppState.I.loadDemo();
  });

  setUp(() {
    // No club chosen yet: the manager is still picking.
    AppState.I.club = null;
  });

  testWidgets('no side menu before a club is chosen', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.text('اختر ناديك'), findsOneWidget);
  });

  testWidgets('the login screen carries no side menu either', (t) async {
    t.view.physicalSize = const Size(844, 390);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const LoginScreen()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  testWidgets('the whole club page scrolls, title included', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(_wrap(const ClubPickScreen()));
    await t.pump(const Duration(milliseconds: 300));

    final title = find.text('اختر ناديك');
    expect(title, findsOneWidget);
    final top = t.getTopLeft(title).dy;

    await t.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await t.pump(const Duration(milliseconds: 300));

    // The header rode up with the clubs instead of staying pinned: either it
    // moved well above where it was, or it scrolled out of the list entirely.
    final after = find.text('اختر ناديك');
    final moved = after.evaluate().isEmpty ||
        t.getTopLeft(after).dy < top - 100;
    expect(moved, isTrue);
    expect(t.takeException(), isNull);
  });
}
