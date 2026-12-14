import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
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
    final pts = app.weeklyPoints;
    return FutureBuilder<(List<LbRow>, int?)?>(
      key: ValueKey('$pts-${be.user?.uid}'),
      future: be.weeklyLeaderboard(weekId(DateTime.now()), pts),
      builder: (context, snap) {
        final live = snap.data;
        // Live board needs at least 3 players for the podium; otherwise show the demo board.
        if (live != null && live.$1.length >= 3) {
          final rows = live.$1.map((r) => (r, r.name == 'You')).toList();
          final myRank = live.$2 ?? 9999;
          final top = rows.take(3).toList();
          final rest = rows.skip(3).take(20).toList();
          return _board(context, t, app, top, rest, myRank, pts, liveBoard: true);
        }
        final rank = app.weeklyRank;
        final rows = [...leaderboardSeed.map((r) => (r, false))];
        if (rank <= 6) rows.insert(rank - 1, (LbRow('You', app.name, pts, null), true));
        return _board(context, t, app, rows.take(3).toList(), rows.skip(3).take(rank <= 6 ? 4 : 3).toList(), rank, pts);
      },
    );
  }

  Widget _board(BuildContext context, Tk t, AppState app, List<(LbRow, bool)> top, List<(LbRow, bool)> rest, int rank, int pts, {bool liveBoard = false}) {
    final meShown = [...top, ...rest].any((r) => r.$2);

    return GqPage(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Compete', style: F.serif(34, c: t.ink, ls: -0.8, h: 1)),
          const SizedBox(height: 4),
          Text('${liveBoard ? 'Live' : 'Weekly'} leaderboard · Top 3 win 5,000 coins each · Closes Sun 21:00', style: F.sans(13, c: t.muted)),
        ]),
      ),
      // Podium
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
      // Table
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
                SizedBox(width: 60, child: Text('SCORE', textAlign: TextAlign.right)),
                SizedBox(width: 44, child: Text('Δ', textAlign: TextAlign.right)),
              ]),
            ),
          ),
          for (var i = 0; i < rest.length; i++) _row(t, rest[i].$1, 4 + i, rest[i].$2),
          if (!meShown) _row(t, LbRow('You', app.name, pts, pts > 0 ? 'Live' : null), rank, true),
        ]),
      ),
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
        child: Text('Earn 10 points per correct answer, +50 for any quiz scored 80%+. Practice to climb.',
            style: F.sans(12, c: t.muted, h: 1.4)),
      ),
    ]);
  }

  Widget _row(Tk t, LbRow r, int rank, bool me) {
    final good = r.delta != null && (r.delta!.startsWith('+') || r.delta!.startsWith('↑') || r.delta == 'Live');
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
            Text(r.city, style: F.sans(11, c: withA(me ? Colors.white : t.ink, 0.7))),
          ]),
        ),
        SizedBox(width: 60, child: Text('${r.score}', textAlign: TextAlign.right, style: F.mono(14, c: me ? Colors.white : t.ink))),
        SizedBox(
          width: 44,
          child: Text(r.delta ?? '—', textAlign: TextAlign.right,
              style: F.sans(11, w: FontWeight.w600, c: me ? Colors.white : r.delta == null ? Colors.transparent : good ? t.ok : t.bad)),
        ),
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
        Text(row.city, maxLines: 1, style: F.sans(10, c: withA(t.paper, 0.6))),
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
