import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/coin.dart';
import '../widgets/common.dart';
import 'quiz.dart';

const _mon = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
String fmtDate(DateTime? d) => d == null ? 'TBA' : '${d.day.toString().padLeft(2, '0')} ${_mon[d.month - 1]} ${d.year}';
int? daysUntil(DateTime? d) {
  if (d == null) return null;
  final now = DateTime.now();
  return DateTime(d.year, d.month, d.day).difference(DateTime(now.year, now.month, now.day)).inDays;
}

class ExamHubScreen extends StatefulWidget {
  const ExamHubScreen({super.key});
  @override
  State<ExamHubScreen> createState() => _ExamHubScreenState();
}

class _ExamHubScreenState extends State<ExamHubScreen> {
  String? year;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    context.watch<Backend>(); // rebuild when admin-managed exams/papers load
    final upcoming = exams.where((e) => e.date == null || daysUntil(e.date)! >= 0).toList();
    final tracked = upcoming.where((e) => app.trackedExams.contains(e.id) && e.date != null).toList()
      ..sort((a, b) => a.date!.compareTo(b.date!));
    final Exam? next = tracked.isNotEmpty ? tracked.first : upcoming.where((e) => e.date != null).firstOrNull ?? upcoming.firstOrNull;
    final nd = next == null ? null : daysUntil(next.date);
    final years = paperYears;
    final selYear = years.contains(year) ? year! : years.firstOrNull;

    return GqPage(back: true, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Expanded(child: Headline(eyebrow: 'Exam hub', line1: 'Know the date.', accent: 'Own the date.')),
          Tap(
            onTap: () => Navigator.of(context).pushNamed('/notifs'),
            child: Stack(clipBehavior: Clip.none, children: [
              Container(width: 40, height: 40, decoration: cardDeco(t, r: 12), alignment: Alignment.center, child: Text('◔', style: TextStyle(fontSize: 16, color: t.ink))),
              if (app.unreadCount > 0)
                Positioned(
                  top: -4, right: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18), height: 18,
                    decoration: BoxDecoration(color: t.bad, borderRadius: BorderRadius.circular(9)),
                    alignment: Alignment.center,
                    child: Text('${app.unreadCount}', style: F.sans(10, w: FontWeight.w700, c: Colors.white)),
                  ),
                ),
            ]),
          ),
        ]),
      ),
      if (next != null) Container(
        margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: t.dark ? t.card : t.ink, borderRadius: BorderRadius.circular(22)),
        child: IntrinsicHeight(
          child: Row(children: [
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(nd == null ? '—' : '$nd', style: F.serif(58, w: FontWeight.w600, c: t.gold, ls: -2, h: 0.9)),
              const SizedBox(height: 4),
              Text('DAYS LEFT', style: F.sans(10, c: withA(t.dark ? t.ink : t.paper, 0.7), ls: 2)),
            ]),
            const SizedBox(width: 16),
            VerticalDivider(color: withA(t.dark ? t.ink : t.paper, 0.15), width: 1),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(next.name, style: F.sans(15, w: FontWeight.w600, c: t.dark ? t.ink : t.paper)),
                const SizedBox(height: 3),
                Text('${fmtDate(next.date)} · ${inr(next.posts)} posts', style: F.sans(12, c: withA(t.dark ? t.ink : t.paper, 0.7))),
                const SizedBox(height: 8),
                Text(nd != null && nd < 60 ? 'Plan: 3 mocks/week · 60 Qs/day' : 'Plan: 2 mocks/week · 40 Qs/day',
                    style: F.sans(11, c: withA(t.dark ? t.ink : t.paper, 0.85))),
              ]),
            ),
          ]),
        ),
      ),
      const SectionTitle('Upcoming exams', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          if (upcoming.isEmpty) _empty(t, 'No exam dates announced yet. Dates appear here once they\'re officially notified.'),
          for (final e in upcoming)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: cardDeco(t, r: 14),
              child: Row(children: [
                SizedBox(
                  width: 46,
                  child: Column(children: [
                    Text(daysUntil(e.date)?.toString() ?? '—', style: F.serif(20, w: FontWeight.w600, c: e.date != null ? t.ink : t.muted)),
                    Text('days', style: F.sans(9, c: t.muted)),
                  ]),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.name, style: F.sans(13, w: FontWeight.w600, c: t.ink)),
                    const SizedBox(height: 2),
                    Text('${fmtDate(e.date)} · ${inr(e.posts)} posts · ${e.status}', style: F.sans(11, c: t.muted)),
                  ]),
                ),
                Tap(
                  onTap: () => app.toggleTrack(e.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: app.trackedExams.contains(e.id) ? t.primary : t.soft, borderRadius: BorderRadius.circular(999)),
                    child: Text(app.trackedExams.contains(e.id) ? 'Tracking' : 'Track',
                        style: F.sans(11, w: FontWeight.w700, c: app.trackedExams.contains(e.id) ? Colors.white : t.ink)),
                  ),
                ),
              ]),
            ),
        ]),
      ),
      const SectionTitle('Previous year papers', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Row(children: [
          for (final y in years) Padding(padding: const EdgeInsets.only(right: 6), child: ChoicePill(y, y == selYear, () => setState(() => year = y), fs: 12)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          if (papers.isEmpty) _empty(t, 'No previous-year papers uploaded yet.'),
          for (final paper in papers.where((x) => x.year == selYear))
            Builder(builder: (_) {
              final key = paper.key;
              final free = paper.free;
              final owned = free || app.unlockedPapers.contains(key);
              final ready = paperQuestions(key).length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tap(
                  onTap: ready == 0 ? null : () => _openPaper(context, app, key, owned, free),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: cardDeco(t, r: 14),
                    child: Row(children: [
                      Container(
                        width: 36, height: 44,
                        decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(6)),
                        alignment: Alignment.center,
                        child: Text(paper.year.length > 2 ? paper.year.substring(paper.year.length - 2) : paper.year, style: F.mono(10, c: t.primaryDeep)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(paper.title, style: F.sans(13, w: FontWeight.w600, c: t.ink)),
                          const SizedBox(height: 2),
                          Text(ready == 0 ? 'Questions not uploaded yet' : '$ready Qs · with answer key & solutions', style: F.sans(11, c: t.muted)),
                        ]),
                      ),
                      if (ready == 0)
                        Text('Soon', style: F.sans(12, w: FontWeight.w700, c: t.muted))
                      else if (free)
                        Text('Free', style: F.sans(12, w: FontWeight.w700, c: t.ok))
                      else if (owned)
                        Text('Open ›', style: F.sans(12, w: FontWeight.w700, c: t.primaryDeep))
                      else
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          const Coin(size: 13), const SizedBox(width: 4),
                          Text('${Econ.pyqCost}', style: F.sans(12, w: FontWeight.w700, c: t.primaryDeep)),
                        ]),
                    ]),
                  ),
                ),
              );
            }),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
        child: Text('Always confirm exam dates and post counts on the official GPSC / GSSSB / GPSSB notification.',
            style: F.sans(11, c: t.muted, h: 1.4)),
      ),
    ]);
  }

  Widget _empty(Tk t, String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: cardDeco(t, r: 14),
        child: Text(text, style: F.sans(13, c: t.muted, h: 1.5)),
      );

  Future<void> _openPaper(BuildContext context, AppState app, String key, bool owned, bool free) async {
    if (!owned) {
      final ok = await confirmDialog(context, title: 'Unlock paper?', body: '$key\nUnlock forever for ${Econ.pyqCost} coins.', ok: 'Unlock · ${Econ.pyqCost}');
      if (!ok || !context.mounted) return;
    }
    final r = await app.openPaper(key, free: free);
    if (!context.mounted) return;
    if (!r.ok) {
      context.toast(r.error!);
      return;
    }
    final qs = await resolveQuestions(r.questionIds) ?? paperQuestions(key);
    if (qs.isEmpty) {
      if (context.mounted) context.toast('This paper\'s questions haven\'t been uploaded yet.');
      return;
    }
    if (!context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(catId: 'gpsc', kind: 'pyq', label: key, questions: qs, secsPerQ: 45, sessionId: r.sessionId),
    ));
  }
}
