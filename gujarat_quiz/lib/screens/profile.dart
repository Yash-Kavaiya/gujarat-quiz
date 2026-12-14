import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'referral.dart';
import 'shell.dart';

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${d.day}/${d.month}/${d.year}';
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final txns = app.txns.take(20).toList();
    return GqPage(children: [
      // Coin vault
      Container(
        margin: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(colors: [t.primary, t.primaryDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
        child: Stack(children: [
          Positioned(
            right: -30, top: -30,
            child: Opacity(
              opacity: 0.15,
              child: Container(width: 160, height: 160, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('COIN BALANCE', style: F.sans(11, w: FontWeight.w700, c: withA(Colors.white, 0.8), ls: 2)),
              const SizedBox(height: 6),
              Row(children: [
                const Coin(size: 42),
                const SizedBox(width: 12),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: app.coins.toDouble()),
                      duration: const Duration(milliseconds: 700),
                      builder: (_, v, _) => Text(inr(v.round()), style: F.serif(48, w: FontWeight.w600, c: Colors.white, ls: -1.5, h: 1)),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Tap(
                  onTap: () => showReferral(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: withA(Colors.white, 0.15), borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: withA(Colors.white, 0.4)),
                    ),
                    child: Text('Earn more', style: F.sans(13, w: FontWeight.w600, c: Colors.white)),
                  ),
                ),
                Tap(
                  onTap: () => Navigator.of(context).pushNamed('/shop'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                    child: Text('Buy coin pack →', style: F.sans(13, w: FontWeight.w700, c: t.primaryDeep)),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
      // Inventory strip
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: Row(children: [
          Expanded(child: _Inv('💡', '${app.hints}', 'Hints')),
          const SizedBox(width: 8),
          Expanded(child: _Inv('❄', '${app.freezes}', 'Freezes')),
          const SizedBox(width: 8),
          Expanded(child: _Inv('⚔', '${app.duelWins}–${app.duelLosses}', 'Duels')),
          const SizedBox(width: 8),
          Expanded(child: _Inv('★', app.pro ? 'PRO' : 'Free', 'Plan')),
        ]),
      ),
      // Menu
      Container(
        margin: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        decoration: cardDeco(t),
        child: Column(children: [
          _MenuRow('↗', 'Analytics', 'Predicted score & topic mastery', '/analytics'),
          _MenuRow('✦', 'Streak calendar', '${app.streak}-day streak · best ${app.longestStreak}', '/streak'),
          _MenuRow('↺', 'Mistakes deck', '${app.dueMistakes.length} cards due', '/mistakes'),
          _MenuRow('◔', 'Inbox', app.unreadCount > 0 ? '${app.unreadCount} unread' : 'All caught up', '/notifs'),
          _MenuRow('⚙', 'Settings', 'Theme, name, reset', '/settings', last: true),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
        child: Text('Recent activity', style: F.serif(20, w: FontWeight.w600, c: t.ink)),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        clipBehavior: Clip.antiAlias,
        decoration: cardDeco(t),
        child: txns.isEmpty
            ? Padding(padding: const EdgeInsets.all(20), child: Text('No activity yet.', style: F.sans(13, c: t.muted)))
            : Column(children: [
                for (var i = 0; i < txns.length; i++) _TxnRow(txns[i], last: i == txns.length - 1),
              ]),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Center(child: Tap(onTap: () => goTab(context, 0), child: Text('Back to Home', style: F.sans(13, w: FontWeight.w600, c: t.primary)))),
      ),
    ]);
  }
}

class _Inv extends StatelessWidget {
  final String icon, value, label;
  const _Inv(this.icon, this.value, this.label);
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: cardDeco(t, r: 14),
      child: Column(children: [
        Text(icon, style: TextStyle(fontSize: 14, color: t.primaryDeep)),
        const SizedBox(height: 2),
        Text(value, style: F.serif(17, w: FontWeight.w600, c: t.ink)),
        Text(label.toUpperCase(), style: F.sans(9, w: FontWeight.w600, c: t.muted, ls: 0.5)),
      ]),
    );
  }
}

class _MenuRow extends StatelessWidget {
  final String glyph, title, sub, route;
  final bool last;
  const _MenuRow(this.glyph, this.title, this.sub, this.route, {this.last = false});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Tap(
      onTap: () => Navigator.of(context).pushNamed(route),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: t.line))),
        child: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(10)),
            alignment: Alignment.center,
            child: Text(glyph, style: F.serif(15, w: FontWeight.w700, c: t.primaryDeep)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: F.sans(14, w: FontWeight.w600, c: t.ink)),
              Text(sub, style: F.sans(11, c: t.muted)),
            ]),
          ),
          Text('›', style: F.sans(18, c: t.muted)),
        ]),
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  final Txn x;
  final bool last;
  const _TxnRow(this.x, {this.last = false});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final neutral = x.delta == 0;
    final pos = x.delta > 0;
    final c = neutral ? t.muted : pos ? t.ok : t.bad;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: x.big ? t.soft : null,
        border: last ? null : Border(bottom: BorderSide(color: t.line)),
      ),
      child: Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(color: withA(c, 0.1), borderRadius: BorderRadius.circular(10)),
          alignment: Alignment.center,
          child: Text(neutral ? '★' : pos ? '+' : '−', style: F.mono(15, c: c)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(x.label, style: F.sans(14, w: FontWeight.w600, c: t.ink)),
            const SizedBox(height: 2),
            Text(timeAgo(x.at), style: F.sans(11, c: t.muted)),
          ]),
        ),
        Text(neutral ? 'Purchased' : '${pos ? '+' : '−'}${inr(x.delta.abs())}', style: F.mono(x.big ? 18 : 15, c: c)),
      ]),
    );
  }
}
