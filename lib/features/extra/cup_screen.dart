import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Egyptian cup: round of 16, the tree, and the super cup.
class CupScreen extends StatefulWidget {
  final int initialTab;
  const CupScreen({super.key, this.initialTab = 0});
  @override
  State<CupScreen> createState() => _CupScreenState();
}

class _CupScreenState extends State<CupScreen> {
  late int _tab = widget.initialTab;

  @override
  void initState() {
    super.initState();
    // The bracket and the cup money come from the server's receipts.
    AppState.I.applyServerCupSettlements();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => Column(
              children: [
                ScreenHeader(
                  title: S.t('كأس مصر', 'Egypt Cup'),
                  subtitleWidget: s.cupChampionId == null
                      ? Text(S.t('خروج المغلوب · ${s.clubs.length} نادي',
                            'Knockout · ${s.clubs.length} clubs'),
                          style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted))
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClubBadge(
                                club: s.clubById(s.cupChampionId!), size: 18),
                            const SizedBox(width: 6),
                            Text(
                              S.t(
                                'البطل: ${s.clubById(s.cupChampionId!)?.name(s.arabic) ?? ''}',
                                'Winner: ${s.clubById(s.cupChampionId!)?.name(false) ?? ''}',
                              ),
                              style: ts(
                                  size: 15,
                                  weight: FontWeight.w400,
                                  color: C.muted),
                            ),
                          ],
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      _tabBtn(0, S.t('مسيرة الكأس', 'Cup run')),
                      const SizedBox(width: 8),
                      _tabBtn(1, S.t('السوبر', 'Super cup')),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: LayoutBuilder(builder: (ctx, cs) {
                    if (_tab == 1) {
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                        children: _super(s),
                      );
                    }
                    // With a short bracket the tie rows grow to take the
                    // height, so the tab never ends in a dead half-screen.
                    var ties = 0;
                    for (var r = 0; r < 5; r++) {
                      ties += s.tiesForRound(r).length;
                    }
                    // Only grow the rows when there is real room for them:
                    // on a short container the rows keep their natural height
                    // and scroll, so no row is ever taller than its space.
                    double? rowH;
                    if (ties > 0 && ties <= 8) {
                      final avail = cs.maxHeight - 96;
                      final target = avail / ties - 8;
                      if (target >= 58) {
                        rowH = target.clamp(58.0, 84.0);
                      }
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      children: _bracket(s, rowH: rowH),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(int i, String label) {
    final on = _tab == i;
    return Expanded(
      child: Material(
        color: on
            ? C.accent.withValues(alpha: 0.16)
            : C.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _tab = i),
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? C.accent : C.line),
            ),
            child: Text(
              label,
              style: ts(
                size: 16,
                weight: on ? FontWeight.w700 : FontWeight.w400,
                color: on ? C.accentSoft : C.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _bracket(AppState s, {double? rowH}) {
    final out = <Widget>[];
    if (s.cupTies.isEmpty) {
      return [
        CardBox(
          child: Text(
            S.t('مفيش مواجهات كأس لسه.', 'No cup fixtures yet.'),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
        ),
      ];
    }
    if (s.openingCupByes.contains(s.club?.id)) {
      out.add(
        CardBox(
          child: Text(
            S.t(
              'ناديك متأهل مباشرة لدور الـ16.',
              'Your club has a bye to the round of 16.',
            ),
            style: ts(size: 15, weight: FontWeight.w600),
          ),
        ),
      );
    }
    for (var r = 0; r < 5; r++) {
      final ties = s.tiesForRound(r);
      if (ties.isEmpty) continue;
      out.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 4),
          child: Row(
            children: [
              Text(
                s.cupRoundName(r),
                style: ts(size: 18, weight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                S.t('${ties.length} ماتشات', '${ties.length} ties'),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              ),
            ],
          ),
        ),
      );
      for (final t in ties) {
        final row = _tieRow(s, t);
        out.add(rowH == null
            ? row
            : ConstrainedBox(
                constraints: BoxConstraints(maxHeight: rowH),
                child: Center(child: row),
              ));
      }
      out.add(const SizedBox(height: 10));
    }
    if (s.cupChampionId != null) {
      out.add(
        CardBox(
          child: Row(
            children: [
              const Icon(Icons.emoji_events, color: C.accentSoft, size: 22),
              const SizedBox(width: 10),
              ClubBadge(club: s.clubById(s.cupChampionId!), size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  S.t(
                    'بطل الكأس: ${s.clubById(s.cupChampionId!)?.name(s.arabic) ?? ''}',
                    'Cup winner: ${s.clubById(s.cupChampionId!)?.name(false) ?? ''}',
                  ),
                  style: ts(size: 17, weight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return out;
  }

  Widget _tieRow(AppState s, CupTie t) {
    final ar = s.arabic;
    final home = s.clubById(t.homeId);
    final away = s.clubById(t.awayId);
    final mine =
        s.club != null && (t.homeId == s.club!.id || t.awayId == s.club!.id);
    final homeWon = t.played && t.winnerId == t.homeId;
    final awayWon = t.played && t.winnerId == t.awayId;

    Widget scoreBox(String goals, int? pen, bool won) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: won ? C.accent.withValues(alpha: 0.28) : C.surface2,
        borderRadius: BorderRadius.circular(8),
        border: won ? Border.all(color: C.accentSoft) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            goals,
            style: numStyle(
              size: 15,
              weight: FontWeight.w700,
              color: won ? C.accentSoft : C.cream,
            ),
          ),
          if (pen != null)
            Text(
              '($pen)',
              style: numStyle(
                size: 15,
                weight: FontWeight.w400,
                color: won ? C.accentSoft : C.muted,
              ),
            ),
        ],
      ),
    );

    Widget teamName(Club? c, bool won, TextAlign align) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (won && align == TextAlign.start) ...[
          const Icon(Icons.check_circle, size: 16, color: C.accentSoft),
          const SizedBox(width: 4),
        ],
        ClubBadge(club: c, size: 18),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            c?.name(ar) ?? '',
            textAlign: align,
            maxLines: 2,
            style: ts(
              size: 15,
              weight: won || (mine && c?.id == s.club?.id)
                  ? FontWeight.w700
                  : FontWeight.w600,
              color: won ? C.accentSoft : C.cream,
            ),
          ),
        ),
        if (won && align == TextAlign.end) ...[
          const SizedBox(width: 4),
          const Icon(Icons.check_circle, size: 16, color: C.accentSoft),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardBox(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                ClubBadge(club: home, size: 30),
                const SizedBox(width: 8),
                Expanded(child: teamName(home, homeWon, TextAlign.start)),
                const SizedBox(width: 6),
                scoreBox(t.played ? '${t.homeGoals}' : '-', t.penHome, homeWon),
                const SizedBox(width: 4),
                scoreBox(t.played ? '${t.awayGoals}' : '-', t.penAway, awayWon),

                const SizedBox(width: 6),
                Expanded(child: teamName(away, awayWon, TextAlign.end)),
                const SizedBox(width: 8),
                ClubBadge(club: away, size: 30),
              ],
            ),
            if (t.played && t.etHome != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  t.penHome != null
                      ? S.t(
                          'بعد وقت إضافي ${t.etHome} - ${t.etAway}، والترجيح ${t.penHome} - ${t.penAway}',
                          'AET ${t.etHome}-${t.etAway}, penalties ${t.penHome}-${t.penAway}',
                        )
                      : S.t(
                          'اتحسم في الوقت الإضافي ${t.etHome} - ${t.etAway}',
                          'Decided in extra time ${t.etHome}-${t.etAway}',
                        ),
                  style: ts(size: 13, weight: FontWeight.w400, color: C.muted),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _super(AppState s) {
    final home = s.superHomeId == null ? null : s.clubById(s.superHomeId!);
    final away = s.superAwayId == null ? null : s.clubById(s.superAwayId!);
    return [
      CardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              S.t('كأس السوبر', 'Super cup'),
              style: ts(size: 18, weight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (home == null || away == null)
              Text(
                S.t(
                  'السوبر بيتلعب آخر الموسم بين بطل الدوري وبطل الكأس.',
                  'The super cup is played at the end of the season between the league and cup winners.',
                ),
                style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
              )
            else ...[
              Row(
                children: [
                  ClubBadge(club: home, size: 22),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      home.name(s.arabic),
                      maxLines: 2,
                      style: ts(size: 16, weight: FontWeight.w700),
                    ),
                  ),
                  if (s.superHomeGoals == null)
                    Text(S.t('لسه', 'TBD'),
                        style: numStyle(size: 18, weight: FontWeight.w700))
                  else
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${s.superHomeGoals}',
                            style:
                                numStyle(size: 18, weight: FontWeight.w700)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Text('-',
                              style: numStyle(size: 15, color: C.muted)),
                        ),
                        Text('${s.superAwayGoals}',
                            style:
                                numStyle(size: 18, weight: FontWeight.w700)),
                      ],
                    ),
                  Expanded(
                    child: Text(
                      away.name(s.arabic),
                      textAlign: TextAlign.end,
                      maxLines: 2,
                      style: ts(size: 16, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 6),
                  ClubBadge(club: away, size: 22),
                ],
              ),
              if (s.superEtHome != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    s.superPenHome != null
                        ? S.t(
                            'الوقت الإضافي ${s.superEtHome} - ${s.superEtAway}، والترجيح ${s.superPenHome} - ${s.superPenAway}',
                            'Extra time ${s.superEtHome}-${s.superEtAway}, penalties ${s.superPenHome}-${s.superPenAway}',
                          )
                        : S.t(
                            'اتحسم في الوقت الإضافي ${s.superEtHome} - ${s.superEtAway}',
                            'Decided in extra time ${s.superEtHome}-${s.superEtAway}',
                          ),
                    style: ts(
                      size: 14,
                      weight: FontWeight.w400,
                      color: C.muted,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Text(
                s.superWinnerId == null
                    ? S.t(
                        'بيتلعب بعد آخر جولة في الدوري.',
                        'Played after the last league round.',
                      )
                    : S.t(
                        'البطل: ${s.clubById(s.superWinnerId!)?.name(s.arabic) ?? ''}',
                        'Winner: ${s.clubById(s.superWinnerId!)?.name(false) ?? ''}',
                      ),
                style: ts(
                  size: 15,
                  weight: FontWeight.w600,
                  color: C.accentSoft,
                ),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
