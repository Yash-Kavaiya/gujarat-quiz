import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../data/content.dart';
import '../data/questions.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'live_duel.dart';

/// 1v1 duel. Opponents are simulated locally (bot with ELO-based accuracy) until
/// a realtime backend is connected — see README.
class DuelScreen extends StatefulWidget {
  const DuelScreen({super.key});
  @override
  State<DuelScreen> createState() => _DuelScreenState();
}

enum _Phase { invite, waiting, match, done }

class _DuelScreenState extends State<DuelScreen> {
  static const nQ = 10, secs = 20;
  final rng = Random();
  _Phase phase = _Phase.invite;
  Friend? opp;
  List<Question> qs = [];
  int idx = 0, my = 0, their = 0, timeLeft = secs;
  int? myPick, oppPick;
  int? oppAnswerAt; // seconds-left when bot locks
  bool revealed = false;
  final picks = <int?>[];
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void challenge(Friend f) {
    final app = context.read<AppState>();
    // Computer matches are free practice when the server economy is on.
    if (!app.server && !app.spend(Econ.duelStake, '1v1 Duel stake · ${f.name}')) {
      context.toast('You need ${Econ.duelStake} coins to duel.');
      return;
    }
    setState(() {
      opp = f;
      phase = _Phase.waiting;
    });
    _timer = Timer(Duration(milliseconds: 1800 + rng.nextInt(1400)), () {
      if (!mounted) return;
      qs = pickQuestions(catById('gpsc'), nQ);
      setState(() => phase = _Phase.match);
      _startQ();
    });
  }

  void cancelWaiting() {
    _timer?.cancel();
    final app = context.read<AppState>();
    if (!app.server) app.earn(Econ.duelStake, 'Duel cancelled · refund');
    setState(() => phase = _Phase.invite);
  }

  double get _oppAccuracy => (0.45 + (opp!.elo - 1200) / 1000).clamp(0.35, 0.85);

  void _startQ() {
    myPick = null;
    oppPick = null;
    revealed = false;
    timeLeft = secs;
    oppAnswerAt = secs - (3 + rng.nextInt(14));
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || revealed) return;
      setState(() {
        timeLeft--;
        if (oppPick == null && timeLeft <= oppAnswerAt!) _botPick();
      });
      if (timeLeft <= 0) {
        if (oppPick == null) setState(_botPick);
        _reveal();
      } else if (myPick != null && oppPick != null) {
        _reveal();
      }
    });
  }

  void _botPick() {
    final q = qs[idx];
    if (rng.nextDouble() < _oppAccuracy) {
      oppPick = q.answer;
    } else {
      final wrong = List.generate(q.opts.length, (i) => i).where((i) => i != q.answer).toList();
      oppPick = wrong[rng.nextInt(wrong.length)];
    }
  }

  void pick(int i) {
    if (myPick != null || revealed) return;
    HapticFeedback.selectionClick();
    setState(() => myPick = i);
    if (oppPick != null) _reveal();
  }

  void _reveal() {
    if (revealed) return;
    final q = qs[idx];
    setState(() {
      revealed = true;
      if (myPick == q.answer) my++;
      if (oppPick == q.answer) their++;
      picks.add(myPick);
    });
  }

  void next() {
    if (idx + 1 >= nQ) {
      _timer?.cancel();
      final app = context.read<AppState>();
      app.settleDuel(won: my > their, draw: my == their, opponent: opp!.name);
      app.finishQuiz(catId: 'gpsc', kind: 'duel', questions: qs, choices: picks, totalSecs: nQ * secs, label: '1v1 Duel');
      setState(() => phase = _Phase.done);
    } else {
      setState(() => idx++);
      _startQ();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    switch (phase) {
      case _Phase.invite:
        return _invite(t);
      case _Phase.waiting:
        return _waiting(t);
      case _Phase.match:
        return _match(t);
      case _Phase.done:
        return _done(t);
    }
  }

  Widget _invite(Tk t) {
    final app = context.watch<AppState>();
    return Scaffold(
      backgroundColor: t.paper,
      body: SafeArea(
        bottom: false,
        child: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
          TopBar(onBack: () => Navigator.pop(context)),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Headline(eyebrow: '1 vs 1', line1: 'Bring a friend.', accent: 'Settle it.', size: 32),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            padding: const EdgeInsets.all(16),
            decoration: cardDeco(t),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('MATCH SETTINGS', style: F.eyebrow(t, size: 10)),
              const SizedBox(height: 6),
              _setting(t, 'Category', const Text('GPSC GS · Mixed')),
              _setting(t, 'Questions', const Text('$nQ Qs · ${secs}s each')),
              _setting(t, 'Stakes', Row(mainAxisSize: MainAxisSize.min, children: [
                const Coin(size: 14), const SizedBox(width: 4), Text('${Econ.duelStake} each · ${Econ.duelStake * 2} winner'),
              ])),
              _setting(t, 'Your record', Text('${app.duelWins}W – ${app.duelLosses}L · ${app.elo} ELO'), last: true),
            ]),
          ),
          SectionTitle(app.server ? 'Practice vs computer (free)' : 'Challenge a friend'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              for (final f in friends)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: cardDeco(t, r: 14),
                  child: Row(children: [
                    Stack(children: [
                      Avatar(initials: f.initials, size: 40),
                      if (f.online)
                        Positioned(
                          bottom: 0, right: 0,
                          child: Container(width: 12, height: 12, decoration: BoxDecoration(shape: BoxShape.circle, color: t.ok, border: Border.all(color: t.card, width: 2))),
                        ),
                    ]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(f.name, style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                        const SizedBox(height: 2),
                        Text('${f.online ? 'Online now' : 'Last seen 2h ago'} · ${f.city} · ${f.elo}', style: F.sans(11, c: t.muted)),
                      ]),
                    ),
                    Tap(
                      onTap: f.online ? () => challenge(f) : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(color: f.online ? t.ink : t.soft, borderRadius: BorderRadius.circular(999)),
                        child: Text('Challenge', style: F.sans(12, w: FontWeight.w700, c: f.online ? t.paper : t.muted)),
                      ),
                    ),
                  ]),
                ),
            ]),
          ),
          const _LiveCard(),
        ]),
      ),
    );
  }

  Widget _setting(Tk t, String label, Widget value, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: t.line))),
        child: Row(children: [
          Text(label, style: F.sans(13, c: t.muted)),
          const Spacer(),
          DefaultTextStyle(style: F.sans(13, w: FontWeight.w600, c: t.ink), child: value),
        ]),
      );

  Widget _waiting(Tk t) {
    final app = context.read<AppState>();
    final bg = t.dark ? const Color(0xFF0B0A0E) : t.ink;
    return Scaffold(
      backgroundColor: bg,
      body: Stack(children: [
        const Positioned.fill(child: DotGrid(opacity: 0.05)),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('WAITING FOR OPPONENT', style: F.sans(10, w: FontWeight.w700, c: withA(Colors.white, 0.6), ls: 3)),
            const SizedBox(height: 14),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Avatar(initials: app.initials, size: 84),
              const SizedBox(width: 24),
              Text('vs', style: F.serif(32, w: FontWeight.w600, c: t.primary, italic: true)),
              const SizedBox(width: 24),
              _Pulse(child: Container(
                width: 84, height: 84,
                decoration: BoxDecoration(shape: BoxShape.circle, color: withA(Colors.white, 0.12), border: Border.all(color: withA(Colors.white, 0.4), width: 2)),
                alignment: Alignment.center,
                child: Text('?', style: F.serif(30, w: FontWeight.w700, c: Colors.white)),
              )),
            ]),
            const SizedBox(height: 32),
            Text('${opp!.name} is joining…', style: F.serif(22, c: Colors.white)),
            const SizedBox(height: 8),
            Text('$nQ Qs · ${secs}s · ${Econ.duelStake} coins each', style: F.sans(13, c: withA(Colors.white, 0.6))),
            const SizedBox(height: 40),
            SecondaryBtn('Cancel match', bg: withA(Colors.white, 0.1), fg: Colors.white, border: withA(Colors.white, 0.2),
                pad: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), fontSize: 13, onTap: cancelWaiting),
          ]),
        ),
      ]),
    );
  }

  Widget _match(Tk t) {
    final app = context.read<AppState>();
    final q = qs[idx];
    final darkBar = t.dark ? t.card : t.ink;
    final lead = my + their == 0 ? 0.5 : my / (my + their);
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: t.paper,
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: darkBar, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    _player(t, 'You', app.initials, '${app.elo} ELO', true, false),
                    const Spacer(),
                    Column(children: [
                      Text('Q ${idx + 1}/$nQ', style: F.mono(11, w: FontWeight.w500, c: withA(Colors.white, 0.6), ls: 1)),
                      Text('$my–$their', style: F.serif(22, w: FontWeight.w600, c: Colors.white)),
                    ]),
                    const Spacer(),
                    _player(t, opp!.name, opp!.initials, '${opp!.elo} ELO', false, true),
                  ]),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 6,
                    child: Row(children: [
                      Expanded(flex: (lead * 1000).round().clamp(1, 999), child: Container(color: t.primary)),
                      Expanded(flex: ((1 - lead) * 1000).round().clamp(1, 999), child: Container(color: t.bad)),
                    ]),
                  ),
                ),
              ]),
            ),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: timeLeft <= 8 ? t.bad : (t.dark ? t.card : t.ink), borderRadius: BorderRadius.circular(999)),
                child: Text('⏱ 0:${timeLeft.toString().padLeft(2, '0')}', style: F.mono(14, c: Colors.white)),
              ),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(24, 20, 24, 0), children: [
                Text(q.topicLabel.toUpperCase(), style: F.eyebrow(t, size: 10)),
                const SizedBox(height: 8),
                Text(q.q, style: F.serif(22, c: t.ink, ls: -0.3, h: 1.3)),
                const SizedBox(height: 18),
                for (var i = 0; i < q.opts.length; i++) _opt(t, q, i),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Row(children: [
                Expanded(
                  child: Text(
                    revealed
                        ? (myPick == q.answer ? 'Correct! +1 for you.' : 'Answer: ${q.opts[q.answer]}')
                        : myPick != null
                            ? 'Locked. Waiting for ${opp!.name}…'
                            : oppPick != null
                                ? '${opp!.name} has locked an answer!'
                                : 'Pick fast — both lock, then reveal.',
                    style: F.sans(12, c: t.muted),
                  ),
                ),
                if (revealed) PrimaryBtn(idx + 1 >= nQ ? 'Finish →' : 'Next →', fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), onTap: next),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _opt(Tk t, Question q, int i) {
    final me = myPick == i, op = revealed && oppPick == i;
    var bg = t.card, bd = t.line;
    if (revealed && i == q.answer) {
      bg = withA(t.ok, 0.12);
      bd = t.ok;
    } else if (me) {
      bg = withA(t.primary, 0.13);
      bd = t.primary;
    } else if (op) {
      bg = withA(t.bad, 0.08);
      bd = t.bad;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Tap(
        onTap: () => pick(i),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: cardDeco(t, r: 14, bg: bg, border: bd, bw: 1.5),
          child: Row(children: [
            Container(
              width: 26, height: 26,
              decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(8)),
              alignment: Alignment.center,
              child: Text(String.fromCharCode(65 + i), style: F.mono(12, c: t.muted)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(q.opts[i], style: F.sans(14, w: FontWeight.w500, c: t.ink))),
            if (me) _chip('You', t.primary),
            if (op) ...[const SizedBox(width: 4), _chip(opp!.initials, t.bad)],
          ]),
        ),
      ),
    );
  }

  Widget _chip(String l, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(999)),
        child: Text(l, style: F.mono(10, c: Colors.white)),
      );

  Widget _player(Tk t, String name, String initials, String sub, bool primary, bool right) {
    final av = Container(
      width: 32, height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: primary ? LinearGradient(colors: [t.primary, t.primaryDeep]) : null,
        color: primary ? null : withA(Colors.white, 0.18),
      ),
      alignment: Alignment.center,
      child: Text(initials, style: F.serif(12, w: FontWeight.w700, c: Colors.white)),
    );
    final txt = Column(crossAxisAlignment: right ? CrossAxisAlignment.end : CrossAxisAlignment.start, children: [
      Text(name, style: F.sans(12, w: FontWeight.w600, c: Colors.white)),
      Text(sub, style: F.sans(10, c: withA(Colors.white, 0.6))),
    ]);
    return Row(children: right ? [txt, const SizedBox(width: 8), av] : [av, const SizedBox(width: 8), txt]);
  }

  Widget _done(Tk t) {
    final won = my > their, draw = my == their;
    return Scaffold(
      backgroundColor: t.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Spacer(),
            Text(draw ? 'DRAW' : won ? 'VICTORY' : 'DEFEAT', textAlign: TextAlign.center, style: F.eyebrow(t, c: won ? t.ok : draw ? t.muted : t.bad, ls: 3)),
            const SizedBox(height: 10),
            Text('$my – $their', textAlign: TextAlign.center, style: F.serif(72, w: FontWeight.w600, c: t.ink, ls: -3)),
            const SizedBox(height: 8),
            Text(
              draw ? 'Stakes refunded. Rematch?' : won ? 'You beat ${opp!.name}. +${Econ.duelStake * 2} coins.' : '${opp!.name} took this one. Missed questions are in your Mistakes deck.',
              textAlign: TextAlign.center, style: F.sans(15, c: t.muted, h: 1.5),
            ),
            if (won) ...[const SizedBox(height: 24), const Center(child: Floating(child: Coin(size: 90, glow: true)))],
            const Spacer(),
            Row(children: [
              Expanded(child: SecondaryBtn('Done', onTap: () => Navigator.pop(context))),
              const SizedBox(width: 10),
              Expanded(child: PrimaryBtn('Rematch →', onTap: () {
                setState(() {
                  idx = 0;
                  picks.clear();
                  my = 0;
                  their = 0;
                });
                challenge(opp!);
              })),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  final Widget child;
  const _Pulse({required this.child});
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: Tween(begin: 0.9, end: 1.05).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)), child: widget.child);
}

/// Play a real friend: create a room (share the code) or join one.
class _LiveCard extends StatefulWidget {
  const _LiveCard();
  @override
  State<_LiveCard> createState() => _LiveCardState();
}

class _LiveCardState extends State<_LiveCard> {
  final code = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => busy = true);
    await f();
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Text('🔗', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Play a friend live', style: F.sans(13, w: FontWeight.w600, c: t.ink)),
              const SizedBox(height: 2),
              Text(app.server ? 'Create a room and share the code, or join theirs' : 'Live rooms turn on once the server is connected', style: F.sans(11, c: t.muted)),
            ]),
          ),
        ]),
        if (app.server) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: PrimaryBtn(busy ? '…' : 'Create room', fontSize: 13, pad: const EdgeInsets.symmetric(vertical: 11), onTap: busy ? null : () => _run(() => LiveDuelScreen.create(context)))),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: cardDeco(t, r: 12),
                child: TextField(
                  controller: code,
                  textCapitalization: TextCapitalization.characters,
                  style: F.mono(14, c: t.ink),
                  decoration: InputDecoration(border: InputBorder.none, hintText: 'Room code', hintStyle: F.sans(13, c: t.muted)),
                  onSubmitted: (_) => _run(() => LiveDuelScreen.join(context, code.text)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SecondaryBtn('Join', compact: true, fontSize: 13, pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                onTap: busy ? null : () => _run(() => LiveDuelScreen.join(context, code.text))),
          ]),
        ],
      ]),
    );
  }
}
