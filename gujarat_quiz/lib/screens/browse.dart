import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../data/questions.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 'quiz.dart';

class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});
  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  String filter = 'all';
  String query = '';

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    var list = filter == 'all'
        ? categories
        : filter == 'hot'
            ? categories.where((c) => c.hot).toList()
            : categories.where((c) => c.diff == filter).toList();
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      list = list.where((c) => c.name.toLowerCase().contains(q) || c.short.toLowerCase().contains(q) || c.gu.contains(query)).toList();
    }
    final totalQs = totalQuestionCount;

    return GqPage(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Categories', style: F.serif(34, c: t.ink, ls: -0.8, h: 1)),
          const SizedBox(height: 4),
          Text('${categories.length} active · ${inr(totalQs)} questions total', style: F.sans(13, c: t.muted)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: cardDeco(t, r: 14),
          child: Row(children: [
            Text('⌕', style: TextStyle(fontSize: 18, color: t.muted)),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => query = v.trim()),
                style: F.sans(14, c: t.ink),
                cursorColor: t.primary,
                decoration: InputDecoration(border: InputBorder.none, hintText: 'Search exams & subjects', hintStyle: F.sans(14, c: t.muted)),
              ),
            ),
          ]),
        ),
      ),
      SizedBox(
        height: 60,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          children: [
            for (final f in const [('all', 'All'), ('hot', '🔥 Hot'), ('Easy', 'Easy'), ('Medium', 'Medium'), ('Hard', 'Hard')])
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoicePill(f.$2, filter == f.$1, () => setState(() => filter = f.$1))),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(children: [
          if (list.isEmpty) Padding(padding: const EdgeInsets.all(30), child: Text('No categories match.', style: F.sans(14, c: t.muted))),
          for (final c in list)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: CategoryRow(cat: c, onTap: () => startPractice(context, c.id))),
        ]),
      ),
    ]);
  }
}
