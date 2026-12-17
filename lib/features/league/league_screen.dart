import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../engine/engine.dart';
import '../../widgets/common.dart';
import '../extra/extra_screens.dart';
import '../extra/more_screens.dart';
import '../extra/numbers_screens.dart';
import '../extra/managers_screen.dart';

class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});
  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    GoldChip(label: S.t('موسم ${s.seasonLabel}', 'Season ${s.seasonLabel}')),
                    const Spacer(),
                  ],
                ),
              ),
              ScreenHeader(
                title: 'جدول الدوري',
                subtitle: '${s.clubs.length} نادي · ماتش واحد في اليوم',
                showBack: false,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: _seg(0, S.t('الجدول', 'Table'))),
                    const SizedBox(width: 8),
                    Expanded(child: _seg(1, S.t('الموسم', 'Season'))),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  children: _tab == 0 ? _tableTab() : _seasonTab(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _seg(int i, String label) {
    final active = _tab == i;
    return Material(
      color: active ? C.accent.withValues(alpha: 0.16) : C.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _tab = i),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? C.accent : C.line),
          ),
          child: Text(label,
              style: ts(
                  size: 16,
                  weight: active ? FontWeight.w700 : FontWeight.w400,
                  color: active ? C.accentSoft : C.muted)),
        ),
      ),
    );
  }

  List<Widget> _tableTab() {
    final s = AppState.I;
    final ar = s.arabic;
    final rows = s.table;
    final mine = s.club;
    return [
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.t('جدول الموسم', 'Season table'),
                style: ts(size: 20, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              S.t('الترتيب: النقاط، ثم فارق الأهداف، ثم الأهداف المسجلة، ثم المواجهة المباشرة.',
                  'Order: points, then goal difference, then goals scored, then head to head.'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.5),
            ),
            const SizedBox(height: 10),
            Text(
              S.t('مفاتيح الأعمدة: ن نقاط · ل لعب · ف فاز · ت تعادل · خ خسر · له أهداف له · عليه أهداف عليه · ± الفارق',
                  'Column keys: P points · Pl played · W won · D drawn · L lost · GF goals for · GA goals against · ± difference'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.5),
            ),
            const SizedBox(height: 6),
            Text(
              S.t('التقسيم: بعد 21 جولة أول 7 بيكوّنوا مجموعة البطولة، والباقي 14 مجموعة الهبوط. النقط بتتحمل، و4 أندية بتهبط.',
                  'Split: after 21 rounds the top 7 form the championship group and the other 14 the relegation group. Points carry over and four clubs are relegated.'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.5),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      CardBox(
        padding: const EdgeInsets.all(0),
        child: Stack(
          children: [
            Column(
              children: [
                _head(),
                const Divider(height: 1, color: C.line),
                for (var i = 0; i < rows.length; i++) ...[
                  if (s.splitDone && i == 0)
                    _groupHeader(
                        'مجموعة البطولة · ${s.champGroup.length} أندية',
                        'Championship group · ${s.champGroup.length} clubs'),
                  if (s.splitDone && i == AppState.championshipSize)
                    _groupHeader('مجموعة الهبوط · ${s.relGroup.length} نادي',
                        'Relegation group · ${s.relGroup.length} clubs'),
                  _row(rows[i], i + 1, rows[i].clubId == mine?.id, ar),
                ],
              ],
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 22,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [C.surface, C.surface.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _groupHeader(String ar, String en) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          color: C.accent.withValues(alpha: 0.10),
          border: Border(bottom: BorderSide(color: C.rowDivider)),
        ),
        child: Text(S.t(ar, en),
            style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft)),
      );

  Widget _row(LeagueRow r, int rank, bool isMine, bool ar) {
    final c = AppState.I.clubById(r.clubId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: isMine ? C.selected : null,
        border: Border(bottom: BorderSide(color: C.rowDivider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text('$rank', style: numStyle(size: 15, color: C.muted)),
          ),
          const SizedBox(width: 2),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 5),
            child: ClubBadge(club: c, size: 20),
          ),
          SizedBox(
            width: 80,
            child: Text(c?.name(ar) ?? '',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: ts(
                    size: 15,
                    height: 1.15,
                    weight: isMine ? FontWeight.w700 : FontWeight.w600)),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _c('${r.points}', w: 28, strong: true),
                _c('${r.played}', w: 26),
                _c('${r.won}', w: 26),
                _c('${r.drawn}', w: 26),
                _c('${r.lost}', w: 26),
                _c('${r.gf}', w: 28),
                _c('${r.ga}', w: 32),
                _c('${r.gd > 0 ? '+' : ''}${r.gd}', w: 30),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _c(String t, {double w = 36, bool strong = false}) => SizedBox(
        width: w,
        child: Text(t,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            style: numStyle(
                size: 15,
                color: strong ? C.accentSoft : C.cream,
                weight: strong ? FontWeight.w700 : FontWeight.w400)),
      );

  Widget _h(String t, double w) => SizedBox(
        width: w,
        child: Text(t,
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            style: numStyle(
                size: 15, weight: FontWeight.w600, color: C.muted)),
      );

  Widget _head() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Row(
        children: [
          const SizedBox(
              width: 20,
              child: Text('#',
                  style: TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: C.muted))),
          const SizedBox(width: 2),
          const SizedBox(width: 24),
          SizedBox(
            width: 80,
            child: Text(S.t('الفريق', 'Club'),
                style: ts(size: 15, weight: FontWeight.w700, color: C.muted)),
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _h(S.t('ن', 'P'), 28),
                _h(S.t('ل', 'Pl'), 26),
                _h(S.t('ف', 'W'), 26),
                _h(S.t('ت', 'D'), 26),
                _h(S.t('خ', 'L'), 26),
                _h(S.t('له', 'GF'), 28),
                _h(S.t('عليه', 'GA'), 32),
                _h(S.t('±', 'GD'), 30),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _seasonTab() {
    return [
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.t('موسم 2026/27', 'Season 2026/27'),
                style: ts(size: 20, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              S.t('21 نادي، دور واحد 21 جولة، وبعدها الموسم بيتقسم لمجموعتين.',
                  '21 clubs, a 21-round first phase, then the season splits into two groups.'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.5),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: _mini(S.t('المرحلة الأولى', 'First phase'), S.t('21 جولة · كل فريق يلعب مع كل فريق مرة ويرتاح جولة', '21 rounds · each club plays each once with one bye'))),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: _mini(S.t('مجموعة البطولة', 'Championship group'), S.t('7 أندية · 6 ماتش لكل فريق', '7 clubs · 6 matches each'))),
          const SizedBox(width: 10),
          Expanded(child: _mini(S.t('مجموعة الهبوط', 'Relegation group'), S.t('14 نادي · 13 ماتش لكل فريق', '14 clubs · 13 matches each'))),
        ],
      ),
      const SizedBox(height: 14),
      _nav(S.t('قيمة كل فريق', 'Squad value'), Icons.euro, () => const ClubValueScreen()),
      const SizedBox(height: 8),
      _nav(S.t('مؤشر التنافسية', 'Competitiveness'), Icons.speed, () => const CompetitivenessScreen()),
      const SizedBox(height: 8),
      _nav(S.t('حجم القوايم', 'Squad sizes'), Icons.groups_outlined, () => const SquadSizeScreen()),
      const SizedBox(height: 8),
      _nav(S.t('ملخص الموسم', 'Season summary'), Icons.emoji_events, () => const SeasonSummaryScreen()),
      const SizedBox(height: 8),
      _nav(S.t('ترتيب المجموعتين', 'Split standings'), Icons.call_split,
          () => const SplitStandingsScreen()),
      const SizedBox(height: 8),
      _nav(S.t('لاعيبة الموسم', 'Season managers'), Icons.groups_outlined,
          () => const ManagersScreen()),
      const SizedBox(height: 8),
      _nav(S.t('أرقام الموسم', 'Season numbers'), Icons.numbers,
          () => const SeasonNumbersScreen()),
    ];
  }

  Widget _nav(String t, IconData icon, VoidCallback tap) {
    return GestureDetector(
      onTap: tap,
      child: CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: C.accentSoft),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: ts(size: 16, weight: FontWeight.w600))),
            Icon(Icons.chevron_left, size: 20, color: C.muted),
          ],
        ),
      ),
    );
  }

  Widget _mini(String t, String s) {
    return CardBox(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t, style: ts(size: 17, weight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(s, style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.4)),
        ],
      ),
    );
  }
}
