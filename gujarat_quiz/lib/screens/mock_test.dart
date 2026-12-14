import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import 'quiz.dart' show resolveQuestions;
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'results.dart';

/// Entry gate: explains the paper and charges the fee (free for Pro).
class MockTestScreen extends StatelessWidget {
  const MockTestScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final (paper, _) = buildMockPaper();
    final n = paper.length;
    final mins = (n * 72 / 60).round();
    return Scaffold(
      backgroundColor: t.paper,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Align(alignment: Alignment.centerLeft, child: IconBtn('←', onTap: () => Navigator.pop(context))),
            const SizedBox(height: 20),
            const Headline(eyebrow: 'GPSC Mock Test · Paper I', line1: 'Full-length.', accent: 'Exam conditions.', size: 34),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: cardDeco(t),
              child: Column(children: [
                _kv(t, 'Questions', '$n across ${mockSections.length} sections'),
                _kv(t, 'Duration', '$mins minutes'),
                _kv(t, 'Marking', '+2 correct · −0.66 wrong · 0 skipped'),
                _kv(t, 'Prize', 'Score ${Econ.winThreshold}%+ → ${inr(Econ.bigWin)} coins'),
                _kv(t, 'Entry', app.pro ? 'Free with Pro' : '${Econ.mockCost} coins', last: true),
              ]),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in mockSections.keys)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: cardDeco(t, r: 8),
                  child: Text(s, style: F.sans(11, w: FontWeight.w600, c: t.muted)),
                ),
            ]),
            const Spacer(),
            PrimaryBtn(
              app.pro ? 'Start mock →' : 'Start · ${Econ.mockCost} coins →',
              leading: app.pro ? null : const Coin(size: 16),
              onTap: () async {
                final r = await app.spendItem('mock', cost: app.pro ? 0 : Econ.mockCost, label: 'GPSC Mock Test');
                if (!context.mounted) return;
                if (!r.ok) {
                  context.toast(r.error!);
                  if (r.error!.contains('coins')) Navigator.of(context).pushNamed('/shop');
                  return;
                }
                final qs = await resolveQuestions(r.questionIds);
                if (!context.mounted) return;
                Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => MockExam(questions: qs, sessionId: r.sessionId)));
              },
            ),
          ]),
        ),
      ),
    );
  }

  Widget _kv(Tk t, String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: t.line))),
        child: Row(children: [
          Text(k, style: F.sans(13, c: t.muted)),
          const SizedBox(width: 12),
          Expanded(child: Text(v, textAlign: TextAlign.right, style: F.sans(13, w: FontWeight.w600, c: t.ink))),
        ]),
      );
}

class MockExam extends StatefulWidget {
  final List<Question>? questions; // server-chosen paper (section-ordered)
  final String? sessionId;
  const MockExam({super.key, this.questions, this.sessionId});
  @override
  State<MockExam> createState() => _MockExamState();
}

class _MockExamState extends State<MockExam> {
  late final List<Question> qs;
  late final Map<String, int> sectionStart;
  late int timeLeft;
  late final int duration;
  int idx = 0;
  final answers = <int, int>{};
  final marked = <int>{};
  final visited = <int>{0};
  Timer? _timer;
  bool submitted = false;

  @override
  void initState() {
    super.initState();
    if (widget.questions != null && widget.questions!.isNotEmpty) {
      qs = widget.questions!;
      sectionStart = {};
      for (var i = 0; i < qs.length; i++) {
        final sec = mockSections.entries.firstWhere((e) => e.value.contains(qs[i].topic), orElse: () => mockSections.entries.first).key;
        sectionStart.putIfAbsent(sec, () => i);
      }
    } else {
      final (p, s) = buildMockPaper();
      qs = p;
      sectionStart = s;
    }
    duration = qs.length * 72;
    timeLeft = duration;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => timeLeft--);
      if (timeLeft <= 0) submit();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get section {
    String cur = sectionStart.keys.first;
    sectionStart.forEach((k, v) {
      if (idx >= v) cur = k;
    });
    return cur;
  }

  void go(int i) => setState(() {
        idx = i.clamp(0, qs.length - 1);
        visited.add(idx);
      });

  Future<void> submit() async {
    if (submitted) return;
    submitted = true;
    _timer?.cancel();
    final choices = List<int?>.generate(qs.length, (i) => answers[i]);
    // Exam marks (+2 / −0.66) for display; coins/win use % correct via finishQuiz.
    final app = context.read<AppState>();
    final QuizOutcome outcome;
    try {
      outcome = await app.finishQuiz(
        catId: 'mock', kind: 'mock', questions: qs, choices: choices,
        totalSecs: duration - timeLeft, label: 'GPSC Mock Test', sessionId: widget.sessionId,
      );
    } on ServerError catch (e) {
      submitted = false;
      if (mounted) context.toast('Couldn\'t submit: ${e.message}. Try again.');
      return;
    }
    if (!mounted) return;
    final wrong = answers.entries.where((e) => qs[e.key].answer != e.value).length;
    final marks = outcome.correct * 2 - wrong * 0.66;
    context.toast('Marks: ${marks.toStringAsFixed(2)} / ${qs.length * 2}');
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => ResultsScreen(outcome: outcome, label: 'GPSC Mock Test', questions: qs, choices: choices),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final q = qs[idx];
    final hh = (timeLeft ~/ 3600).toString().padLeft(2, '0');
    final mm = ((timeLeft % 3600) ~/ 60).toString().padLeft(2, '0');
    final ss = (timeLeft % 60).toString().padLeft(2, '0');
    final sel = answers[idx];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        final ok = await confirmDialog(context, title: 'Quit the mock?', body: 'Your answers will be lost and the entry fee is not refunded.', ok: 'Quit', okColor: t.bad);
        if (ok && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: t.paper,
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: Row(children: [
                IconBtn('←', onTap: () => Navigator.of(context).maybePop()),
                Expanded(
                  child: Column(children: [
                    Text('GPSC MOCK TEST · PAPER I', style: F.sans(9, w: FontWeight.w700, c: t.muted, ls: 2)),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(color: timeLeft < 600 ? t.bad : (t.dark ? t.card : t.ink), borderRadius: BorderRadius.circular(999)),
                      child: Text('⏱ $hh:$mm:$ss', style: F.mono(13, c: Colors.white)),
                    ),
                  ]),
                ),
                IconBtn('▦', onTap: _palette),
              ]),
            ),
            SizedBox(
              height: 32,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final s in sectionStart.keys)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Tap(
                        onTap: () => go(sectionStart[s]!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: cardDeco(t, r: 8, bg: s == section ? t.ink : t.card),
                          child: Text(s == section ? '$s · Q ${idx + 1}' : s,
                              style: F.sans(11, w: FontWeight.w600, c: s == section ? t.paper : t.muted)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 20), children: [
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Text('Q${(idx + 1).toString().padLeft(2, '0')}', style: F.serif(32, w: FontWeight.w600, c: t.primary, ls: -1, h: 1)),
                  const SizedBox(width: 10),
                  Text('${q.topicLabel} · +2 / −0.66'.toUpperCase(), style: F.sans(10, w: FontWeight.w700, c: t.muted, ls: 1)),
                ]),
                const SizedBox(height: 10),
                Text(q.q, style: F.serif(19, c: t.ink, ls: -0.2, h: 1.35)),
                const SizedBox(height: 16),
                for (var i = 0; i < q.opts.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Tap(
                      onTap: () => setState(() => sel == i ? answers.remove(idx) : answers[idx] = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: cardDeco(t, r: 12, bg: sel == i ? t.ink : t.card, border: sel == i ? t.ink : t.line, bw: 1.5),
                        child: Row(children: [
                          Container(
                            width: 24, height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: sel == i ? t.paper : Colors.transparent,
                              border: Border.all(color: sel == i ? t.paper : t.line, width: 1.5),
                            ),
                            alignment: Alignment.center,
                            child: Text(String.fromCharCode(65 + i), style: F.mono(10, c: sel == i ? t.ink : t.muted)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(q.opts[i], style: F.sans(14, w: sel == i ? FontWeight.w600 : FontWeight.w500, c: sel == i ? t.paper : t.ink))),
                        ]),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Tap(
                  onTap: () => setState(() => marked.contains(idx) ? marked.remove(idx) : marked.add(idx)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: cardDeco(t, r: 12, bg: marked.contains(idx) ? withA(t.primary, 0.13) : t.soft, border: marked.contains(idx) ? t.primary : t.line),
                    child: Row(children: [
                      Container(
                        width: 18, height: 18,
                        decoration: BoxDecoration(
                          color: marked.contains(idx) ? t.primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: marked.contains(idx) ? t.primary : t.muted, width: 1.5),
                        ),
                        alignment: Alignment.center,
                        child: marked.contains(idx) ? Text('✓', style: F.sans(12, w: FontWeight.w700, c: Colors.white)) : null,
                      ),
                      const SizedBox(width: 10),
                      Text('Mark for review', style: F.sans(13, w: FontWeight.w600, c: t.ink)),
                    ]),
                  ),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              decoration: BoxDecoration(color: t.card, border: Border(top: BorderSide(color: t.line))),
              child: Row(children: [
                IconBtn('‹', size: 44, onTap: () => go(idx - 1)),
                const SizedBox(width: 8),
                Expanded(child: PrimaryBtn('Submit test', bg: t.bad, fg: Colors.white, pad: const EdgeInsets.all(12), onTap: _confirmSubmit)),
                const SizedBox(width: 8),
                Expanded(child: PrimaryBtn(idx == qs.length - 1 ? 'Save ✓' : 'Save & Next ›', pad: const EdgeInsets.all(12), onTap: () => go(idx + 1))),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  void _palette() {
    final t = context.read<AppState>().t;
    showGqSheet(context, (ctx) => StatefulBuilder(builder: (ctx, _) {
      final ans = answers.length;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Question Palette', style: F.serif(22, w: FontWeight.w600, c: t.ink)),
            const SizedBox(height: 4),
            Text('$ans answered · ${marked.length} marked · ${qs.length - visited.length} not visited', style: F.sans(12, c: t.muted)),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 8, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6, crossAxisSpacing: 6,
              children: [
                for (var i = 0; i < qs.length; i++)
                  Builder(builder: (_) {
                    final a = answers.containsKey(i), mk = marked.contains(i), vis = visited.contains(i);
                    Color bg = t.card, fg = t.muted, bd = t.line;
                    if (!vis) {
                    } else if (mk && a) {
                      bg = t.accent; fg = Colors.white; bd = t.accent;
                    } else if (mk) {
                      bg = t.primary; fg = Colors.white; bd = t.primary;
                    } else if (a) {
                      bg = t.ok; fg = Colors.white; bd = t.ok;
                    } else {
                      bg = withA(t.bad, 0.13); fg = t.bad; bd = t.bad;
                    }
                    return Tap(
                      onTap: () {
                        Navigator.pop(ctx);
                        go(i);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: bg, borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: i == idx ? t.ink : bd, width: i == idx ? 2 : 1),
                        ),
                        alignment: Alignment.center,
                        child: Text('${i + 1}', style: F.mono(11, c: fg)),
                      ),
                    );
                  }),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 16, runSpacing: 8, children: [
              for (final (l, c) in [('Answered', t.ok), ('Marked + Answered', t.accent), ('Marked', t.primary), ('Not answered', t.bad)])
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 14, height: 14, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 6),
                  Text(l, style: F.sans(11, c: t.muted)),
                ]),
            ]),
          ]),
        ),
      );
    }));
  }

  void _confirmSubmit() {
    final t = context.read<AppState>().t;
    final ans = answers.length;
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (ctx) => Dialog(
        backgroundColor: t.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Submit this paper?', style: F.serif(22, w: FontWeight.w600, c: t.ink, ls: -0.3)),
            const SizedBox(height: 6),
            Text.rich(TextSpan(style: F.sans(13, c: t.muted, h: 1.5), children: [
              const TextSpan(text: 'You have '),
              TextSpan(text: '${qs.length - ans}', style: F.sans(13, w: FontWeight.w700, c: t.ink)),
              const TextSpan(text: ' unanswered and '),
              TextSpan(text: '${marked.length}', style: F.sans(13, w: FontWeight.w700, c: t.ink)),
              const TextSpan(text: ' marked for review. You can\'t change answers after submitting.'),
            ])),
            const SizedBox(height: 16),
            Row(children: [
              for (final (l, v, c) in [('Done', ans, t.ok), ('Unans', qs.length - ans, t.bad), ('Marked', marked.length, t.primary), ('Total', qs.length, t.ink)])
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: withA(c, 0.08), borderRadius: BorderRadius.circular(12)),
                    child: Column(children: [
                      Text('$v', style: F.serif(22, w: FontWeight.w700, c: c)),
                      Text(l, style: F.sans(10, w: FontWeight.w600, c: t.muted)),
                    ]),
                  ),
                ),
            ]),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: SecondaryBtn('Resume', onTap: () => Navigator.pop(ctx))),
              const SizedBox(width: 10),
              Expanded(child: PrimaryBtn('Submit →', bg: t.bad, fg: Colors.white, onTap: () {
                Navigator.pop(ctx);
                submit();
              })),
            ]),
          ]),
        ),
      ),
    );
  }
}
