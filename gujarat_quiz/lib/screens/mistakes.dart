import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'quiz.dart';

class MistakesScreen extends StatefulWidget {
  const MistakesScreen({super.key});
  @override
  State<MistakesScreen> createState() => _MistakesScreenState();
}

class _MistakesScreenState extends State<MistakesScreen> {
  bool flip = false;
  int doneThisSession = 0;

  static const ratings = [('Again', '1 min', Duration(minutes: 1)), ('Good', '3 days', Duration(days: 3)), ('Easy', '9 days', Duration(days: 9))];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadNext();
  }

  /// Fetches the next cards' questions if they aren't on this phone.
  Future<void> _loadNext() async {
    await Backend.I.ensureQuestions(context.read<AppState>().dueMistakes.take(30).map((m) => m.qid));
    if (mounted) setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    context.watch<Backend>(); // questions may arrive later
    final app = context.watch<AppState>();
    final due = app.dueMistakes;
    final card = due.where((m) => qByIdOrNull(m.qid) != null).firstOrNull;
    final q = card == null ? null : qByIdOrNull(card.qid);
    final notLoaded = q == null && due.isNotEmpty;
    final total = due.length + doneThisSession;
    final saved = capsules.where((c) => app.bookmarkedCapsules.contains(c.id)).toList();

    return GqPage(back: true, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Headline(eyebrow: 'Mistakes deck · spaced repetition', line1: 'Fix what', accent: 'you missed.'),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Row(children: [
          Expanded(child: Bar(value: total == 0 ? 1 : doneThisSession / total, color: t.ok, track: t.soft)),
          const SizedBox(width: 10),
          Text('${due.length} due', style: F.mono(12, c: t.ink)),
        ]),
      ),
      if (q == null)
        Container(
          margin: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          padding: const EdgeInsets.all(22),
          decoration: cardDeco(t, r: 22),
          child: Column(children: [
            Text(notLoaded ? '↻' : app.mistakes.isEmpty ? '✦' : '✓', style: F.serif(40, c: t.primary)),
            const SizedBox(height: 8),
            Text(notLoaded ? (loading ? 'Loading your cards…' : 'You\'re offline') : app.mistakes.isEmpty ? 'No mistakes yet' : 'All caught up!', style: F.serif(22, w: FontWeight.w600, c: t.ink)),
            const SizedBox(height: 6),
            Text(
              notLoaded
                  ? 'Your due cards will appear once they\'ve downloaded.'
                  : app.mistakes.isEmpty
                  ? 'Questions you get wrong in quizzes, mocks and duels land here automatically.'
                  : '${app.mistakes.length} cards in your deck. The next one is due ${_nextDue(app)}.',
              textAlign: TextAlign.center, style: F.sans(13, c: t.muted, h: 1.5),
            ),
            const SizedBox(height: 16),
            PrimaryBtn('Practise now →', onTap: () => startPractice(context, app.goal == 'explore' ? 'gpsc' : app.goal)),
          ]),
        )
      else ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Tap(
            onTap: () => setState(() => flip = !flip),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              constraints: const BoxConstraints(minHeight: 260),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              decoration: cardDeco(t, r: 22, bg: flip ? (t.dark ? t.soft : t.ink) : t.card),
              child: DefaultTextStyle(
                style: F.sans(14, c: flip ? (t.dark ? t.ink : t.paper) : t.ink),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Opacity(
                    opacity: 0.7,
                    child: Row(children: [
                      Text(q.topicLabel.toUpperCase(), style: F.sans(10, w: FontWeight.w700, ls: 1.5, c: flip ? (t.dark ? t.ink : t.paper) : t.ink)),
                      const Spacer(),
                      Text('MISSED ${card!.missed}×', style: F.sans(10, w: FontWeight.w700, ls: 1.5, c: flip ? (t.dark ? t.ink : t.paper) : t.ink)),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  if (!flip) ...[
                    Text(q.q, style: F.serif(22, c: t.ink, h: 1.3)),
                    const SizedBox(height: 40),
                    Center(child: Text('Tap to reveal answer', style: F.sans(12, c: t.muted))),
                  ] else ...[
                    Opacity(opacity: 0.6, child: Text('Answer', style: F.sans(11, c: t.dark ? t.ink : t.paper))),
                    const SizedBox(height: 4),
                    Text(q.opts[q.answer], style: F.serif(30, w: FontWeight.w600, c: t.gold, h: 1.1)),
                    const SizedBox(height: 10),
                    Opacity(opacity: 0.85, child: Text(q.why, style: F.sans(14, c: t.dark ? t.ink : t.paper, h: 1.45))),
                  ],
                ]),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: flip ? 1 : 0.35,
            child: Row(children: [
              for (final (i, r) in ratings.indexed) ...[
                Expanded(
                  child: Tap(
                    onTap: !flip
                        ? null
                        : () {
                            app.rateMistake(card.qid, r.$3);
                            _loadNext();
                            setState(() {
                              flip = false;
                              doneThisSession++;
                            });
                          },
                    child: Builder(builder: (_) {
                      final c = [t.bad, t.primary, t.ok][i];
                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(color: withA(c, 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: c, width: 1.5)),
                        child: Column(children: [
                          Text(r.$1, style: F.sans(14, w: FontWeight.w700, c: c)),
                          const SizedBox(height: 2),
                          Text(r.$2, style: F.mono(10, w: FontWeight.w500, c: t.muted)),
                        ]),
                      );
                    }),
                  ),
                ),
                if (i < 2) const SizedBox(width: 8),
              ],
            ]),
          ),
        ),
      ],
      const SectionTitle('Saved questions', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: app.savedQuestions.isEmpty
            ? Text('Tap ☆ Save under any answered question to keep it here.', style: F.sans(13, c: t.muted))
            : Tap(
                onTap: () => startSaved(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: cardDeco(t, r: 14),
                  child: Row(children: [
                    Expanded(child: Text('Revise saved questions · free', style: F.sans(14, w: FontWeight.w600, c: t.ink))),
                    Text('${app.savedQuestions.length} Qs ›', style: F.mono(12, w: FontWeight.w500, c: t.muted)),
                  ]),
                ),
              ),
      ),
      const SectionTitle('Bookmarked', pad: EdgeInsets.fromLTRB(20, 22, 20, 10)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          if (saved.isEmpty) Text('Bookmark capsules in Study Notes to see them here.', style: F.sans(13, c: t.muted)),
          for (final c in saved)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Tap(
                onTap: () => Navigator.of(context).pushNamed('/notes'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: cardDeco(t, r: 14),
                  child: Row(children: [
                    Expanded(child: Text(c.title, style: F.sans(14, w: FontWeight.w600, c: t.ink))),
                    Text('${c.qs} Qs ›', style: F.mono(12, w: FontWeight.w500, c: t.muted)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    ]);
  }

  String _nextDue(AppState app) {
    final next = app.mistakes.map((m) => m.due).reduce((a, b) => a.isBefore(b) ? a : b);
    final d = next.difference(DateTime.now());
    if (d.inDays >= 1) return 'in ${d.inDays}d';
    if (d.inHours >= 1) return 'in ${d.inHours}h';
    return 'in ${d.inMinutes.clamp(1, 59)}m';
  }
}
