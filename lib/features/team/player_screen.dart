import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../core/fmt.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// Full player page: who he is, what he is worth, and what he has done this
/// season, built from the engine's own match events.
class PlayerScreen extends StatelessWidget {
  final Player player;
  const PlayerScreen({super.key, required this.player});

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final ar = s.arabic;
        final club = s.clubOfPlayer(player.id);
        final rating = s.ratingOf(player);
        final value = s.marketValue(player);
        final goals = s.playerGoals[player.id] ?? 0;
        final apps = s.playerApps[player.id] ?? 0;
        final yellows = s.playerYellows[player.id] ?? 0;
        final reds = s.playerReds[player.id] ?? 0;
        final listed = s.myAsks.containsKey(player.id);
        return Scaffold(
          body: AppBackground(
            child: SafeArea(
              child: Column(
                children: [
                  ScreenHeader(
                    title: ar ? player.ar : player.en,
                    subtitle: club == null
                        ? ''
                        : S.t(club.name(true), club.name(false)),
                    showBack: true,
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        CardBox(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  PlayerAvatar(player: player, size: 92),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ar ? player.ar : player.en,
                                          style: ts(
                                            size: 20,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          player.posAr,
                                          style: ts(
                                            size: 15,
                                            weight: FontWeight.w400,
                                            color: C.muted,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            if (listed)
                                              _pill(
                                                S.t('على القايمة', 'Listed'),
                                              ),
                                            if (s.injured(player.id)) ...[
                                              const SizedBox(width: 6),
                                              _pill(
                                                S.t(
                                                  'مصاب ${s.injuryDays[player.id]} ماتش',
                                                  'Injured',
                                                ),
                                              ),
                                            ],
                                            if (s.suspended(player.id)) ...[
                                              const SizedBox(width: 6),
                                              _pill(S.t('موقوف', 'Suspended')),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 52,
                                    height: 52,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: ratingColor(
                                        rating,
                                      ).withValues(alpha: 0.18),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: ratingColor(rating),
                                      ),
                                    ),
                                    child: Text(
                                      '$rating',
                                      style: numStyle(
                                        size: 20,
                                        weight: FontWeight.w700,
                                        color: ratingColor(rating),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        CardBox(
                          child: Column(
                            children: [
                              _row(S.t('السن', 'Age'), '${player.age ?? '—'}'),
                              const Divider(height: 18, color: C.line),
                              _row(S.t('المركز', 'Position'), player.posAr),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('القيمة السوقية', 'Market value'),
                                egp(value),
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('الجنسية', 'Nationality'),
                                _nat(player.nat, ar),
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('اللياقة', 'Fitness'),
                                pct(s.fitnessPct(player.id)),
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('المزاج', 'Morale'),
                                pct(s.moralePct(player.id)),
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('الفورم', 'Form'),
                                pct(s.formPct(player.id)),
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('أثر السن', 'Age effect'),
                                s.agePenalty(player) == 0
                                    ? S.t('مفيش', 'None')
                                    : '-${s.agePenalty(player).toStringAsFixed(1)}',
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('رقم القميص', 'Shirt'),
                                '${player.shirt ?? '—'}',
                              ),
                              const Divider(height: 18, color: C.line),
                              _row(
                                S.t('النادي', 'Club'),
                                club == null ? '—' : club.name(ar),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                S.t('إحصائيات الموسم', 'This season'),
                                style: ts(size: 17, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _stat(S.t('مشاركات', 'Apps'), '$apps'),
                                  _stat(S.t('أهداف', 'Goals'), '$goals'),
                                  _stat(S.t('إنذارات', 'Yellows'), '$yellows'),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  _stat(S.t('طرد', 'Reds'), '$reds'),
                                  _stat(
                                    S.t('التقييم', 'Rating'),
                                    s
                                            .averageRating(player.id)
                                            ?.toStringAsFixed(1) ??
                                        '—',
                                  ),
                                  const Spacer(),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (s.injured(player.id) || s.suspended(player.id)) ...[
                          const SizedBox(height: 12),
                          _staffCard(context, s, player),
                        ],
                        const SizedBox(height: 12),
                        _progressCard(s, player),
                        const SizedBox(height: 12),
                        _achievementsCard(s, player),
                        const SizedBox(height: 12),
                        _missionsCard(s, player),
                        const SizedBox(height: 12),
                        CardBox(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                S.t('التاريخ في الموسم', 'Season log'),
                                style: ts(size: 17, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 10),
                              if (_log(s, player.id).isEmpty)
                                Text(
                                  S.t(
                                    'لسه مفيش أحداث مسجلة.',
                                    'Nothing recorded yet.',
                                  ),
                                  style: ts(
                                    size: 15,
                                    weight: FontWeight.w400,
                                    color: C.muted,
                                  ),
                                )
                              else
                                for (final e in _log(s, player.id))
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      children: [
                                        Text(
                                          S.t('جولة ${e.$1}', 'R${e.$1}'),
                                          style: numStyle(
                                            size: 15,
                                            weight: FontWeight.w700,
                                            color: C.accentSoft,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            ar ? e.$2 : e.$3,
                                            style: ts(
                                              size: 15,
                                              weight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// The doctor and the lawyer: the two staff actions a manager reaches for
  /// the moment a player is hurt or banned.
  Widget _staffCard(BuildContext context, AppState s, Player p) {
    final hurt = s.injured(p.id);
    final banned = s.suspended(p.id);
    final ready = hurt ? s.doctorReady : s.lawyerReady;
    final price = hurt ? AppState.doctorPrice : AppState.lawyerPrice;
    final enough = s.budget >= price;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hurt ? Icons.healing : Icons.gavel,
                size: 20,
                color: C.accentSoft,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  hurt
                      ? S.t('عيادة النادي', 'Club doctor')
                      : S.t('محامي النادي', 'Club lawyer'),
                  style: ts(size: 17, weight: FontWeight.w700),
                ),
              ),
              Text(egp(price), style: numStyle(size: 15, color: C.accentSoft)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hurt
                ? S.t(
                    'مصاب ${s.injuryDays[p.id] ?? 0} ماتش',
                    'Out for ${s.injuryDays[p.id] ?? 0} matches',
                  )
                : S.t(
                    'موقوف ${s.banDays[p.id] ?? 0} ماتش',
                    'Banned for ${s.banDays[p.id] ?? 0} matches',
                  ),
            style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 46,
            width: double.infinity,
            child: OutlinedButton(
              onPressed: (!ready || !enough)
                  ? null
                  : () {
                      final err = hurt ? s.treatInjury(p) : s.appealBan(p);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: C.surface2,
                          content: Text(
                            err == 'MONEY'
                                ? S.t(
                                    'الرصيد مش كفاية.',
                                    'Not enough in the club account.',
                                  )
                                : (err == 'WAIT'
                                      ? S.t(
                                          'استنى 8 ساعات.',
                                          'Wait eight hours.',
                                        )
                                      : S.t('تم.', 'Done.')),
                            style: ts(size: 15, weight: FontWeight.w600),
                          ),
                        ),
                      );
                    },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: (ready && enough) ? C.accent : C.line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                !ready
                    ? S.t('بعد 8 ساعات', 'In eight hours')
                    : (enough
                          ? (hurt
                                ? S.t('عالج', 'Treat')
                                : S.t('استأنف', 'Appeal'))
                          : S.t('الرصيد مش كفاية', 'Not enough money')),
                style: ts(size: 16, weight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// How far the player is from his next +1 in training.
  Widget _progressCard(AppState s, Player p) {
    final pts = s.trainPoints[p.id] ?? 0;
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                S.t('تقدّم التدريب', 'Training progress'),
                style: ts(size: 17, weight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '\u2066$pts/100\u2069',
                style: numStyle(size: 16, color: C.accentSoft),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pts / 100,
              minHeight: 8,
              backgroundColor: C.surface2,
              valueColor: const AlwaysStoppedAnimation<Color>(C.accentSoft),
            ),
          ),
        ],
      ),
    );
  }

  /// What this player has actually done this season, read from the match
  /// events and the eleven — nothing stored, nothing invented.
  Widget _achievementsCard(AppState s, Player p) {
    final goals = s.playerGoals[p.id] ?? 0;
    final apps = s.playerApps[p.id] ?? 0;
    final rows = <(String, int, int)>[
      (S.t('أول هدف', 'First goal'), goals, 1),
      (S.t('5 أهداف', 'Five goals'), goals, 5),
      (S.t('10 أهداف', 'Ten goals'), goals, 10),
      (S.t('10 مشاركات', 'Ten apps'), apps, 10),
      (S.t('20 مشاركة', 'Twenty apps'), apps, 20),
    ];
    final starter = s.isStarting(p);
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.t('إنجازات اللاعب', "The player's achievements"),
            style: ts(size: 17, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          _badgeRow(S.t('لاعب أساسي', 'In the eleven'), starter, 1),
          for (final r in rows)
            _badgeRow(r.$1, r.$2 >= r.$3, r.$2, target: r.$3),
        ],
      ),
    );
  }

  Widget _badgeRow(String label, bool done, int value, {int target = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 18,
            color: done ? C.green : C.muted,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: ts(
                size: 15,
                weight: FontWeight.w600,
                color: done ? C.cream : C.muted,
              ),
            ),
          ),
          Text(
            '\u2066${value > target ? target : value}/$target\u2069',
            style: numStyle(
              size: 15,
              weight: FontWeight.w700,
              color: done ? C.green : C.muted,
            ),
          ),
        ],
      ),
    );
  }

  /// What the player is chasing now, from his own numbers.
  Widget _missionsCard(AppState s, Player p) {
    final goals = s.playerGoals[p.id] ?? 0;
    final apps = s.playerApps[p.id] ?? 0;
    final fit = s.fitnessPct(p.id);
    final rating = s.ratingOf(p);
    final rows = <(String, int, int)>[
      (S.t('سجّل 3 أهداف', 'Score three'), goals, 3),
      (S.t('شارك في 5 ماتشات', 'Play five'), apps, 5),
      (S.t('خلي لياقتك 85٪', 'Keep fitness at 85%'), fit, 85),
      (S.t('تقييمك يوصل 80', 'Reach a rating of 80'), rating, 80),
    ];
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.t('مهام اللاعب', "The player's missions"),
            style: ts(size: 17, weight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          r.$1,
                          style: ts(size: 15, weight: FontWeight.w600),
                        ),
                      ),
                      if (r.$2 >= r.$3)
                        Text(
                          S.t('خلص', 'Done'),
                          style: ts(
                            size: 15,
                            weight: FontWeight.w700,
                            color: C.green,
                          ),
                        )
                      else
                        Text(
                          '\u2066${r.$2}/${r.$3}\u2069',
                          style: numStyle(size: 15, color: C.muted),
                        ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (r.$2 / r.$3).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: C.surface2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        r.$2 >= r.$3 ? C.green : C.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _nat(String? nat, bool ar) {
    if (nat == null || nat.isEmpty) return '—';
    if (!ar) return nat;
    const map = {
      'Egypt': 'مصر',
      'Brazil': 'البرازيل',
      'Nigeria': 'نيجيريا',
      'Ghana': 'غانا',
      'Tunisia': 'تونس',
      'Morocco': 'المغرب',
      'Algeria': 'الجزائر',
      'Senegal': 'السنغال',
      'Mali': 'مالي',
      'Ivory Coast': 'كوت ديفوار',
      'Cameroon': 'الكاميرون',
      'Angola': 'أنجولا',
      'Libya': 'ليبيا',
      'Sudan': 'السودان',
      'Syria': 'سوريا',
      'Palestine': 'فلسطين',
      'Jordan': 'الأردن',
      'Iraq': 'العراق',
    };
    return map[nat] ?? nat;
  }

  List<(int, String, String)> _log(AppState s, String playerId) {
    final out = <(int, String, String)>[];
    for (final f in s.schedule) {
      final r = s.results[f.id];
      if (r == null) continue;
      for (final ev in r.events) {
        if (ev.playerId != playerId) continue;
        if (ev.type == 'goal') out.add((f.round, 'هدف', 'Goal'));
        if (ev.type == 'card') out.add((f.round, 'إنذار', 'Yellow card'));
        if (ev.type == 'red') out.add((f.round, 'طرد', 'Red card'));
      }
    }
    return out;
  }

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: C.selected,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: C.accent),
    ),
    child: Text(
      label,
      style: ts(size: 15, weight: FontWeight.w600, color: C.accentSoft),
    ),
  );

  Widget _row(String k, String v) => Row(
    children: [
      Expanded(
        child: Text(
          k,
          style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
        ),
      ),
      Text(v, style: ts(size: 16, weight: FontWeight.w600)),
    ],
  );

  Widget _stat(String k, String v) => Expanded(
    child: Column(
      children: [
        Text(
          v,
          style: numStyle(
            size: 22,
            weight: FontWeight.w700,
            color: C.accentSoft,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          k,
          style: ts(size: 15, weight: FontWeight.w400, color: C.muted),
        ),
      ],
    ),
  );
}
