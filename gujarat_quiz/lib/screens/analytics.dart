import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/categories.dart';
import '../data/questions.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'quiz.dart';

/// Topic → best category to practise it.
const _topicCat = {
  'history': 'hist', 'gk': 'hist', 'polity': 'pol', 'geography': 'geo', 'economy': 'eco', 'science': 'sci',
  'aptitude': 'qa', 'reasoning': 'rea', 'english': 'eng', 'gujarati': 'guj', 'computer': 'comp',
  'environment': 'env', 'current': 'cur',
};

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String range = '30d';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final goal = catById(app.goal == 'explore' ? 'gpsc' : app.goal);

    if (app.history.isEmpty) {
      return GqPage(back: true, children: [
        const Padding(padding: EdgeInsets.fromLTRB(20, 4, 20, 0), child: Headline(eyebrow: 'Performance', line1: 'Nothing to', accent: 'analyse yet.')),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Text('Finish your first quiz and we\'ll predict your score, chart your accuracy and find your weakest topics.',
              style: F.sans(14, c: t.muted, h: 1.5)),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: PrimaryBtn('Start a quiz →', onTap: () => startPractice(context, goal.id))),
      ]);
    }

    // Predicted score: 100-question, 200-mark paper (+2 / −0.66) at your overall accuracy.
    final acc = app.accuracy;
    final predicted = (200 * (acc / 100) - 66 * (1 - acc / 100)).clamp(0, 200).round();
    const cutoff = 140;
    final diff = predicted - cutoff;
    final percentile = (acc * 1.12).clamp(1, 99.9);
    final mastery = app.topicMastery.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final weakest = [...mastery]..sort((a, b) => a.value.compareTo(b.value));
    Color col(int v) => v >= 75 ? t.ok : v >= 55 ? t.primary : t.bad;
    final series = app.accuracySeries(range);

    return GqPage(back: true, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Performance · ${goal.name}'.toUpperCase(), style: F.eyebrow(t)),
          const SizedBox(height: 4),
          Text.rich(TextSpan(style: F.serif(30, c: t.ink, ls: -0.7, h: 1.05), children: [
            const TextSpan(text: 'You\'re '),
            TextSpan(text: '${diff.abs()} marks', style: F.serif(30, c: t.primary, ls: -0.7, h: 1.05, italic: true)),
            TextSpan(text: diff >= 0 ? '\nabove cutoff.' : '\nbelow cutoff.'),
          ])),
        ]),
      ),
      Container(
        margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        padding: const EdgeInsets.all(18),
        decoration: cardDeco(t),
        child: Row(children: [
          Ring(
            size: 96, stroke: 9, value: predicted / 200, color: diff >= 0 ? t.ok : t.primary, track: t.soft,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('$predicted', style: F.serif(26, w: FontWeight.w600, c: t.ink, h: 1)),
              Text('/ 200', style: F.sans(9, c: t.muted, ls: 1)),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(children: [
              for (final (l, v, c) in [('Predicted score', '$predicted', t.ink), ('Last year cutoff', '$cutoff', t.muted), ('Est. percentile', percentile.toStringAsFixed(1), t.ok)])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(children: [Text(l, style: F.sans(12, c: t.muted)), const Spacer(), Text(v, style: F.mono(12, c: c))]),
                ),
            ]),
          ),
        ]),
      ),
      const SectionTitle('Accuracy trend', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(16),
        decoration: cardDeco(t),
        child: Column(children: [
          Row(children: [
            for (final r in ['7d', '30d', 'All'])
              Padding(padding: const EdgeInsets.only(right: 6), child: ChoicePill(r, r == range, () => setState(() => range = r), fs: 11, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 5))),
            const Spacer(),
            Text(series.isEmpty ? '—' : '${series.last}%', style: F.mono(18, c: t.ok)),
          ]),
          const SizedBox(height: 14),
          SizedBox(
            height: 120,
            child: series.length < 2
                ? Center(child: Text('Play a few more quizzes in this range to see a trend.', textAlign: TextAlign.center, style: F.sans(12, c: t.muted)))
                : CustomPaint(size: Size.infinite, painter: _TrendPainter(series, t, 68)),
          ),
        ]),
      ),
      const SectionTitle('Topic mastery', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: GridView.count(
          crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: EdgeInsets.zero,
          mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.3,
          children: [
            for (final e in mastery)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: withA(col(e.value), 0.09), borderRadius: BorderRadius.circular(14), border: Border.all(color: withA(col(e.value), 0.25))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(topicLabels[e.key] ?? e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: F.sans(12, w: FontWeight.w600, c: t.ink)),
                  const Spacer(),
                  Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                    Text('${e.value}', style: F.serif(24, w: FontWeight.w600, c: col(e.value), h: 1)),
                    const SizedBox(width: 3),
                    Text('%', style: F.sans(10, c: t.muted)),
                  ]),
                ]),
              ),
          ],
        ),
      ),
      const SectionTitle('Focus next', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          if (app.smartTopics.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(width: double.infinity, child: PrimaryBtn('Practise my weakest topics →', onTap: () => startSmart(context))),
            ),
          for (final e in weakest.where((e) => e.value < 75).take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                onTap: () => startPractice(context, _topicCat[e.key] ?? 'gpsc'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: cardDeco(t, r: 14),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(topicLabels[e.key] ?? e.key, style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                        const SizedBox(height: 2),
                        Text('${e.value}% accuracy · tap to practise', style: F.sans(11, c: t.muted)),
                      ]),
                    ),
                    Text('+${((75 - e.value) / 10).ceil()} marks', style: F.mono(11, c: t.ok)),
                  ]),
                ),
              ),
            ),
          if (weakest.every((e) => e.value >= 75)) Text('Every topic is above 75% — try a full mock!', style: F.sans(13, c: t.muted)),
        ]),
      ),
    ]);
  }
}

class _TrendPainter extends CustomPainter {
  final List<int> s;
  final Tk t;
  final int cutoff;
  _TrendPainter(this.s, this.t, this.cutoff);
  @override
  void paint(Canvas canvas, Size size) {
    const min = 30.0, max = 100.0;
    final w = size.width, h = size.height - 6;
    double y(num v) => 6 + h - ((v.clamp(min, max) - min) / (max - min)) * h;
    final pts = [for (var i = 0; i < s.length; i++) Offset(i * w / (s.length - 1), y(s[i]))];
    // cutoff line
    final cy = y(cutoff);
    final dash = Paint()..color = t.bad..strokeWidth = 1;
    for (double x = 0; x < w; x += 8) {
      canvas.drawLine(Offset(x, cy), Offset((x + 4).clamp(0, w), cy), dash);
    }
    final tp = TextPainter(text: TextSpan(text: 'cutoff $cutoff%', style: F.mono(9, w: FontWeight.w500, c: t.bad)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(w - tp.width, cy - tp.height - 2));
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      line.lineTo(p.dx, p.dy);
    }
    final area = Path.from(line)..lineTo(w, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(area, Paint()..color = withA(t.primary, 0.1));
    canvas.drawPath(line, Paint()..color = t.primary..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeJoin = StrokeJoin.round..strokeCap = StrokeCap.round);
    canvas.drawCircle(pts.last, 4.5, Paint()..color = t.primary);
    canvas.drawCircle(pts.last, 4.5, Paint()..color = t.card..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_TrendPainter o) => o.s != s || o.t != t;
}
