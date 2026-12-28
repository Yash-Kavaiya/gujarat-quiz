import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'quiz.dart' show resolveQuestions;

/// Live 1v1 against a real person, synced through Firestore `duels/{CODE}`.
/// Stakes, grading and payout happen in Cloud Functions (create/join/settle/cancelDuel).
class LiveDuelScreen extends StatefulWidget {
  final String code;
  final bool host;
  const LiveDuelScreen({super.key, required this.code, required this.host});

  /// Creates a room and opens it.
  static Future<void> create(BuildContext context) async {
    try {
      final r = await Backend.I.call('createDuel');
      if (!context.mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => LiveDuelScreen(code: r['code'] as String, host: true)));
    } on ServerError catch (e) {
      if (context.mounted) context.toast(e.message);
    }
  }

  static Future<void> join(BuildContext context, String code) async {
    final c = code.trim().toUpperCase();
    if (c.isEmpty) return;
    try {
      await Backend.I.call('joinDuel', {'code': c});
      if (!context.mounted) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => LiveDuelScreen(code: c, host: false)));
    } on ServerError catch (e) {
      if (context.mounted) context.toast(e.message);
    }
  }

  @override
  State<LiveDuelScreen> createState() => _LiveDuelScreenState();
}

class _LiveDuelScreenState extends State<LiveDuelScreen> {
  StreamSubscription? _sub;
  Map<String, dynamic>? doc;
  List<Question> qs = [];
  int idx = 0, timeLeft = 20;
  bool revealed = false, settling = false;
  Timer? _timer;
  int grace = 0;
  Map<String, dynamic>? result;
  String? error;

  String get me => Backend.I.user!.uid;
  String get status => doc?['status'] as String? ?? 'waiting';
  Map<String, dynamic>? get opp {
    final h = doc?['host'] as Map?, g = doc?['guest'] as Map?;
    if (h != null && h['uid'] != me) return Map<String, dynamic>.from(h);
    if (g != null && g['uid'] != me) return Map<String, dynamic>.from(g);
    return null;
  }

  Map<String, dynamic> answersOf(String? uid) => uid == null ? {} : Map<String, dynamic>.from((doc?['answers'] as Map?)?[uid] as Map? ?? {});
  int? myPick(int i) => (answersOf(me)['$i'] as num?)?.toInt();
  int? oppPick(int i) => (answersOf(opp?['uid'] as String?)['$i'] as num?)?.toInt();

  int scoreOf(int? Function(int) pick, {required bool onlyRevealed}) {
    var n = 0;
    final upto = onlyRevealed ? (revealed ? idx + 1 : idx) : qs.length;
    for (var i = 0; i < upto && i < qs.length; i++) {
      if (pick(i) == qs[i].answer) n++;
    }
    return n;
  }

  @override
  void initState() {
    super.initState();
    _sub = Backend.I.duelStream(widget.code).listen(_onDoc, onError: (e) => setState(() => error = '$e'));
  }

  Future<void> _onDoc(Map<String, dynamic>? d) async {
    if (d == null) return;
    final wasWaiting = status == 'waiting';
    doc = d;
    if (qs.isEmpty && d['questionIds'] is List) {
      final ids = List<String>.from(d['questionIds']);
      final loaded = await resolveQuestions(ids) ?? [];
      if (!mounted) return;
      if (loaded.length != ids.length) {
        // Both players must see the same questions in the same places.
        setState(() => error = 'Couldn\'t load this match\'s questions. Check your connection and join again.');
        return;
      }
      qs = loaded;
    }
    if (d['status'] == 'done' && d['result'] != null) result = Map<String, dynamic>.from(d['result']);
    if (wasWaiting && d['status'] == 'active') _startQ();
    if (status == 'active' && !revealed && myPick(idx) != null && oppPick(idx) != null) _reveal();
    if (status == 'active' && idx >= qs.length - 1 && revealed) _trySettle();
    if (mounted) setState(() {});
  }

  void _startQ() {
    revealed = false;
    timeLeft = (doc?['perQ'] as num?)?.toInt() ?? 20;
    grace = 0;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (revealed) return;
      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
        } else {
          grace++;
        }
      });
      if (timeLeft == 0 && myPick(idx) == null) _pick(-1);
      // Opponent gets a few seconds of grace for network lag, then we move on.
      if (timeLeft == 0 && grace >= 4) _reveal();
    });
  }

  Future<void> _pick(int i) async {
    if (myPick(idx) != null || revealed || status != 'active') return;
    HapticFeedback.selectionClick();
    // optimistic local update
    final answers = Map<String, dynamic>.from(doc!['answers'] as Map? ?? {});
    answers[me] = {...answersOf(me), '$idx': i};
    setState(() => doc = {...doc!, 'answers': answers});
    try {
      await Backend.I.submitDuelAnswer(widget.code, idx, i);
    } catch (e) {
      if (mounted) context.toast('Connection problem — answer not sent');
    }
    if (oppPick(idx) != null) _reveal();
  }

  void _reveal() {
    if (revealed) return;
    final q = qs[idx];
    if (myPick(idx) != null && myPick(idx) != q.answer) context.read<AppState>().recordWrong(q.id);
    setState(() => revealed = true);
    if (idx >= qs.length - 1) _trySettle();
  }

  void _next() {
    if (idx + 1 >= qs.length) return;
    setState(() => idx++);
    _startQ();
  }

  Future<void> _trySettle() async {
    if (settling || result != null) return;
    settling = true;
    try {
      final r = await Backend.I.call('settleDuel', {'code': widget.code});
      if (mounted) setState(() => result = r);
    } on ServerError catch (e) {
      // Opponent still playing — the doc listener will retry when their answers arrive.
      debugPrint('settle: ${e.message}');
      Future.delayed(const Duration(seconds: 8), () {
        settling = false;
        if (mounted && result == null) _trySettle();
      });
      return;
    }
    settling = false;
  }

  Future<void> _cancel() async {
    try {
      await Backend.I.call('cancelDuel', {'code': widget.code});
    } on ServerError catch (e) {
      if (mounted) context.toast(e.message);
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (error != null) return _shell(t, Center(child: Text(error!, style: F.sans(14, c: t.bad))));
    if (doc == null || (status == 'active' && qs.isEmpty)) return _shell(t, const Center(child: CircularProgressIndicator()));
    if (status == 'cancelled') return _shell(t, Center(child: Text('Room closed.', style: F.serif(22, c: t.ink))));
    if (result != null) return _done(t);
    if (status == 'waiting') return _waiting(t);
    return _match(t);
  }

  Widget _shell(Tk t, Widget child) => Scaffold(backgroundColor: t.paper, body: SafeArea(child: Stack(children: [
        child,
        Positioned(left: 16, top: 8, child: IconBtn('←', onTap: () => Navigator.maybePop(context))),
      ])));

  Widget _waiting(Tk t) {
    final app = context.read<AppState>();
    final bg = t.dark ? const Color(0xFF0B0A0E) : t.ink;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bg,
        body: Stack(children: [
          const Positioned.fill(child: DotGrid(opacity: 0.05)),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('SHARE THIS ROOM CODE', style: F.sans(10, w: FontWeight.w700, c: withA(Colors.white, 0.6), ls: 3)),
                const SizedBox(height: 14),
                Tap(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: widget.code));
                    context.toast('Code copied');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                    decoration: BoxDecoration(color: withA(Colors.white, 0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: withA(Colors.white, 0.3))),
                    child: Text(widget.code, style: F.mono(36, c: Colors.white, ls: 6)),
                  ),
                ),
                const SizedBox(height: 28),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Avatar(initials: app.initials, size: 72),
                  const SizedBox(width: 20),
                  Text('vs', style: F.serif(28, w: FontWeight.w600, c: t.primary, italic: true)),
                  const SizedBox(width: 20),
                  Container(
                    width: 72, height: 72,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: withA(Colors.white, 0.12), border: Border.all(color: withA(Colors.white, 0.4), width: 2)),
                    alignment: Alignment.center,
                    child: Text('?', style: F.serif(26, w: FontWeight.w700, c: Colors.white)),
                  ),
                ]),
                const SizedBox(height: 24),
                Text('Waiting for your friend to join…', style: F.serif(20, c: Colors.white)),
                const SizedBox(height: 8),
                Text('10 Qs · 20s each · ${Econ.duelStake} coins each, winner takes ${Econ.duelStake * 2}', textAlign: TextAlign.center, style: F.sans(13, c: withA(Colors.white, 0.6))),
                const SizedBox(height: 28),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  SecondaryBtn('Share invite', compact: true, bg: const Color(0xFF25D366), fg: Colors.white, border: Colors.transparent,
                      onTap: () => SharePlus.instance.share(ShareParams(text: 'Duel me on Gujarat Quiz! Open 1v1 Duel → Join room → ${widget.code}'))),
                  const SizedBox(width: 10),
                  SecondaryBtn('Cancel & refund', compact: true, bg: withA(Colors.white, 0.1), fg: Colors.white, border: withA(Colors.white, 0.2), onTap: _cancel),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _match(Tk t) {
    final app = context.read<AppState>();
    final q = qs[idx];
    final o = opp;
    final my = scoreOf(myPick, onlyRevealed: true), their = scoreOf(oppPick, onlyRevealed: true);
    final lead = my + their == 0 ? 0.5 : my / (my + their);
    final darkBar = t.dark ? t.card : t.ink;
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
                    Avatar(initials: app.initials, size: 32),
                    const SizedBox(width: 8),
                    Text('You', style: F.sans(12, w: FontWeight.w600, c: Colors.white)),
                    const Spacer(),
                    Column(children: [
                      Text('Q ${idx + 1}/${qs.length} · LIVE', style: F.mono(11, w: FontWeight.w500, c: withA(Colors.white, 0.6), ls: 1)),
                      Text('$my–$their', style: F.serif(22, w: FontWeight.w600, c: Colors.white)),
                    ]),
                    const Spacer(),
                    Text('${o?['name'] ?? 'Friend'}', style: F.sans(12, w: FontWeight.w600, c: Colors.white)),
                    const SizedBox(width: 8),
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: withA(Colors.white, 0.18)),
                      alignment: Alignment.center,
                      child: Text('${o?['name'] ?? '?'}'.substring(0, 1).toUpperCase(), style: F.serif(12, w: FontWeight.w700, c: Colors.white)),
                    ),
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
                        ? (myPick(idx) == q.answer ? 'Correct! +1 for you.' : 'Answer: ${q.opts[q.answer]}')
                        : myPick(idx) != null
                            ? 'Locked. Waiting for ${o?['name'] ?? 'your friend'}…'
                            : oppPick(idx) != null
                                ? '${o?['name'] ?? 'Your friend'} has locked an answer!'
                                : 'Pick fast — both lock, then reveal.',
                    style: F.sans(12, c: t.muted),
                  ),
                ),
                if (revealed && idx + 1 < qs.length)
                  PrimaryBtn('Next →', compact: true, fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), onTap: _next),
                if (revealed && idx + 1 >= qs.length)
                  Text('Finalising…', style: F.sans(12, w: FontWeight.w600, c: t.primary)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _opt(Tk t, Question q, int i) {
    final me = myPick(idx) == i, op = revealed && oppPick(idx) == i;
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
        onTap: () => _pick(i),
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
            if (op) ...[const SizedBox(width: 4), _chip('${opp?['name'] ?? 'Opp'}'.substring(0, 2).toUpperCase(), t.bad)],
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

  Widget _done(Tk t) {
    final scores = Map<String, dynamic>.from(result!['scores'] as Map? ?? {});
    final my = (scores[me] as num?)?.toInt() ?? 0;
    final oppUid = opp?['uid'] as String?;
    final their = (scores[oppUid] as num?)?.toInt() ?? 0;
    final draw = result!['draw'] == true;
    final won = result!['winner'] == me;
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
              draw ? 'Stakes refunded.' : won ? 'You beat ${opp?['name'] ?? 'your friend'}. +${Econ.duelStake * 2} coins.' : '${opp?['name'] ?? 'Your friend'} took this one. Missed questions are in your Mistakes deck.',
              textAlign: TextAlign.center, style: F.sans(15, c: t.muted, h: 1.5),
            ),
            if (won) ...[const SizedBox(height: 24), const Center(child: Floating(child: Coin(size: 90, glow: true)))],
            const Spacer(),
            PrimaryBtn('Done', onTap: () => Navigator.pop(context)),
          ]),
        ),
      ),
    );
  }
}
