import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/profile/profile_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrap(Widget child) => MaterialApp(
    theme: buildTheme(),
    home: Directionality(textDirection: TextDirection.rtl, child: child),
  );

  setUpAll(() async {
    await AppState.I.loadDemo();
  });

  setUp(() {
    final s = AppState.I;
    s.managerName = null;
    s.clubNicknameAr = null;
    s.clubNicknameEn = null;
  });

  Future<AppState> open(WidgetTester t) async {
    final s = AppState.I;
    t.view.physicalSize = const Size(1280, 900);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    await t.pumpWidget(wrap(const ProfileScreen()));
    await t.pump(const Duration(milliseconds: 300));
    return s;
  }

  testWidgets('the profile shows both names and lets the club be renamed',
      (t) async {
    final s = await open(t);
    expect(find.text('الأسماء'), findsOneWidget);
    expect(find.text('المدير'), findsOneWidget);

    await t.tap(find.text('اسم النادي'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byType(TextField), 'نسور المدينة');
    await t.tap(find.text('حفظ'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    // nothing is saved before the confirmation
    expect(s.clubTitle(true), s.club!.ar);
    await t.tap(find.text('تأكيد'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));

    expect(s.clubTitle(true), 'نسور المدينة');
    expect(find.text('نسور المدينة'), findsWidgets);
    // the real club is untouched
    expect(s.club!.ar, s.clubRealTitle(true));
  });

  testWidgets('the manager name is set from the same card', (t) async {
    final s = await open(t);
    await t.tap(find.text('اسم المدير'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byType(TextField), 'محمد حسن');
    await t.tap(find.text('حفظ'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('تأكيد'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(s.managerTitle(true), 'محمد حسن');
    expect(find.text('محمد حسن'), findsWidgets);
  });

  testWidgets('an empty or odd name is refused in the dialog itself', (t) async {
    final s = await open(t);
    final before = s.clubTitle(true);

    await t.tap(find.text('اسم النادي'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    await t.enterText(find.byType(TextField), '   ');
    await t.tap(find.text('حفظ'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('الاسم فاضي'), findsOneWidget);

    await t.enterText(find.byType(TextField), 'نسور #1');
    await t.tap(find.text('حفظ'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('حروف عربية أو إنجليزية وأرقام بس'), findsOneWidget);
    expect(s.clubTitle(true), before);

    await t.tap(find.text('إلغاء'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(s.clubTitle(true), before);
  });
}
