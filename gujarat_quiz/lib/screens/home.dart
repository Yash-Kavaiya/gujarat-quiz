import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'quiz.dart';
import 'referral.dart';
import 'shell.dart';

const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final now = DateTime.now();
    final featured = categories.where((c) => c.hot).take(3).toList();
    // "Continue preparing": recently played categories first, else defaults.
    final recentIds = app.history.reversed.map((r) => r.catId).where((id) => id != 'mock').toSet().toList();
    final recent = [
      ...recentIds.map(catById),
      ...categories.sublist(4, 8).where((c) => !recentIds.contains(c.id)),
    ].take(4).toList();
    final be = context.watch<Backend>();

    return GqPage(children: [
      // Daily challenge hero
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [t.accent, t.primaryDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
            ),
            child: Stack(children: [
              Positioned(
                right: -20, bottom: -20,
                child: Opacity(opacity: 0.15, child: CustomPaint(size: const Size(160, 160), painter: _TargetPainter())),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('TODAY · ${now.day} ${_months[now.month - 1].toUpperCase()}', style: F.sans(10, w: FontWeight.w700, c: withA(Colors.white, 0.85), ls: 2)),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 240,
                    child: Text('Daily Challenge:\nConstitution & Polity', style: F.serif(24, c: Colors.white, ls: -0.5, h: 1.1)),
                  ),
                  const SizedBox(height: 16),
                  DefaultTextStyle(
                    style: F.sans(13, c: withA(Colors.white, 0.9)),
                    child: const Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Text('⏱ 10 min'), Text('·'), Text('15 Qs'), Text('·'),
                      Row(mainAxisSize: MainAxisSize.min, children: [Coin(size: 14), SizedBox(width: 4), Text('5,000 prize')]),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Tap(
                    onTap: () => startDaily(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                      child: Text(app.dailyDoneToday ? 'Played today ✓' : 'Enter · ${Econ.dailyEntry} coins →',
                          style: F.sans(14, w: FontWeight.w700, c: t.accent)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
      // Stats
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: Row(children: [
          Expanded(child: _StatTile(app.quizzesTaken == 0 ? '—' : '${app.accuracy}%', 'Accuracy',
              app.accuracyTrend > 0 ? '+${app.accuracyTrend}' : null)),
          const SizedBox(width: 10),
          Expanded(
            child: FutureBuilder<WeeklyBoard?>(
              key: ValueKey('${app.weeklyPoints}-${be.user?.uid}'),
              future: be.weeklyLeaderboard(weekId(now)),
              builder: (_, snap) {
                final r = snap.data?.myRank;
                return _StatTile(r == null ? '—' : '#${inr(r)}', 'Weekly rank', null);
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: _StatTile('${app.quizzesTaken}', 'Quizzes', null)),
        ]),
      ),
      const _DailyReward(),
      const _SmartCard(),
      const QuickActions(),
      SectionTitle('Recommended for you', action: 'See all 25 →', onAction: () => goTab(context, 1)),
      SizedBox(
        height: 196,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemCount: featured.length,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => _FeatureCard(cat: featured[i]),
        ),
      ),
      // Referral strip
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
        child: Tap(
          onTap: () => showReferral(context),
          child: CustomPaint(
            painter: _DashedBorder(t.primary, 16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Invite a friend', style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                    const SizedBox(height: 2),
                    Text.rich(TextSpan(style: F.sans(12, c: t.muted), children: [
                      const TextSpan(text: 'You both get '),
                      TextSpan(text: '+${Econ.referralBonus} coins', style: F.sans(12, w: FontWeight.w700, c: t.primary)),
                      const TextSpan(text: ' on their first quiz'),
                    ])),
                  ]),
                ),
                SizedBox(
                  width: 74, height: 30,
                  child: Stack(children: [
                    for (var i = 0; i < 3; i++)
                      Positioned(
                        left: i * 22.0,
                        child: Container(
                          width: 30, height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == 2 ? t.primary : t.soft,
                            border: Border.all(color: t.card, width: 2),
                          ),
                          alignment: Alignment.center,
                          child: Text(['AS', 'RM', '+'][i], style: F.sans(11, w: FontWeight.w700, c: i == 2 ? Colors.white : t.ink)),
                        ),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
      SectionTitle('Continue preparing', action: 'Filter', onAction: () => goTab(context, 1)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          for (final c in recent)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: CategoryRow(cat: c, onTap: () => startPractice(context, c.id))),
        ]),
      ),
      // Leaderboard teaser
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: Tap(
          onTap: () => goTab(context, 2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('THIS WEEK', style: F.sans(11, c: withA(t.paper, 0.7), ls: 1.5)),
                  const SizedBox(height: 2),
                  Text('Leaderboard closes in ${_closesIn(now)}', style: F.sans(16, w: FontWeight.w600, c: t.paper)),
                ]),
              ),
              Text('→', style: F.mono(13, c: withA(t.paper, 0.8))),
            ]),
          ),
        ),
      ),
    ]);
  }

  static String _closesIn(DateTime now) {
    // Closes Sunday 21:00
    var close = DateTime(now.year, now.month, now.day, 21).add(Duration(days: (7 - now.weekday) % 7));
    if (!close.isAfter(now)) close = close.add(const Duration(days: 7));
    final d = close.difference(now);
    return '${d.inDays}d ${d.inHours % 24}h';
  }
}

class _StatTile extends StatelessWidget {
  final String value, label;
  final String? trend;
  const _StatTile(this.value, this.label, this.trend);
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: cardDeco(t, r: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: F.serif(22, w: FontWeight.w600, c: t.ink, ls: -0.5)),
        const SizedBox(height: 2),
        Row(children: [
          Text(label, style: F.sans(11, c: t.muted)),
          if (trend != null) ...[const SizedBox(width: 6), Text(trend!, style: F.sans(10, w: FontWeight.w600, c: t.ok))],
        ]),
      ]),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final Category cat;
  const _FeatureCard({required this.cat});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Tap(
      onTap: () => startPractice(context, cat.id),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: 170,
          padding: const EdgeInsets.all(14),
          decoration: cardDeco(t),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              right: -38, top: -38,
              child: Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [withA(t.primary, 0.13), withA(t.accent, 0.07)]),
                ),
              ),
            ),
            if (cat.hot)
              Positioned(
                right: -4, top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(color: t.primary, borderRadius: BorderRadius.circular(4)),
                  child: Text('FEATURED', style: F.sans(9, w: FontWeight.w700, c: Colors.white, ls: 1)),
                ),
              ),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: Text(cat.short[0], style: F.serif(18, w: FontWeight.w700, c: t.primaryDeep)),
              ),
              const Spacer(),
              Text(cat.name, maxLines: 2, style: F.sans(14, w: FontWeight.w600, c: t.ink, h: 1.2)),
              const SizedBox(height: 4),
              Text('${inr(cat.qCount)} Qs · ${cat.diff}', style: F.sans(11, c: t.muted)),
              const SizedBox(height: 10),
              CoinCost(cat.cost),
            ]),
          ]),
        ),
      ),
    );
  }
}

class QuickActions extends StatelessWidget {
  const QuickActions({super.key});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final items = [
      ('/mock', 'Mock test', '${Econ.mockCost} coins', 'M'),
      ('/analytics', 'Analytics', 'Your stats', '↗'),
      ('/mistakes', 'Mistakes', '${app.dueMistakes.length} due', '↺'),
      ('/notes', 'Capsules', '3-min reads', '¶'),
      ('/duel', '1v1 Duel', 'Win 200', '⚔'),
      ('/exams', 'Exam hub', 'Dates & PYQs', '▤'),
      ('/streak', 'Streak', 'Calendar', '✦'),
      ('/shop', 'Coin shop', '+50% today', '◎'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.86,
        children: [
          for (final it in items)
            Tap(
              onTap: () => Navigator.of(context).pushNamed(it.$1),
              child: Container(
                decoration: cardDeco(t, r: 14),
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                child: Column(children: [
                  Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(10)),
                    alignment: Alignment.center,
                    child: Text(it.$4, style: F.serif(16, w: FontWeight.w700, c: t.primaryDeep)),
                  ),
                  const SizedBox(height: 6),
                  Text(it.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: F.sans(11, w: FontWeight.w700, c: t.ink)),
                  const SizedBox(height: 1),
                  Text(it.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: F.sans(9, c: t.muted)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}

class _TargetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 100;
    final c = Offset(50 * k, 50 * k);
    final p = Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 0.5 * k;
    canvas.drawCircle(c, 45 * k, p);
    canvas.drawCircle(c, 30 * k, p);
    canvas.drawCircle(c, 15 * k, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => false;
}

class _DashedBorder extends CustomPainter {
  final Color color;
  final double radius;
  _DashedBorder(this.color, this.radius);
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final p = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      for (double d = 0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder o) => o.color != color;
}

class DashedBorder extends _DashedBorder {
  DashedBorder(super.color, super.radius);
}

/// Daily check-in reward. Hidden once claimed.
class _DailyReward extends StatefulWidget {
  const _DailyReward();
  @override
  State<_DailyReward> createState() => _DailyRewardState();
}

class _DailyRewardState extends State<_DailyReward> {
  bool busy = false;

  Future<void> _claim() async {
    setState(() => busy = true);
    try {
      final n = await context.read<AppState>().claimDaily();
      if (mounted && n > 0) context.toast('+$n coins added');
    } on ServerError catch (e) {
      if (mounted) context.toast(e.message);
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (!app.canCheckin) return const SizedBox.shrink();
    final day = (app.nextCheckinStreak - 1) % 7 + 1;
    return _ActionCard(
      leading: const Coin(size: 34),
      title: 'Daily reward · day $day of 7',
      sub: day == 7 ? 'Your 7-day bonus is ready' : 'Claim 7 days in a row for +${Econ.checkinWeekBonus} extra',
      action: busy ? '…' : '+${app.nextCheckinReward}',
      onTap: busy ? null : _claim,
    );
  }
}

/// Shortcut to a quiz on the player's weakest topics. Hidden until there are some.
class _SmartCard extends StatelessWidget {
  const _SmartCard();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final topics = context.watch<AppState>().smartTopics;
    if (topics.isEmpty) return const SizedBox.shrink();
    return _ActionCard(
      leading: Container(
        width: 34, height: 34,
        decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(10)),
        alignment: Alignment.center,
        child: Text('◎', style: F.serif(16, w: FontWeight.w700, c: t.primaryDeep)),
      ),
      title: 'Smart practice',
      sub: topics.map((x) => topicLabels[x] ?? x).join(' · '),
      action: 'Start',
      onTap: () => startSmart(context),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final Widget leading;
  final String title, sub, action;
  final VoidCallback? onTap;
  const _ActionCard({required this.leading, required this.title, required this.sub, required this.action, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Tap(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: cardDeco(t, r: 16),
          child: Row(children: [
            leading,
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                const SizedBox(height: 2),
                Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: F.sans(12, c: t.muted)),
              ]),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(color: t.ink, borderRadius: BorderRadius.circular(999)),
              child: Text(action, style: F.sans(13, w: FontWeight.w700, c: t.paper)),
            ),
          ]),
        ),
      ),
    );
  }
}
