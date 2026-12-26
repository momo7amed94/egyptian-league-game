import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import 'package:egypt_engine/engine.dart';
import '../../widgets/common.dart';
import '../extra/extra_screens.dart';
import '../extra/more_screens.dart';
import '../extra/numbers_screens.dart';
import '../extra/managers_screen.dart';
import '../extra/scouting_screen.dart';
import 'club_page_screen.dart';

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
          child: ListView(
            padding: EdgeInsets.zero,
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
                title: S.t('جدول الدوري', 'League table'),
                subtitle: S.t('${s.clubs.length} نادي · ماتش واحد في اليوم', '${s.clubs.length} clubs · one match a day'),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                child: Column(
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ClubPageScreen(clubId: r.clubId))),
      child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: isMine ? C.selected : null,
        border: Border(bottom: BorderSide(color: C.rowDivider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            child: Text('$rank', style: numStyle(size: 15, color: C.muted)),
          ),
          const SizedBox(width: 2),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 2),
            child: ClubBadge(club: c, size: 20),
          ),
          Expanded(
            child: Text(c?.name(ar) ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ts(
                    size: 15,
                    height: 1.15,
                    weight: isMine ? FontWeight.w700 : FontWeight.w600)),
          ),
          Container(width: 1, height: 18, color: C.line),
          const SizedBox(width: 4),
          Row(children: [
            _c('${r.points}', w: 30, strong: true),
            _c('${r.played}', w: 22),
            _c('${r.won}', w: 22),
            _c('${r.drawn}', w: 38),
            _c('${r.lost}', w: 26),
            _c('${r.gf}', w: 16),
            _c('${r.ga}', w: 22),
            _c('${r.gd > 0 ? '+' : ''}${r.gd}', w: 26),
          ]),
        ],
        ),
      ),
    );
  }

  Widget _c(String t, {double w = 36, bool strong = false}) => SizedBox(
        width: w,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(t,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: numStyle(
                  size: 15,
                  color: strong ? C.accentSoft : C.cream,
                  weight: strong ? FontWeight.w700 : FontWeight.w400)),
        ),
      );

  Widget _h(String t, double w) => Container(
        width: w,
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: Color(0x1AEFE7DA))),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(t,
                textAlign: TextAlign.center,
                maxLines: 1,
                softWrap: false,
                style: numStyle(
                    size: 15, weight: FontWeight.w600, color: C.muted)),
          ),
        ),
      );

  Widget _head() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1A2B),
        borderRadius: BorderRadius.circular(10),
        border: Border(bottom: BorderSide(color: C.line)),
      ),
      child: Row(
        children: [
          const SizedBox(
              width: 18,
              child: Text('#',
                  style: TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: C.muted))),
          const SizedBox(width: 2),
          const SizedBox(width: 24),
          Expanded(
            child: Text(S.t('الفريق', 'Club'),
                style: ts(size: 15, weight: FontWeight.w700, color: C.muted)),
          ),
          Container(width: 1, height: 16, color: C.line),
          const SizedBox(width: 4),
          Row(children: [
            _h(S.t('نقاط', 'Pts'), 30),
            _h(S.t('لعب', 'Pl'), 22),
            _h(S.t('فاز', 'W'), 22),
            _h(S.t('تعادل', 'D'), 38),
            _h(S.t('خسر', 'L'), 26),
            _h(S.t('له', 'GF'), 16),
            _h(S.t('عليه', 'GA'), 22),
            _h(S.t('فرق', 'GD'), 26),
          ]),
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
          ],
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(child: _mini(S.t('المرحلة الأولى', 'First phase'), S.t('19 جولة · 190 ماتش · كل فريق يلعب مع كل فريق مرة', '19 rounds · 190 matches · each club plays each once'))),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(child: _mini(S.t('مجموعة البطولة', 'Championship group'), S.t('7 أندية · 14 جولة · 12 ماتش لكل فريق', '7 clubs · 14 rounds · 12 matches each'))),
          const SizedBox(width: 10),
          Expanded(child: _mini(S.t('مجموعة الهبوط', 'Relegation group'), S.t('13 نادي · 26 جولة · 24 ماتش لكل فريق', '13 clubs · 26 rounds · 24 matches each'))),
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
      _nav(S.t('محلل الأداء', 'Performance analyst'), Icons.visibility_outlined,
          () => const ScoutingScreen()),
      const SizedBox(height: 8),
      _nav(S.t('مديرين الموسم', 'Season managers'), Icons.groups_outlined,
          () => const ManagersScreen()),
      const SizedBox(height: 8),
      _nav(S.t('أرقام الموسم', 'Season numbers'), Icons.numbers,
          () => const SeasonNumbersScreen()),
    ];
  }

  Widget _nav(String t, IconData icon, Widget Function() builder) {
    return GestureDetector(behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => builder())),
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
