import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/content.dart' show LbRow;
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final be = context.watch<Backend>();
    return FutureBuilder<WeeklyBoard?>(
      // Refetch when this player's points change or they switch account.
      key: ValueKey('${app.weeklyPoints}-${be.user?.uid}'),
      future: be.weeklyLeaderboard(weekId(DateTime.now())),
      builder: (context, snap) {
        final board = snap.data;
        final Widget body;
        if (snap.connectionState != ConnectionState.done) {
          body = Padding(padding: const EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: t.primary)));
        } else if (board == null) {
          body = _note(t, 'Can\'t load the leaderboard', 'Check your internet connection and open this tab again.');
        } else if (board.top.isEmpty) {
          body = _note(t, 'No scores yet this week', 'Every correct answer earns 10 points, plus 50 for any quiz scored 80% or more. Play a quiz to take the top spot.');
        } else {
          body = _board(context, t, board);
        }
        return GqPage(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Compete', style: F.serif(34, c: t.ink, ls: -0.8, h: 1)),
              const SizedBox(height: 4),
              Text(
                'This week\'s leaderboard · resets every Monday${board != null && board.players > 0 ? ' · ${inr(board.players)} ${board.players == 1 ? 'player' : 'players'}' : ''}',
                style: F.sans(13, c: t.muted),
              ),
            ]),
          ),
          body,
          if (be.serverEconomy) const _LastWeek(),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Row(children: [
              Expanded(child: SecondaryBtn('⚔ 1v1 Duel', onTap: () => Navigator.of(context).pushNamed('/duel'))),
              const SizedBox(width: 10),
              Expanded(child: SecondaryBtn('▤ Exam hub', onTap: () => Navigator.of(context).pushNamed('/exams'))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Text('Earn 10 points per correct answer, +50 for any quiz scored 80%+.${be.serverEconomy ? ' The top 3 each week win ${inr(Econ.weeklyPrize)} coins each.' : ''}',
                style: F.sans(12, c: t.muted, h: 1.4)),
          ),
        ]);
      },
    );
  }

  Widget _note(Tk t, String title, String sub) => Container(
        margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        padding: const EdgeInsets.all(20),
        decoration: cardDeco(t),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: F.serif(20, c: t.ink)),
          const SizedBox(height: 6),
          Text(sub, style: F.sans(13, c: t.muted, h: 1.5)),
        ]),
      );

  Widget _board(BuildContext context, Tk t, WeeklyBoard board) {
    final rows = board.top.map((r) => (r, r.name == 'You')).toList();
    final podium = rows.length >= 3;
    final top = podium ? rows.take(3).toList() : <(LbRow, bool)>[];
    final rest = rows.skip(podium ? 3 : 0).take(20).toList();
    final meShown = [...top, ...rest].any((r) => r.$2);
    final restStart = podium ? 4 : 1;

    return Column(children: [
      if (podium)
        Container(
          margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(20)),
          child: Stack(children: [
            const Positioned.fill(child: DotGrid(gap: 12, opacity: 0.05)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final (i, slot) in const [(1, 0), (0, 1), (2, 2)])
                  Expanded(child: _Podium(row: top[i].$1, me: top[i].$2, rank: i + 1, slot: slot)),
              ]),
            ),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: DefaultTextStyle(
              style: F.sans(10, w: FontWeight.w700, c: t.muted, ls: 1),
              child: const Row(children: [
                SizedBox(width: 44, child: Text('#')),
                Expanded(child: Text('ASPIRANT')),
                SizedBox(width: 60, child: Text('POINTS', textAlign: TextAlign.right)),
              ]),
            ),
          ),
          for (var i = 0; i < rest.length; i++) _row(t, rest[i].$1, restStart + i, rest[i].$2),
          if (!meShown)
            board.myRank == null
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text('You haven\'t scored this week yet — play a quiz to get on the board.', style: F.sans(12, c: t.muted)),
                  )
                : _row(t, LbRow('You', '', board.myPoints), board.myRank!, true),
        ]),
      ),
    ]);
  }

  Widget _row(Tk t, LbRow r, int rank, bool me) {
    return Container(
      margin: EdgeInsets.only(top: me ? 8 : 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: me ? t.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: me ? null : Border(bottom: BorderSide(color: t.line)),
      ),
      child: Row(children: [
        SizedBox(width: 44, child: Text(inr(rank), style: F.mono(14, c: me ? Colors.white : withA(t.ink, 0.6)))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.name, style: F.sans(14, w: FontWeight.w600, c: me ? Colors.white : t.ink)),
          ]),
        ),
        SizedBox(width: 60, child: Text(inr(r.score), textAlign: TextAlign.right, style: F.mono(14, c: me ? Colors.white : t.ink))),
      ]),
    );
  }
}

class _Podium extends StatelessWidget {
  final LbRow row;
  final bool me;
  final int rank, slot;
  const _Podium({required this.row, required this.me, required this.rank, required this.slot});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final colors = [const Color(0xFFC0C0C0), t.gold, const Color(0xFFCD7F32)];
    final heights = [64.0, 88.0, 52.0];
    final c = colors[slot];
    final name = me ? 'You' : row.name;
    final initials = name.split(' ').map((s) => s.isEmpty ? '' : s[0]).join();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: t.paper, width: 2)),
          alignment: Alignment.center,
          child: Text(initials, style: F.serif(18, w: FontWeight.w700, c: const Color(0xFF1B140A))),
        ),
        const SizedBox(height: 8),
        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: F.sans(12, w: FontWeight.w600, c: t.paper)),
        const SizedBox(height: 6),
        Container(
          height: heights[slot],
          decoration: BoxDecoration(color: c, borderRadius: const BorderRadius.vertical(top: Radius.circular(12))),
          alignment: Alignment.center,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$rank', style: F.serif(22, w: FontWeight.w700, c: const Color(0xFF1B140A))),
            Text('${row.score}', style: F.mono(11, w: FontWeight.w600, c: const Color(0xFF1B140A))),
          ]),
        ),
      ]),
    );
  }
}

/// Winners of the most recent finished week.
class _LastWeek extends StatelessWidget {
  const _LastWeek();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final uid = Backend.I.user?.uid;
    final now = DateTime.now();
    return FutureBuilder(
      future: Backend.I.weekWinners(weekId(DateTime(now.year, now.month, now.day - 7))),
      builder: (_, snap) {
        final w = snap.data ?? const [];
        if (w.isEmpty) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          padding: const EdgeInsets.all(16),
          decoration: cardDeco(t),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Last week\'s winners', style: F.serif(18, w: FontWeight.w600, c: t.ink)),
            const SizedBox(height: 8),
            for (final (i, r) in w.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(width: 28, child: Text('${i + 1}', style: F.mono(13, c: t.muted))),
                  Expanded(child: Text(r['uid'] == uid ? 'You' : '${r['name']}', style: F.sans(14, w: FontWeight.w600, c: t.ink))),
                  Text('${inr((r['points'] as num? ?? 0).toInt())} pts', style: F.mono(12, w: FontWeight.w500, c: t.muted)),
                ]),
              ),
          ]),
        );
      },
    );
  }
}
