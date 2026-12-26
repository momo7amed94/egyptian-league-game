import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/clock.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import 'package:egypt_engine/engine.dart';
import '../../widgets/common.dart';
import '../../widgets/design.dart';
import '../team/formation_screen.dart';
import '../extra/cup_screen.dart';
import 'match_view_screen.dart';

class MatchesScreen extends StatefulWidget {
  const MatchesScreen({super.key});
  @override
  State<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends State<MatchesScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Seeing the result on this screen counts as watching the match, so the
    // lineup and the tactics open again for the next one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final s = AppState.I;
      if (s.matchPlayed && !s.matchWatched) s.markMatchWatched();
    });
  }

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
              ScreenHeader(
                title: S.t('الماتشات', 'Matches'),
                subtitle: S.t('الدوري المصري الممتاز · 2026/2027', 'Egyptian Premier League · 2026/2027'),
                showBack: false,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    GoldChip(
                        label: prepCountdown(s.prepDaysLeft, s.arabic) ??
                            S.t('الجولة ${s.currentRound}',
                                'Round ${s.currentRound}')),
                    const Spacer(),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(child: _seg(0, S.t('الدوري', 'League'))),
                    const SizedBox(width: 8),
                    Expanded(child: _seg(1, S.t('الكأس', 'Cup'))),
                  ],
                ),
              ),
              if (s.roundAwaitingFirstOpen)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: CardBox(
                    child: Row(
                      children: [
                        Icon(
                            Icons.hourglass_bottom,
                            size: 20,
                            color: C.accentSoft),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            S.t('نتيجة الجولة لسه ماوصلتش من السيرفر.',
                                'The round result has not arrived from the server yet.'),
                            style: ts(
                                size: 15, weight: FontWeight.w400, color: C.cream),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              SizedBox(
                  height: MediaQuery.sizeOf(context).height < 520 ? 6 : 14),
              Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16,
                    MediaQuery.sizeOf(context).height < 520 ? 16 : 24),
                child: Column(
                  children: _tab == 0 ? _leagueTab(context) : _cupTab(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The day's match as a card a manager can act on: the two crests, the
  /// countdown, the squad warnings and one button that does the next thing.
  Widget _todayCard(
      BuildContext context, AppState s, Fixture mine, bool played) {
    final home = s.clubById(mine.homeId);
    final away = s.clubById(mine.awayId);
    final locked = s.settingsLocked && !played;
    // a phone in landscape has 390 points of height: the card has to fit the
    // crests, the countdown and the button without pushing the button off it
    final compact = MediaQuery.sizeOf(context).height < 520;
    return CardBox(
      padding: EdgeInsets.fromLTRB(14, compact ? 6 : 12, 14, compact ? 8 : 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                  sameDay(s.nextKickoff, appNow())
                      ? S.t('ماتش النهاردة', "Today's match")
                      : S.t('الماتش الجاي', 'Next match'),
                  style: ts(size: 19, weight: FontWeight.w800)),
              const Spacer(),
              GoldChip(
                  label: S.t('الجولة ${mine.round}', 'Round ${mine.round}')),
            ],
          ),
          SizedBox(height: compact ? 4 : 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                  child: _heroSide(home, mine.homeId == s.club?.id,
                      size: compact ? 32 : 52)),
              Container(
                width: compact ? 32 : 44,
                height: compact ? 32 : 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF7A34B8), Color(0xFF3D1263)],
                  ),
                  border: Border.all(color: const Color(0x66F2C230)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 4)),
                  ],
                ),
                child: Text('VS',
                    style: numStyle(
                        size: compact ? 14 : 16,
                        weight: FontWeight.w900,
                        color: C.cream)),
              ),
              Expanded(
                  child: _heroSide(away, mine.awayId == s.club?.id,
                      size: compact ? 32 : 52)),
            ],
          ),
          SizedBox(height: compact ? 6 : 10),
          Container(
            height: compact ? 26 : 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF221C31),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0x2EEFE7DA)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(played ? Icons.check_circle : Icons.schedule,
                    size: 17, color: played ? C.green : C.accentSoft),
                const SizedBox(width: 6),
                Text(
                  played
                      ? S.t('الماتش خلص — شوف النتيجة', 'Full time — see the result')
                      : (sameDay(s.nextKickoff, appNow())
                          ? S.t(
                              'الماتش النهاردة الساعة 9 — باقي ${_countdown(s.untilKickoff)}',
                              'Today at 9 PM — in ${_countdown(s.untilKickoff)}')
                          : S.t(
                              'الماتش يوم ${s.nextKickoff.day}/${s.nextKickoff.month} الساعة 9 — باقي ${_countdown(s.untilKickoff)}',
                              'On ${s.nextKickoff.day}/${s.nextKickoff.month} at 9 PM — in ${_countdown(s.untilKickoff)}')),
                  style: ts(size: 15, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
          if (!played && !s.lineupComplete) ...[
            const SizedBox(height: 8),
            Text(
              S.t('التشكيلة ناقصة — فاضي ${arSlot(s.emptySlotsCount)} من 11.',
                  'The lineup is short — ${s.emptySlotsCount} of 11 slots are empty.'),
              style: ts(size: 15, weight: FontWeight.w700, color: C.accentSoft),
            ),
          ],
          SizedBox(height: compact ? 6 : 12),
          AppButton(
            label: played
                ? S.t('شوف النتيجة', 'See the result')
                : (locked
                    ? S.t('التشكيلة اتقفلت', 'The sheet is closed')
                    : S.t('تحضير الماتش', 'Match preparation')),
            size: compact ? AppButtonSize.medium : AppButtonSize.large,
            onTap: played
                ? () {
                    final res = s.results[mine.id];
                    if (res == null) return;
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => MatchViewScreen(fixture: mine, result: res)));
                  }
                : (locked
                    ? null
                    : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const FormationScreen()))),
          ),
        ],
      ),
    );
  }

  Widget _heroSide(Club? club, bool mine, {double size = 52}) {
    return Column(
      children: [
        ClubBadge(club: club, size: size),
        SizedBox(height: size > 40 ? 6 : 4),
        Text(
          club?.name(AppState.I.arabic) ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: ts(size: 16, weight: mine ? FontWeight.w800 : FontWeight.w700),
        ),
        if (mine)
          Text(S.t('أنت', 'You'),
              style: ts(size: 15, weight: FontWeight.w700, color: C.green)),
      ],
    );
  }

  Widget _seg(int i, String label) {
    final active = _tab == i;
    final short = MediaQuery.sizeOf(context).height < 520;
    return Material(
      color: active ? C.accent.withValues(alpha: 0.16) : C.surface.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _tab = i),
        child: Container(
          height: short ? 36 : 46,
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

  List<Widget> _leagueTab(BuildContext context) {
    final s = AppState.I;
    final mine = s.myFixture;
    final played = s.matchPlayed;
    return [
      if (mine != null)
        _todayCard(context, s, mine, played)
      else
        CardBox(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              const Icon(Icons.event_busy, size: 20, color: C.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  S.t(
                      'مفيش ماتش ليك النهاردة — أول ما جولة جديدة تفتح هتلاقيها هنا.',
                      'No match for you today — the next round shows up here.'),
                  style: ts(size: 15, weight: FontWeight.w600, color: C.muted),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 14),
      CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                S.t('جدول الموسم · ${AppState.seasonDays} يوم',
                    'Season calendar · ${AppState.seasonDays} days'),
                style: ts(size: 17, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                // demo/screenshot helper: ?calDay=38 opens the strip at day 38
                controller: () {
                  final d = int.tryParse(
                          Uri.base.queryParameters['calDay'] ?? '') ??
                      0;
                  return d > 0
                      ? ScrollController(initialScrollOffset: (d - 1) * 110.0)
                      : null;
                }(),
                itemCount: s.calendarDays.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final d = s.calendarDays[i];
                  final isToday = d.$1 == s.seasonDay;
                  final isCup = AppState.cupDays.contains(d.$1);
                  return Container(
                    width: 106,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                    decoration: BoxDecoration(
                      color: isToday ? C.selected : C.surface2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: isToday
                              ? C.accent
                              : (isCup ? C.accent.withValues(alpha: 0.4) : C.line)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(S.t('يوم ${d.$1}', 'Day ${d.$1}'),
                            maxLines: 1,
                            style: numStyle(
                                size: 15,
                                weight: FontWeight.w700,
                                color: isToday ? C.accentSoft : C.muted)),
                        const SizedBox(height: 3),
                        Text(s.arabic ? d.$2 : d.$3,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ts(
                                size: 15,
                                weight: FontWeight.w600,
                                height: 1.15,
                                color: isCup ? C.accentSoft : C.cream)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      GestureDetector(behavior: HitTestBehavior.opaque, 
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CupScreen()),
        ),
        child: CardBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_outlined, size: 20, color: C.accentSoft),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(S.t('كأس مصر · ${s.currentCupRoundName}', 'Egypt Cup · ${s.cupRoundNameEn}'),
                      style: ts(size: 16, weight: FontWeight.w600))),
              const Icon(Icons.chevron_left, size: 20, color: C.muted),
            ],
          ),
        ),
      ),
      const SizedBox(height: 14),
      SectionTitle(
        S.t('ماتشات الجولة ${s.currentRound}', 'Round ${s.currentRound} fixtures'),
      ),
      CardBox(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
        child: s.roundFixtures.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  S.t('ماتشات الجولة لسه ماوصلتش — هتظهر أول ما السيرفر يبعتها.',
                      "This round's fixtures have not arrived yet."),
                  textAlign: TextAlign.center,
                  style: ts(size: 15, weight: FontWeight.w600, color: C.muted),
                ),
              )
            : Column(
                children: [
                  for (final f in s.roundFixtures) _fixtureRow(f),
                ],
              ),
      ),
      const SizedBox(height: 14),
    ];
  }

  Widget _fixtureRow(Fixture f, {bool big = false}) {
    final s = AppState.I;
    final ar = s.arabic;
    final home = s.clubById(f.homeId);
    final away = s.clubById(f.awayId);
    final r = s.resultFor(f);
    final mine = s.club;
    final isMine = mine != null && (f.homeId == mine.id || f.awayId == mine.id);

    return InkWell(
      onTap: r == null
          ? null
          : () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => MatchViewScreen(fixture: f, result: r),
              )),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: big ? 6 : 10, horizontal: 4),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: C.line.withValues(alpha: 0.6))),
        ),
        child: Row(
          children: [
            // home club always on the right
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(home?.name(ar) ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: ts(
                            size: big ? 17 : 15,
                            weight: isMine ? FontWeight.w700 : FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  ClubBadge(club: home, size: big ? 34 : 24),
                ],
              ),
            ),
            Container(
              width: big ? 74 : 56,
              alignment: Alignment.center,
              child: r == null
                  ? Text(S.t('×', 'vs'),
                      style: ts(size: 15, weight: FontWeight.w700, color: C.muted))
                  : Text('${r.homeGoals} - ${r.awayGoals}',
                      style: ts(size: big ? 22 : 16, weight: FontWeight.w900)),
            ),
            Expanded(
              child: Row(
                children: [
                  ClubBadge(club: away, size: big ? 34 : 24),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(away?.name(ar) ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ts(
                            size: big ? 17 : 15,
                            weight: isMine ? FontWeight.w700 : FontWeight.w600)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _cupTab() {
    return [
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.t('كأس مصر', 'Egypt Cup'),
                style: ts(size: 20, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            Text(
              S.t('أدوار الكأس بتفتح مع تقدم الموسم.',
                  'Cup rounds open as the season progresses.'),
              style: ts(size: 15, weight: FontWeight.w400, color: C.muted, height: 1.5),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      EmptyNote(
        icon: Icons.emoji_events_outlined,
        text: S.t('مفيش أدوار كأس لسه', 'No cup rounds yet'),
      ),
    ];
  }
}

String _countdown(Duration d) {
  if (d.isNegative) return '0';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h >= 24) {
    final days = d.inDays;
    final rh = h - days * 24;
    // «٣ أيام و٩ ساعات»، مش «3 يوم و 9 ساعة»: العدد مع الكلمة لازم يطلع
    // بصيغة عربية سليمة.
    final dText = arDay(days);
    final hText = arHour(rh);
    if (rh == 0) return dText;
    return '$dText و$hText';
  }
  if (h > 0) return '${arHour(h)} و${arMinute(m)}';
  return arMinute(m);
}
