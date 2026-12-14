import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../data/content.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'quiz.dart';

class StudyNotesScreen extends StatefulWidget {
  const StudyNotesScreen({super.key});
  @override
  State<StudyNotesScreen> createState() => _StudyNotesScreenState();
}

class _StudyNotesScreenState extends State<StudyNotesScreen> {
  int active = 0;
  bool bookmarksOnly = false;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final list = bookmarksOnly ? capsules.where((c) => app.bookmarkedCapsules.contains(c.id)).toList() : capsules.take(3).toList();
    final more = capsules.skip(3).toList();
    if (active >= list.length) active = 0;
    final cap = list.isEmpty ? null : list[active];

    return GqPage(back: true, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Headline(eyebrow: 'Capsules · 3-min reads', line1: 'Learn it.', accent: 'Then quiz it.'),
      ),
      SizedBox(
        height: 52,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          children: [
            for (var i = 0; i < list.length; i++)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoicePill(list[i].topic, i == active, () => setState(() => active = i), fs: 12)),
            ChoicePill(bookmarksOnly ? '✕ Saved' : '⊕ Saved (${app.bookmarkedCapsules.length})', bookmarksOnly,
                () => setState(() {
                      bookmarksOnly = !bookmarksOnly;
                      active = 0;
                    }), fs: 12),
          ],
        ),
      ),
      if (cap == null)
        Padding(padding: const EdgeInsets.all(30), child: Text('No saved capsules yet. Tap ⊕ Bookmark on any capsule.', style: F.sans(14, c: t.muted)))
      else
        _CapsuleCard(cap: cap),
      if (!bookmarksOnly) ...[
        SectionTitle('More for you', action: 'All ${capsules.length}'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            for (final c in more)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Tap(
                  onTap: () => showGqSheet(context, (_) => SingleChildScrollView(padding: const EdgeInsets.only(bottom: 20), child: _CapsuleCard(cap: c, inSheet: true))),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: cardDeco(t, r: 14),
                    child: Row(children: [
                      Container(width: 4, height: 36, decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(2))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${c.topic} · ${c.mins}-min'.toUpperCase(), style: F.sans(10, w: FontWeight.w700, c: t.muted, ls: 1)),
                          const SizedBox(height: 2),
                          Text(c.title, style: F.serif(14, w: FontWeight.w600, c: t.ink)),
                        ]),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(999)),
                        child: Text('${c.qs}Q', style: F.mono(11, c: t.primaryDeep)),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ],
    ]);
  }
}

class _CapsuleCard extends StatelessWidget {
  final Capsule cap;
  final bool inSheet;
  const _CapsuleCard({required this.cap, this.inSheet = false});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final saved = app.bookmarkedCapsules.contains(cap.id);
    return Container(
      margin: EdgeInsets.fromLTRB(20, inSheet ? 0 : 20, 20, 0),
      clipBehavior: Clip.antiAlias,
      decoration: cardDeco(t, r: 22),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(width: 4, color: cap.color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 24, 22, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${cap.topic} · ${cap.mins}-min read'.toUpperCase(), style: F.sans(10, w: FontWeight.w700, c: cap.color, ls: 2)),
                const SizedBox(height: 6),
                Text(cap.title, style: F.serif(24, w: FontWeight.w600, c: t.ink, ls: -0.4, h: 1.15)),
                const SizedBox(height: 2),
                Text(cap.gu, style: F.serif(14, c: t.muted, italic: true)),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: withA(cap.color, 0.08), borderRadius: BorderRadius.circular(12),
                    border: Border(left: BorderSide(color: cap.color, width: 3)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('TL;DR', style: F.sans(9, w: FontWeight.w700, c: cap.color, ls: 2)),
                    const SizedBox(height: 4),
                    Text(cap.tldr, style: F.sans(14, c: t.ink, h: 1.4)),
                  ]),
                ),
                const SizedBox(height: 18),
                for (var i = 0; i < cap.points.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        width: 22, height: 22,
                        decoration: BoxDecoration(color: cap.color, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Text('${i + 1}', style: F.mono(11, c: Colors.white)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Padding(padding: const EdgeInsets.only(top: 2), child: Text(cap.points[i], style: F.sans(14, c: t.ink, h: 1.5)))),
                    ]),
                  ),
                Divider(color: t.line, height: 16),
                Row(children: [
                  SecondaryBtn(saved ? '✓ Saved' : '⊕ Bookmark', fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      onTap: () => app.toggleBookmark(cap.id)),
                  const SizedBox(width: 8),
                  SecondaryBtn('↗ Share', fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      onTap: () => SharePlus.instance.share(ShareParams(
                          text: '${cap.title}\n\nTL;DR: ${cap.tldr}\n\n${cap.points.map((p) => '• $p').join('\n')}\n\n— via Gujarat Quiz'))),
                  const Spacer(),
                  Flexible(
                    flex: 3,
                    child: PrimaryBtn('Quiz me →', bg: cap.color, fg: Colors.white, fontSize: 12,
                        pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        onTap: () {
                          if (inSheet) Navigator.pop(context);
                          startPractice(context, cap.catId);
                        }),
                  ),
                ]),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
