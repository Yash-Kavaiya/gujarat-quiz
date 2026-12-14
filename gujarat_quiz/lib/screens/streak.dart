import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';

const _monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

class StreakScreen extends StatefulWidget {
  const StreakScreen({super.key});
  @override
  State<StreakScreen> createState() => _StreakScreenState();
}

class _StreakScreenState extends State<StreakScreen> {
  late DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final now = DateTime.now();
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final lead = DateTime(month.year, month.month, 1).weekday - 1; // Monday-first
    final cells = <int?>[...List.filled(lead, null), ...List.generate(daysInMonth, (i) => i + 1)];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    final isCurMonth = month.year == now.year && month.month == now.month;
    final elapsed = isCurMonth ? now.day : daysInMonth;
    final played = List.generate(elapsed, (i) => dayKey(DateTime(month.year, month.month, i + 1))).where(app.playedDays.contains).length;
    final rate = elapsed == 0 ? 0 : (played * 100 / elapsed).round();

    return GqPage(back: true, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Column(children: [
          Text('STREAK', style: F.eyebrow(t)),
          const SizedBox(height: 12),
          Stack(clipBehavior: Clip.none, children: [
            ShaderMask(
              shaderCallback: (r) => LinearGradient(colors: [t.primary, t.primaryDeep], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(r),
              child: Text('${app.streak}', style: F.serif(96, w: FontWeight.w600, c: Colors.white, ls: -4, h: 0.95)),
            ),
            const Positioned(top: -10, right: -46, child: Text('🔥', style: TextStyle(fontSize: 40))),
          ]),
          const SizedBox(height: 4),
          Text(app.playedToday ? 'day streak — see you tomorrow.' : 'day streak — don\'t break it.', style: F.serif(18, c: t.ink, italic: true)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        child: Row(children: [
          Expanded(child: _Mini('${app.longestStreak}', 'Longest')),
          const SizedBox(width: 10),
          Expanded(child: _Mini('${app.freezes}', 'Freezes')),
          const SizedBox(width: 10),
          Expanded(child: _Mini('$rate%', '${_monthNames[month.month - 1].substring(0, 3)} rate')),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Row(children: [
          Expanded(child: Text('${_monthNames[month.month - 1]} ${month.year}', style: F.serif(20, w: FontWeight.w600, c: t.ink))),
          IconBtn('‹', onTap: () => setState(() => month = DateTime(month.year, month.month - 1))),
          const SizedBox(width: 6),
          IconBtn('›', onTap: isCurMonth ? null : () => setState(() => month = DateTime(month.year, month.month + 1))),
        ]),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        padding: const EdgeInsets.all(14),
        decoration: cardDeco(t),
        child: Column(children: [
          Row(children: [
            for (final d in ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(child: Center(child: Text(d, style: F.sans(10, w: FontWeight.w700, c: t.muted, ls: 1)))),
          ]),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6, crossAxisSpacing: 6,
            children: [
              for (final d in cells)
                Builder(builder: (_) {
                  if (d == null) return const SizedBox();
                  final k = dayKey(DateTime(month.year, month.month, d));
                  final done = app.playedDays.contains(k);
                  final fz = app.frozenDays.contains(k);
                  final today = isCurMonth && d == now.day;
                  return Container(
                    decoration: BoxDecoration(
                      color: done ? t.primary : fz ? const Color(0xFF88BFE8) : t.soft,
                      borderRadius: BorderRadius.circular(10),
                      border: today ? Border.all(color: t.ink, width: 2) : null,
                    ),
                    child: Stack(children: [
                      Center(child: Text('$d', style: F.mono(12, c: done || fz ? Colors.white : t.muted))),
                      if (fz) const Positioned(top: 2, right: 3, child: Text('❄', style: TextStyle(fontSize: 8, color: Colors.white))),
                    ]),
                  );
                }),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            _Legend(t.primary, 'Quizzed'),
            const SizedBox(width: 14),
            const _Legend(Color(0xFF88BFE8), 'Frozen'),
            const SizedBox(width: 14),
            _Legend(t.soft, 'Missed'),
          ]),
        ]),
      ),
      // Freeze card
      Container(
        margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: t.dark ? t.card : t.ink, borderRadius: BorderRadius.circular(18)),
        child: Stack(children: [
          Positioned(right: -8, top: -8, child: Opacity(opacity: 0.12, child: Text('❄', style: TextStyle(fontSize: 96, color: t.dark ? t.ink : t.paper)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('POWER-UP', style: F.sans(10, w: FontWeight.w700, c: withA(t.dark ? t.ink : t.paper, 0.7), ls: 2)),
              const SizedBox(height: 6),
              Text('Streak Freeze', style: F.serif(22, w: FontWeight.w600, c: t.dark ? t.ink : t.paper, ls: -0.3)),
              const SizedBox(height: 4),
              SizedBox(
                width: 260,
                child: Text('Miss a day without losing your streak — a freeze is used automatically. Each costs ${Econ.freezeCost} coins. Limit ${Econ.freezeWeeklyLimit} per week.',
                    style: F.sans(12, c: withA(t.dark ? t.ink : t.paper, 0.7), h: 1.4)),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Tap(
                  onTap: () async {
                    final err = await app.buyFreeze();
                    if (context.mounted) context.toast(err ?? 'Streak Freeze added ❄');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: t.primary, borderRadius: BorderRadius.circular(999)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Coin(size: 14),
                      const SizedBox(width: 6),
                      Text('${Econ.freezeCost} · Buy freeze', style: F.sans(13, w: FontWeight.w700, c: Colors.white)),
                    ]),
                  ),
                ),
                const SizedBox(width: 10),
                Text.rich(TextSpan(style: F.sans(11, c: withA(t.dark ? t.ink : t.paper, 0.6)), children: [
                  const TextSpan(text: 'You own: '),
                  TextSpan(text: '${app.freezes}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ])),
              ]),
            ]),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Milestones', style: F.serif(18, w: FontWeight.w600, c: t.ink)),
          const SizedBox(height: 10),
          for (final e in Econ.milestones.entries)
            Builder(builder: (_) {
              final unlocked = app.claimedMilestones.contains(e.key);
              final label = {7: 'A week', 14: 'Fortnight', 30: 'A full month', 100: 'Century'}[e.key]!;
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: unlocked ? t.primary : t.soft),
                    alignment: Alignment.center,
                    child: Text('${e.key}d', style: F.serif(14, w: FontWeight.w700, c: unlocked ? Colors.white : t.muted)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(label, style: F.sans(13, w: FontWeight.w600, c: t.ink)),
                      const SizedBox(height: 6),
                      if (unlocked)
                        Text('CLAIMED', style: F.sans(10, w: FontWeight.w700, c: t.ok, ls: 1))
                      else
                        Bar(value: app.streak / e.key, color: t.primary, track: t.soft, height: 4),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Opacity(opacity: unlocked ? 0.5 : 1, child: CoinCost(e.value, color: unlocked ? t.muted : t.primaryDeep, size: 13)),
                ]),
              );
            }),
        ]),
      ),
    ]);
  }
}

class _Mini extends StatelessWidget {
  final String v, l;
  const _Mini(this.v, this.l);
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: cardDeco(t, r: 14),
      child: Column(children: [
        Text(v, style: F.serif(22, w: FontWeight.w600, c: t.ink, ls: -0.5)),
        const SizedBox(height: 2),
        Text(l.toUpperCase(), style: F.sans(10, w: FontWeight.w600, c: t.muted, ls: 0.5)),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color c;
  final String l;
  const _Legend(this.c, this.l);
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(l, style: F.sans(11, c: context.t.muted)),
      ]);
}
