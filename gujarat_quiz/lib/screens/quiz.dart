import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import '../widgets/question_actions.dart';
import 'results.dart';

/// Launch a practice quiz for a category (charges the entry cost after confirmation).
Future<void> startPractice(BuildContext context, String catId) async {
  final cat = catById(catId);
  if (cat.id == 'mock') {
    Navigator.of(context).pushNamed('/mock');
    return;
  }
  final app = context.read<AppState>();
  if (!app.canAfford(cat.cost)) {
    _notEnough(context, cat.cost);
    return;
  }
  final ok = await confirmDialog(context,
      title: cat.name,
      body: '10 questions · 30 seconds each.\nEntry costs ${cat.cost} coins. Earn ${Econ.perCorrect} per correct answer, '
          '+${Econ.perfectBonus} bonus for scoring ${Econ.winThreshold}%+.',
      ok: 'Start · ${cat.cost} coins');
  if (!ok || !context.mounted) return;
  final r = await app.spendItem('practice:${cat.id}', cost: cat.cost, label: 'Practice · ${cat.short}');
  if (!context.mounted) return;
  if (!r.ok) {
    context.toast(r.error!);
    return;
  }
  final qs = await resolveQuestions(r.questionIds) ?? pickQuestions(cat, 10);
  if (!context.mounted) return;
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => QuizScreen(catId: cat.id, kind: 'practice', questions: qs, label: cat.name, sessionId: r.sessionId),
  ));
}

/// Ten questions from the player's weakest topics.
Future<void> startSmart(BuildContext context) async {
  final app = context.read<AppState>();
  final topics = app.smartTopics;
  if (topics.isEmpty) {
    context.toast(app.quizzesTaken == 0 ? 'Play a quiz first, so we know what to focus on.' : 'No weak topics right now. Great work!');
    return;
  }
  if (!app.canAfford(Econ.smartCost)) {
    _notEnough(context, Econ.smartCost);
    return;
  }
  final ok = await confirmDialog(context,
      title: 'Smart practice',
      body: '10 questions on your weakest topics: ${topics.map((t) => topicLabels[t] ?? t).join(', ')}.\nEntry costs ${Econ.smartCost} coins. Earn ${Econ.perCorrect} per correct answer.',
      ok: 'Start · ${Econ.smartCost} coins');
  if (!ok || !context.mounted) return;
  final r = await app.spendItem('smart:${topics.join(',')}', cost: Econ.smartCost, label: 'Smart practice');
  if (!context.mounted) return;
  if (!r.ok) {
    context.toast(r.error!);
    return;
  }
  final qs = await resolveQuestions(r.questionIds) ?? pickQuestions(catById('gpsc'), 10, topics: topics);
  if (!context.mounted) return;
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => QuizScreen(catId: 'gpsc', kind: 'smart', questions: qs, label: 'Smart practice', sessionId: r.sessionId),
  ));
}

/// Free revision of up to 20 saved questions, in random order. No coins or points.
Future<void> startSaved(BuildContext context) async {
  final app = context.read<AppState>();
  final ids = (app.savedQuestions.toList()..shuffle()).take(20).toList();
  await Backend.I.ensureQuestions(ids);
  if (!context.mounted) return;
  final qs = ids.map(qByIdOrNull).whereType<Question>().toList();
  if (qs.isEmpty) {
    context.toast('Couldn\'t load your saved questions. Check your connection.');
    return;
  }
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => QuizScreen(catId: 'gpsc', kind: 'review', questions: qs, label: 'Saved questions'),
  ));
}

/// Maps server-chosen question ids to questions, fetching the ones not on this phone.
Future<List<Question>?> resolveQuestions(List<String>? ids) async {
  if (ids == null) return null;
  await Backend.I.ensureQuestions(ids);
  return ids.map(qByIdOrNull).whereType<Question>().toList();
}

Future<void> startDaily(BuildContext context) async {
  final app = context.read<AppState>();
  if (app.dailyDoneToday) {
    context.toast('You\'ve played today\'s challenge. New one at midnight!');
    return;
  }
  if (!app.canAfford(Econ.dailyEntry)) {
    _notEnough(context, Econ.dailyEntry);
    return;
  }
  final ok = await confirmDialog(context,
      title: 'Daily Challenge',
      body: 'Constitution & Polity · 15 questions · 40 seconds each.\nScore ${Econ.winThreshold}%+ to win ${inr(Econ.bigWin)} coins. One attempt per day.',
      ok: 'Enter · ${Econ.dailyEntry} coins');
  if (!ok || !context.mounted) return;
  final r = await app.spendItem('daily', cost: Econ.dailyEntry, label: 'Daily Challenge entry');
  if (!context.mounted) return;
  if (!r.ok) {
    context.toast(r.error!);
    return;
  }
  final cat = catById('pol');
  final qs = await resolveQuestions(r.questionIds) ?? pickQuestions(cat, 15, topics: const ['polity', 'history', 'gk']);
  if (!context.mounted) return;
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => QuizScreen(catId: 'pol', kind: 'daily', label: 'Daily Challenge', questions: qs, secsPerQ: 40, sessionId: r.sessionId),
  ));
}

void _notEnough(BuildContext context, int need) {
  context.toast('You need $need coins. Top up in the Coin Shop.');
  Navigator.of(context).pushNamed('/shop');
}

class QuizScreen extends StatefulWidget {
  final String catId, kind, label;
  final List<Question> questions;
  final int secsPerQ;
  final String? sessionId; // server-economy quiz session
  const QuizScreen({super.key, required this.catId, required this.kind, required this.questions, required this.label, this.secsPerQ = 30, this.sessionId});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int idx = 0;
  int? selected;
  bool revealed = false;
  final choices = <int?>[];
  late int timeLeft = widget.secsPerQ;
  int totalSecs = 0;
  bool coinPop = false;
  Set<int> eliminated = {};
  Timer? _timer;
  bool submitting = false;

  Question get q => widget.questions[idx];
  int get total => widget.questions.length;

  @override
  void initState() {
    super.initState();
    _tick();
  }

  void _tick() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (revealed) return;
      setState(() {
        timeLeft--;
        totalSecs++;
      });
      if (timeLeft <= 0) reveal(null);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void reveal(int? choice) {
    if (revealed) return;
    setState(() {
      selected = choice;
      revealed = true;
      choices.add(choice);
    });
    if (choice == q.answer && widget.kind != 'review') {
      Future.delayed(const Duration(milliseconds: 150), () => mounted ? setState(() => coinPop = true) : null);
      Future.delayed(const Duration(milliseconds: 1400), () => mounted ? setState(() => coinPop = false) : null);
    }
  }

  Future<void> next() async {
    if (idx + 1 >= total) {
      if (submitting) return;
      setState(() => submitting = true);
      final QuizOutcome outcome;
      try {
        outcome = await context.read<AppState>().finishQuiz(
              catId: widget.catId, kind: widget.kind, questions: widget.questions,
              choices: choices, totalSecs: totalSecs, label: widget.label, sessionId: widget.sessionId,
            );
      } on ServerError catch (e) {
        if (mounted) {
          setState(() => submitting = false);
          context.toast('Couldn\'t submit: ${e.message}. Tap again to retry.');
        }
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ResultsScreen(outcome: outcome, label: widget.label, questions: widget.questions, choices: List.of(choices)),
      ));
    } else {
      setState(() {
        idx++;
        selected = null;
        revealed = false;
        eliminated = {};
        timeLeft = widget.secsPerQ;
      });
    }
  }

  Future<void> hint() async {
    final app = context.read<AppState>();
    if (eliminated.isNotEmpty || revealed) return;
    if (!app.canUseHint()) {
      context.toast('Not enough coins for a hint');
      return;
    }
    if (!await app.useHint()) {
      if (mounted) context.toast('Hint unavailable right now');
      return;
    }
    if (!mounted || revealed) return;
    final wrong = List.generate(q.opts.length, (i) => i).where((i) => i != q.answer).toList()..shuffle(Random());
    setState(() => eliminated = wrong.take(2).toSet());
  }

  Future<bool> _confirmQuit() async {
    if (choices.length == total) return true;
    return confirmDialog(context,
        title: 'Leave this quiz?', body: widget.kind == 'review' ? 'You can start again any time.' : 'Your entry coins won\'t be refunded and progress will be lost.', ok: 'Leave', okColor: context.read<AppState>().t.bad);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final cat = catById(widget.catId);
    final timerColor = timeLeft > widget.secsPerQ / 2 ? t.ok : timeLeft > widget.secsPerQ / 4 ? t.primary : t.bad;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: t.paper,
        body: SafeArea(
          child: Stack(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: Row(children: [
                  IconBtn('←', onTap: () => Navigator.of(context).maybePop()),
                  Expanded(
                    child: Column(children: [
                      Text((const {'smart': 'Smart practice', 'review': 'Saved questions'}[widget.kind] ?? '${cat.short} · ${widget.kind == 'daily' ? 'Daily' : 'Practice'}').toUpperCase(),
                          style: F.sans(10, w: FontWeight.w600, c: t.muted, ls: 1.5)),
                      const SizedBox(height: 2),
                      Text('${(idx + 1).toString().padLeft(2, '0')} / ${total.toString().padLeft(2, '0')}', style: F.mono(14, c: t.ink)),
                    ]),
                  ),
                  CoinPill(amount: app.coins),
                ]),
              ),
              // Progress segments
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: List.generate(total, (i) {
                    final c = i < choices.length
                        ? (choices[i] == widget.questions[i].answer ? t.ok : t.bad)
                        : i == idx
                            ? t.ink
                            : withA(t.ink, 0.08);
                    return Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        margin: EdgeInsets.only(right: i == total - 1 ? 0 : 4),
                        decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: ListView(padding: EdgeInsets.zero, children: [
                  // Timer
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: Row(children: [
                      Ring(
                        size: 44, stroke: 3, value: timeLeft / widget.secsPerQ, color: timerColor, track: t.soft,
                        duration: const Duration(seconds: 1),
                        child: Text('$timeLeft', style: F.mono(13, c: timerColor)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(q.topicLabel.toUpperCase(), style: F.sans(11, w: FontWeight.w600, c: t.muted, ls: 1)),
                          const SizedBox(height: 2),
                          Text(
                            revealed ? (selected == q.answer ? 'Nailed it.' : selected == null ? 'Time\'s up — review below.' : 'Close — review below.') : '${widget.secsPerQ} seconds to answer',
                            style: F.sans(13, c: t.ink),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                  // Question
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(q.q, style: F.serif(22, c: t.ink, ls: -0.3, h: 1.3)),
                      if (q.gu != null) ...[
                        const SizedBox(height: 8),
                        Text(q.gu!, style: F.sans(14, c: t.muted, h: 1.4, italic: true)),
                      ],
                    ]),
                  ),
                  // Options
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(children: [
                      for (var i = 0; i < q.opts.length; i++) _option(t, i),
                    ]),
                  ),
                  if (revealed)
                    Container(
                      margin: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: t.soft, borderRadius: BorderRadius.circular(12),
                        border: Border(left: BorderSide(color: t.primary, width: 3)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('WHY', style: F.sans(11, w: FontWeight.w700, c: t.primary, ls: 1)),
                        const SizedBox(height: 4),
                        Text(q.why, style: F.sans(13, c: t.ink, h: 1.4)),
                      ]),
                    ),
                  if (revealed) Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: QuestionActions(q)),
                ]),
              ),
              // Footer
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                child: !revealed
                    ? Row(children: [
                        Expanded(
                          child: SecondaryBtn(
                            app.hints > 0 ? 'Hint · ${app.hints} left' : '${Econ.hintCost} · Hint',
                            leading: app.hints > 0 ? const Text('💡') : const Coin(size: 14),
                            onTap: eliminated.isEmpty ? hint : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: SecondaryBtn('Skip', onTap: () => reveal(null))),
                      ])
                    : PrimaryBtn(submitting ? 'Submitting…' : idx + 1 >= total ? 'See results →' : 'Next question →', onTap: submitting ? null : next),
              ),
            ]),
            if (coinPop)
              Positioned.fill(
                child: IgnorePointer(
                  child: Align(
                    alignment: const Alignment(0, -0.2),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 1250),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, child) => Transform.translate(
                        offset: Offset(0, -80 * v),
                        child: Opacity(opacity: v < 0.75 ? 1 : (1 - v) * 4, child: Transform.scale(scale: v < 0.25 ? 0.6 + v * 2 : 1, child: child)),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: t.ink, borderRadius: BorderRadius.circular(999),
                          boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 30, offset: Offset(0, 10))],
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const SpinningCoin(size: 24),
                          const SizedBox(width: 8),
                          Text('+${widget.kind == 'daily' ? 'pts' : Econ.perCorrect}', style: F.mono(18, c: t.paper)),
                        ]),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _option(Tk t, int i) {
    var bg = t.card, border = t.line, color = t.ink;
    var w = FontWeight.w500;
    final isAns = i == q.answer, isSel = i == selected;
    final gone = eliminated.contains(i) && !revealed;
    if (revealed) {
      if (isAns) {
        bg = withA(t.ok, 0.1); border = t.ok; color = t.ok; w = FontWeight.w600;
      } else if (isSel) {
        bg = withA(t.bad, 0.1); border = t.bad; color = t.bad; w = FontWeight.w600;
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: gone ? 0.3 : 1,
        child: Tap(
          onTap: revealed || gone ? null : () => reveal(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: cardDeco(t, r: 14, bg: bg, border: border, bw: 1.5),
            child: Row(children: [
              Container(
                width: 28, height: 28,
                decoration: BoxDecoration(
                  color: revealed && isAns ? t.ok : revealed && isSel ? t.bad : t.soft,
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(String.fromCharCode(65 + i),
                    style: F.mono(13, c: revealed && (isAns || isSel) ? Colors.white : t.ink)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(q.opts[i],
                    style: F.sans(15, w: w, c: color).copyWith(decoration: gone ? TextDecoration.lineThrough : null)),
              ),
              if (revealed && isAns) Text('✓', style: TextStyle(fontSize: 16, color: t.ok)),
              if (revealed && isSel && !isAns) Text('✕', style: TextStyle(fontSize: 16, color: t.bad)),
            ]),
          ),
        ),
      ),
    );
  }
}
