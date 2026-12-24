import 'package:flutter/material.dart';
import '../../core/theme.dart';
import '../../core/l10n.dart';
import '../../data/app_state.dart';
import '../../data/league_chat.dart';
import '../../widgets/common.dart';
import '../../widgets/ui.dart';

/// «شات الدوري»: what the managers say to each other inside the league.
/// Every line is a message a real manager typed — the room is never filled by
/// the game, so an empty room stays empty.
class LeagueChatScreen extends StatefulWidget {
  const LeagueChatScreen({super.key});

  @override
  State<LeagueChatScreen> createState() => _LeagueChatScreenState();
}

class _LeagueChatScreenState extends State<LeagueChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppState.I.loadLeagueChat();
      _toBottom();
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final refusal = await AppState.I.sendLeagueMessage(text);
    if (!mounted) return;
    if (refusal == null) {
      _input.clear();
      _toBottom();
    }
    setState(() => _sending = false);
  }

  String _count(int n) {
    if (n == 1) return S.t('رسالة واحدة', '1 message');
    if (n == 2) return S.t('رسالتين', '2 messages');
    if (n >= 3 && n <= 10) return S.t('$n رسايل', '$n messages');
    return S.t('$n رسالة', '$n messages');
  }

  String _clock(DateTime at) {
    final h = at.hour.toString().padLeft(2, '0');
    final m = at.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppState.I;
    final rows = s.leagueChat;
    return PageShell(
      current: 'leaguechat',
      title: S.t('شات الدوري', 'League chat'),
      subtitle: rows.isEmpty ? null : _count(rows.length),
      body: Column(
        children: [
          Expanded(
            child: rows.isEmpty
                ? _empty()
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    itemCount: rows.length,
                    itemBuilder: (context, i) => _bubble(s, rows[i]),
                  ),
          ),
          _composer(),
        ],
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.forum_outlined, size: 34, color: C.faint),
          const SizedBox(height: 8),
          Text(S.t('لسه مفيش رسايل', 'No messages yet'),
              style: ts(size: 16, weight: FontWeight.w600, color: C.muted)),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
                S.t('أول ما مدير يكتب هنا، الرسالة هتظهر للكل في الدوري.',
                    'The first manager who writes here shows up for the whole league.'),
                textAlign: TextAlign.center,
                style: ts(size: 15, weight: FontWeight.w400, color: C.faint)),
          ),
        ],
      ),
    );
  }

  Widget _bubble(AppState s, LeagueMessage m) {
    final mine = m.clubId == s.club?.id;
    final club = s.clubById(m.clubId);
    final manager = s.arabic ? m.managerAr : m.managerEn;
    final who = manager.trim().isNotEmpty
        ? manager.trim()
        : (club?.name(s.arabic) ?? '');
    final line = Text(
      m.text,
      style: ts(size: 16, weight: FontWeight.w500, color: C.cream),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine) ...[
            ClubBadge(club: club, size: 30),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (mine) ...[
                        Text(_clock(m.at),
                            style: numStyle(size: 15, color: C.faint)),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(who,
                            style: ts(
                                size: 15,
                                weight: FontWeight.w700,
                                color: mine ? C.accentSoft : C.badgeText)),
                      ),
                      if (!mine) ...[
                        const SizedBox(width: 8),
                        Text(_clock(m.at),
                            style: numStyle(size: 15, color: C.faint)),
                      ],
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: mine ? C.accentDeep : C.surface2,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: mine ? C.badgeBorder : C.line),
                  ),
                  child: line,
                ),
              ],
            ),
          ),
          if (mine) ...[
            const SizedBox(width: 8),
            ClubBadge(club: club, size: 30),
          ],
        ],
      ),
    );
  }

  Widget _composer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: CardBox(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _input,
                maxLength: chatMaxLength,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                style: ts(size: 16, weight: FontWeight.w500),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  counterText: '',
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  hintText: S.t('اكتب رسالة', 'Write a message'),
                  hintStyle:
                      ts(size: 15, weight: FontWeight.w400, color: C.faint),
                ),
              ),
            ),
            const SizedBox(width: 6),
            RoundIconButton(
              icon: Icons.send,
              onTap: _sending ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}
