import 'package:flutter/material.dart';
import 'package:egypt_engine/economy.dart';
import '../../core/fmt.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

/// The coach's daily tools: the camp, the doctor and the lawyer. Each one has
/// a price, a limit for the season and a visible effect on the squad.
class CoachToolsScreen extends StatefulWidget {
  /// Which of the three tools this screen opens on. Null shows all three.
  final String? focus;
  const CoachToolsScreen({super.key, this.focus});
  @override
  State<CoachToolsScreen> createState() => _CoachToolsScreenState();
}

class _CoachToolsScreenState extends State<CoachToolsScreen> {
  String? _note;

  String _why(String? code) => switch (code) {
    'MONEY' => S.t('الرصيد مش كفاية.', 'Not enough in the club account.'),
    'LIMIT' => S.t('خلصت مرات الموسم.', 'No uses left this season.'),
    'FIT' => S.t('اللاعب سليم.', 'He is not injured.'),
    'CLEAN' => S.t('اللاعب مش موقوف.', 'He is not suspended.'),
    null => S.t('اتعمل.', 'Done.'),
    _ => S.t('مش حاصل.', 'Not done.'),
  };

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final club = s.club;
    if (club == null) return const SizedBox.shrink();
    final injured = club.players
        .where((p) => (s.injuryDays[p.id] ?? 0) > 0)
        .toList();
    final banned = club.players
        .where((p) => (s.banDays[p.id] ?? 0) > 0)
        .toList();
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: s,
            builder: (context, _) => Column(
              children: [
                ScreenHeader(
                  trailing: const LangToggle(),
                  title: widget.focus == null
                      ? S.t('أدوات المدرب', "The coach's tools")
                      : widget.focus == 'camp'
                          ? S.t('معسكر تدريبي', 'Training camp')
                          : widget.focus == 'doctor'
                              ? S.t('الطبيب', 'The doctor')
                              : S.t('المحامي', 'The lawyer'),
                  subtitle: widget.focus == null
                      ? S.t(
                          'المعسكر · الطبيب · المحامي',
                          'Camp · doctor · lawyer',
                        )
                      : null,
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    children: [
                      Row(
                        children: [
                          Text(
                            S.t('رصيد النادي', 'Club balance'),
                            style: ts(
                              size: 15,
                              weight: FontWeight.w400,
                              color: C.muted,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            money(s.budget),
                            style: numStyle(size: 17, color: C.accentSoft),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (widget.focus == null || widget.focus == 'camp')
                      _card(
                        title: S.t('معسكر تدريبي', 'Training camp'),
                        price: AppState.I.campPriceNow,
                        body: S.t(
                          'الفريق كله في معسكر الجولة الجاية: +27٪ قوة.',
                          'The whole squad camps for the next round: +27% strength.',
                        ),
                        state: s.campActive
                            ? S.t(
                                'مفعّل للجولة ${s.currentRound}',
                                'On for round ${s.currentRound}',
                              )
                            : null,
                        action: s.campActive
                            ? null
                            : () {
                                final code = s.startCamp();
                                setState(() => _note = _why(code));
                              },
                      ),
                      const SizedBox(height: 12),
                      if (widget.focus == null || widget.focus == 'doctor')
                      _card(
                        title: S.t('الطبيب', 'The doctor'),
                        price: Economy.doctorPrice,
                        body: S.t(
                          'بيقصّر الإصابة يوم. فاضل ${s.doctorLeft} من ${AppState.doctorLimit} في الموسم.',
                          'Cuts one day off a knock. ${s.doctorLeft} of ${AppState.doctorLimit} left this season.',
                        ),
                        state: null,
                        action: null,
                        list: [
                          for (final p in injured)
                            _target(
                              s,
                              p,
                              S.t(
                                '${arDay(s.injuryDays[p.id] ?? 0)}',
                                '${s.injuryDays[p.id]} days',
                              ),
                              s.doctorLeft > 0
                                  ? () {
                                      final code = s.useDoctor(p.id);
                                      setState(() => _note = _why(code));
                                    }
                                  : null,
                            ),
                          if (injured.isEmpty)
                            Text(
                              S.t('مفيش إصابات.', 'Nobody is injured.'),
                              style: ts(
                                size: 15,
                                weight: FontWeight.w400,
                                color: C.muted,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (widget.focus == null || widget.focus == 'lawyer')
                      _card(
                        title: S.t('المحامي', 'The lawyer'),
                        price: Economy.lawyerPrice,
                        body: S.t(
                          'بيقصّر الإيقاف ماتش. فاضل ${s.lawyerLeft} من ${AppState.lawyerLimit} في الموسم.',
                          'Cuts one match off a ban. ${s.lawyerLeft} of ${AppState.lawyerLimit} left this season.',
                        ),
                        state: null,
                        action: null,
                        list: [
                          for (final p in banned)
                            _target(
                              s,
                              p,
                              S.t(
                                '${arMatch(s.banDays[p.id] ?? 0)}',
                                '${s.banDays[p.id]} matches',
                              ),
                              s.lawyerLeft > 0 &&
                                      !s.thirdYellowBan.contains(p.id) &&
                                      !s.appealed.contains(p.id)
                                  ? () {
                                      final code = s.useLawyer(p.id);
                                      setState(() => _note = _why(code));
                                    }
                                  : null,
                            ),
                          if (banned.isEmpty)
                            Text(
                              S.t('مفيش موقوفين.', 'Nobody is suspended.'),
                              style: ts(
                                size: 15,
                                weight: FontWeight.w400,
                                color: C.muted,
                              ),
                            ),
                        ],
                      ),
                      if (_note != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _note!,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({
    required String title,
    required int price,
    required String body,
    required String? state,
    VoidCallback? action,
    List<Widget> list = const [],
  }) {
    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: ts(size: 18, weight: FontWeight.w700),
                ),
              ),
              Text(
                money(price),
                style: numStyle(size: 16, color: C.accentSoft),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: ts(
              size: 15,
              weight: FontWeight.w400,
              color: C.muted,
              height: 1.4,
            ),
          ),
          if (state != null) ...[
            const SizedBox(height: 6),
            Text(
              state,
              style: ts(size: 15, weight: FontWeight.w600, color: C.accentSoft),
            ),
          ],
          if (list.isNotEmpty) ...[const SizedBox(height: 8), ...list],
          if (action != null) ...[
            const SizedBox(height: 10),
            GoldButton(label: S.t('استخدم', 'Use'), onTap: action),
          ],
        ],
      ),
    );
  }

  Widget _target(AppState s, Player p, String detail, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              s.arabic ? p.ar : p.en,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(size: 16, weight: FontWeight.w600),
            ),
          ),
          Text(detail, style: numStyle(size: 15, color: C.muted)),
          const SizedBox(width: 8),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: C.selected,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: onTap == null ? C.line : C.accent),
              ),
              child: Text(
                S.t('استخدم', 'Use'),
                style: ts(
                  size: 15,
                  weight: FontWeight.w700,
                  color: onTap == null ? C.muted : C.accentSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
