import 'package:material_ui/material_ui.dart';

import '../data/questions.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import '../widgets/question_actions.dart';
import 'quiz.dart';
import 'shell.dart';

class ResultsScreen extends StatelessWidget {
  final QuizOutcome outcome;
  final String label;
  final List<Question> questions;
  final List<int?> choices;
  const ResultsScreen({super.key, required this.outcome, required this.label, required this.questions, required this.choices});

  void _home(BuildContext context) => goTab(context, 0);

  void _retry(BuildContext context) {
    Navigator.of(context).pop();
    final ctx = navKey.currentContext;
    if (ctx != null) startPractice(ctx, outcome.catId);
  }

  void _review(BuildContext context) => showGqSheet(context, (ctx) => _ReviewSheet(questions: questions, choices: choices));

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return outcome.won ? _win(context, t) : _regular(context, t);
  }

  Widget _win(BuildContext context, Tk t) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [t.dark ? const Color(0xFF0B0A0E) : t.ink, t.primaryDeep], begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: Stack(children: [
          const Positioned.fill(child: DotGrid()),
          SafeArea(
            child: Column(children: [
              const SizedBox(height: 20),
              Text('TOURNAMENT WIN', style: F.sans(11, w: FontWeight.w700, c: withA(Colors.white, 0.7), ls: 3)),
              const SizedBox(height: 10),
              Text('શાબાશ!', style: F.serif(56, c: Colors.white, ls: -2, h: 1, italic: true)),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text('You scored top of the pack in $label', textAlign: TextAlign.center, style: F.sans(14, c: withA(Colors.white, 0.8))),
              ),
              const Spacer(),
              const SizedBox(
                height: 200,
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  CoinBurst(count: 12),
                  Floating(period: Duration(seconds: 3), child: Coin(size: 140, glow: true)),
                ]),
              ),
              const Spacer(),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(colors: [Color(0xFFFFE8A8), Color(0xFFF4C13A)], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(r),
                child: Text('+${inr(outcome.earned)}', style: F.serif(74, w: FontWeight.w600, c: Colors.white, ls: -3, h: 1)),
              ),
              const SizedBox(height: 4),
              Text('COINS ADDED TO BALANCE', style: F.sans(13, w: FontWeight.w700, c: withA(Colors.white, 0.8), ls: 2)),
              Container(
                margin: const EdgeInsets.fromLTRB(28, 28, 28, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: withA(Colors.white, 0.08), borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Expanded(child: _ResStat('Score', '${outcome.score}%', dark: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _ResStat('Correct', '${outcome.correct}/${outcome.total}', dark: true)),
                  const SizedBox(width: 12),
                  const Expanded(child: _ResStat('Rank', '#1', dark: true)),
                ]),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Row(children: [
                  Expanded(child: SecondaryBtn('Home', bg: withA(Colors.white, 0.1), fg: Colors.white, border: withA(Colors.white, 0.2), onTap: () => _home(context))),
                  const SizedBox(width: 10),
                  Expanded(child: PrimaryBtn('Review answers →', bg: Colors.white, fg: const Color(0xFF1B140A), onTap: () => _review(context))),
                ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _regular(BuildContext context, Tk t) {
    final s = outcome.score;
    final scoreColor = s >= 60 ? t.ok : s >= 40 ? t.primary : t.bad;
    final topics = outcome.topics.entries.toList()..sort((a, b) => b.value[1].compareTo(a.value[1]));
    return Scaffold(
      backgroundColor: t.paper,
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(
            child: ListView(padding: EdgeInsets.zero, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$label · Results'.toUpperCase(), style: F.eyebrow(t)),
                  const SizedBox(height: 12),
                  Text(s >= 60 ? 'Solid run.' : s >= 40 ? 'Good effort.' : 'Keep going.', style: F.serif(38, c: t.ink, ls: -1, h: 1)),
                  const SizedBox(height: 6),
                  Text(
                    s >= 60
                        ? 'Score ${Econ.winThreshold}%+ in the Daily Challenge or a mock to win ${inr(Econ.bigWin)} coins.'
                        : 'Review the misses below — most aspirants fix these on the 2nd pass. They\'re now in your Mistakes deck.',
                    style: F.sans(14, c: t.muted, h: 1.4),
                  ),
                ]),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(20),
                decoration: cardDeco(t, r: 20),
                child: Row(children: [
                  Ring(
                    size: 100, stroke: 8, value: s / 100, color: scoreColor, track: t.soft,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$s', style: F.serif(30, w: FontWeight.w600, c: t.ink, ls: -1, h: 1)),
                      Text('SCORE', style: F.sans(10, c: t.muted, ls: 1)),
                    ]),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(children: [
                      _ResStat('Correct', '${outcome.correct} of ${outcome.total}'),
                      Divider(color: t.line, height: 20),
                      _ResStat('Avg. time', '${outcome.avgSecs}s'),
                      Divider(color: t.line, height: 20),
                      Row(children: [
                        Text('Earned', style: F.sans(12, c: t.muted)),
                        const Spacer(),
                        const Coin(size: 18),
                        const SizedBox(width: 6),
                        Text('+${outcome.earned}', style: F.mono(16, c: t.primary)),
                      ]),
                    ]),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('By topic', style: F.serif(18, w: FontWeight.w600, c: t.ink)),
                  const SizedBox(height: 10),
                  for (final e in topics) ...[
                    Builder(builder: (_) {
                      final pct = (e.value[0] * 100 / e.value[1]).round();
                      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(topicLabels[e.key] ?? e.key, style: F.sans(12, w: FontWeight.w600, c: t.ink)),
                          const Spacer(),
                          Text('$pct% · ${e.value[1]}Q', style: F.mono(12, w: FontWeight.w500, c: t.muted)),
                        ]),
                        const SizedBox(height: 4),
                        Bar(value: pct / 100, color: pct >= 70 ? t.ok : pct >= 50 ? t.primary : t.bad, track: t.soft),
                        const SizedBox(height: 10),
                      ]);
                    }),
                  ],
                ]),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(children: [
              SecondaryBtn('Review answers', onTap: () => _review(context)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: SecondaryBtn('Home', onTap: () => _home(context))),
                const SizedBox(width: 10),
                Expanded(child: PrimaryBtn(outcome.kind == 'practice' ? 'Play again →' : 'Done →', onTap: () => outcome.kind == 'practice' ? _retry(context) : _home(context))),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _ResStat extends StatelessWidget {
  final String label, value;
  final bool dark;
  const _ResStat(this.label, this.value, {this.dark = false});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Row(children: [
      Text(label, style: F.sans(12, c: dark ? withA(Colors.white, 0.7) : t.muted)),
      const Spacer(),
      Text(value, style: F.serif(17, w: FontWeight.w600, c: dark ? Colors.white : t.ink)),
    ]);
  }
}

class _ReviewSheet extends StatelessWidget {
  final List<Question> questions;
  final List<int?> choices;
  const _ReviewSheet({required this.questions, required this.choices});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      child: ListView.separated(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        itemCount: questions.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          if (i == 0) return Text('Answer review', style: F.serif(24, w: FontWeight.w600, c: t.ink));
          final q = questions[i - 1];
          final c = i - 1 < choices.length ? choices[i - 1] : null;
          final ok = c == q.answer;
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: cardDeco(t, r: 14, border: ok ? withA(t.ok, 0.4) : withA(t.bad, 0.4)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Q$i · ${q.topicLabel}'.toUpperCase(), style: F.eyebrow(t, size: 10, ls: 1)),
              const SizedBox(height: 4),
              Text(q.q, style: F.serif(16, c: t.ink, h: 1.3)),
              const SizedBox(height: 8),
              Text('✓ ${q.opts[q.answer]}', style: F.sans(13, w: FontWeight.w600, c: t.ok)),
              if (!ok) Text(c == null ? '— Skipped' : '✕ ${q.opts[c]}', style: F.sans(13, w: FontWeight.w600, c: t.bad)),
              const SizedBox(height: 6),
              Text(q.why, style: F.sans(12, c: t.muted, h: 1.4)),
              QuestionActions(q),
            ]),
          );
        },
      ),
    );
  }
}
