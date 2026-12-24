@Tags(['shots'])
library;

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:egyptleague/core/theme.dart';
import 'package:egyptleague/data/app_state.dart';
import 'package:egyptleague/features/stats/league_tabs.dart';
import 'package:egyptleague/features/profile/profile_screen.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: buildTheme(),
  home: Directionality(textDirection: TextDirection.rtl, child: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final f in ['Almarai-400.ttf', 'Almarai-700.ttf']) {
      final loader = FontLoader(f.contains('700') ? 'Almarai-Bold' : 'Almarai')
        ..addFont(
          Future.value(
            ByteData.sublistView(File('assets/fonts/$f').readAsBytesSync()),
          ),
        );
      await loader.load();
    }
    final sdk = Platform.environment['FLUTTER_ROOT'];
    for (final path in [
      if (sdk != null)
        '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      'build/flutter_assets/fonts/MaterialIcons-Regular.otf',
    ]) {
      final f = File(path);
      if (f.existsSync()) {
        await (FontLoader('MaterialIcons')
              ..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync()))))
            .load();
        break;
      }
    }
    await AppState.I.loadDemo();
  });

  Widget numbersPage() => _wrap(Scaffold(
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          children: const [LeagueTabs(initialTab: 9)],
        ),
      ));

  for (final size in const [Size(1280, 900), Size(844, 390)]) {
    final tag = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('shot: numbers tab $tag', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(numbersPage());
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      await expectLater(find.byType(Scaffold),
          matchesGoldenFile('goldens/numbers_$tag.png'));
    });

    testWidgets('shot: profile names $tag', (t) async {
      final s = AppState.I;
      s.clubNicknameAr = 'نسور المدينة';
      s.managerName = 'محمد حسن';
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      await t.pumpWidget(_wrap(const ProfileScreen()));
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      await t.drag(find.byType(ListView).first, const Offset(0, -240));
      for (var i = 0; i < 6; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      await expectLater(find.byType(ProfileScreen),
          matchesGoldenFile('goldens/profile_names_$tag.png'));
    });
  }
}
