import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../data/app_state.dart';
import '../../data/season_cloud.dart';
import '../../widgets/common.dart';

/// The managers who are playing this season, as Firestore knows them.
///
/// Privacy: only the display name each manager chose, the club and the day
/// they joined. Never an email or anything else from their account.
/// Cost: one query, fifty profiles at most, newest first.
class ManagersScreen extends StatefulWidget {
  const ManagersScreen({super.key});
  @override
  State<ManagersScreen> createState() => _ManagersScreenState();
}

class _ManagersScreenState extends State<ManagersScreen> {
  bool _loading = true;
  String? _error;
  List<({String name, int clubId, DateTime? joined})> _rows = const [];
  Map<int, String> _taken = const {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  static const bool _demo = bool.fromEnvironment('DEMO');

  Future<void> _load() async {
    if (_demo) {
      // Screenshot build only: the web demo has no Firebase account, so the
      // screen shows the three managers the demo season pretends to have.
      final now = DateTime.now();
      final s = AppState.I;
      final ids = s.clubs.take(3).map((c) => c.id).toList();
      if (!mounted) return;
      setState(() {
        _rows = [
          for (var i = 0; i < ids.length; i++)
            (
              name: ['محمد', 'أحمد', 'كريم'][i % 3],
              clubId: ids[i],
              joined: now.subtract(Duration(days: i)),
            ),
        ];
        _loading = false;
      });
      return;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .orderBy('joined_at', descending: true)
          .limit(50)
          .get();
      final rows = <({String name, int clubId, DateTime? joined})>[];
      for (final d in snap.docs) {
        final data = d.data();
        final name = (data['display_name'] as String?)?.trim() ?? '';
        final clubId = (data['club_id'] as num?)?.toInt();
        if (name.isEmpty || clubId == null) continue;
        final ts = data['joined_at'];
        rows.add((
          name: name,
          clubId: clubId,
          joined: ts is Timestamp ? ts.toDate() : null,
        ));
      }
      final taken = await SeasonCloud.I.takenClubs();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _taken = taken;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  String _date(DateTime? d) {
    if (d == null) return '—';
    return '${d.day}/${d.month}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final ar = s.arabic;
    final clubs = <int>{for (final r in _rows) r.clubId}.length;
    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(
                title: S.t('لاعيبة الموسم', 'This season\'s managers'),
                subtitle: S.t('${_rows.length} مدير · ${clubs} نادي',
                    '${_rows.length} managers · ${clubs} clubs'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  children: [
                    CardBox(
                      child: Text(
                        S.t('كل مدير سجّل واختار فريق بيظهر هنا باسمه المعروض والفريق ويوم الانضمام. مفيش إيميلات ولا بيانات تانية.',
                            'Every manager who signed up and picked a club shows here with their display name, club and joining day. No emails, nothing else.'),
                        style: ts(
                            size: 15,
                            weight: FontWeight.w400,
                            color: C.muted,
                            height: 1.5),
                      ),
                    ),
                    const SizedBox(height: 14),
                    CardBox(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(S.t('الأندية الـ21', 'The 21 clubs'),
                              style: ts(size: 18, weight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          for (final c in s.clubs)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  ClubBadge(club: c, size: 24),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(c.name(ar),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: ts(
                                            size: 15,
                                            weight: FontWeight.w600)),
                                  ),
                                  Text(
                                      _taken[c.id]?.isNotEmpty == true
                                          ? _taken[c.id]!
                                          : S.t('فاضي', 'Free'),
                                      style: ts(
                                          size: 15,
                                          weight: FontWeight.w400,
                                          color: _taken[c.id]?.isNotEmpty ==
                                                  true
                                              ? C.accentSoft
                                              : C.muted)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_error != null)
                      EmptyNote(
                        text: S.t('مش قادر أوصل للسيرفر دلوقتي.',
                            'Cannot reach the server right now.'),
                        icon: Icons.cloud_off,
                      )
                    else if (_rows.isEmpty)
                      EmptyNote(
                        text: S.t('لسه مفيش مديرين غيرك.',
                            'No other managers yet.'),
                        icon: Icons.groups_outlined,
                      )
                    else
                      CardBox(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 6),
                        child: Column(
                          children: [
                            for (final r in _rows)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 10),
                                decoration: BoxDecoration(
                                  border: Border(
                                      bottom:
                                          BorderSide(color: C.rowDivider)),
                                ),
                                child: Row(
                                  children: [
                                    ClubBadge(
                                        club: s.clubById(r.clubId), size: 26),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(r.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: ts(
                                                  size: 16,
                                                  weight: FontWeight.w700)),
                                          Text(
                                              s.clubById(r.clubId)
                                                      ?.name(ar) ??
                                                  '',
                                              style: ts(
                                                  size: 15,
                                                  weight: FontWeight.w400,
                                                  color: C.muted)),
                                        ],
                                      ),
                                    ),
                                    Text(_date(r.joined),
                                        style: numStyle(
                                            size: 15, color: C.muted)),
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
  }
}
