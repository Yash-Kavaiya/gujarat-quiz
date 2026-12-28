import 'package:material_ui/material_ui.dart';

import '../../data/questions.dart';
import '../../services/backend.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../../widgets/question_actions.dart' show reportReasons;

/// Player reports grouped by question, most-reported first.
class ReportsPanel extends StatefulWidget {
  const ReportsPanel({super.key});
  @override
  State<ReportsPanel> createState() => _ReportsPanelState();
}

class _ReportsPanelState extends State<ReportsPanel> {
  List<(String, Map<String, dynamic>)>? docs;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Backend.I.listReports();
      await Backend.I.ensureQuestions(d.map((r) => '${r.$2['qid']}'));
      if (mounted) setState(() => docs = d);
    } catch (e) {
      if (mounted) setState(() => error = 'Couldn\'t load reports: $e');
    }
  }

  Future<void> _do(Future<void> Function() f, String done) async {
    try {
      await f();
      if (mounted) context.toast(done);
      await _load();
    } catch (e) {
      if (mounted) context.toast('Failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (error != null) return Text(error!, style: F.sans(13, c: t.bad));
    if (docs == null) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
    final groups = <String, List<(String, Map<String, dynamic>)>>{};
    for (final d in docs!) {
      (groups['${d.$2['qid']}'] ??= []).add(d);
    }
    final list = groups.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length));
    const pad = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(list.isEmpty ? 'No open reports.' : '${docs!.length} reports about ${list.length} questions', style: F.sans(14, w: FontWeight.w700, c: t.ink)),
      for (final g in list)
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(16),
          decoration: cardDeco(t),
          child: Builder(builder: (_) {
            final q = qByIdOrNull(g.key);
            final ids = [for (final r in g.value) r.$1];
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(q?.q ?? '${g.value.first.$2['q']}', style: F.serif(17, c: t.ink, h: 1.3)),
              const SizedBox(height: 4),
              Text(q == null ? 'Hidden or deleted' : 'Marked answer: ${q.opts[q.answer]}', style: F.sans(12, w: FontWeight.w600, c: q == null ? t.muted : t.ok)),
              const SizedBox(height: 8),
              for (final r in g.value.take(10))
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text('• ${reportReasons[r.$2['reason']] ?? r.$2['reason']}${'${r.$2['note'] ?? ''}'.isEmpty ? '' : ': ${r.$2['note']}'}', style: F.sans(13, c: t.muted, h: 1.4)),
                ),
              if (g.value.length > 10) Text('and ${g.value.length - 10} more', style: F.sans(12, c: t.muted)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (q != null)
                  PrimaryBtn('Hide question', compact: true, bg: t.bad, fg: Colors.white, fontSize: 12, pad: pad,
                      onTap: () => _do(() async {
                            await Backend.I.setQuestionActive(g.key, false);
                            await Backend.I.dismissReports(ids);
                          }, 'Question hidden')),
                SecondaryBtn('Dismiss ${ids.length == 1 ? 'report' : 'reports'}', compact: true, fontSize: 12, pad: pad,
                    onTap: () => _do(() => Backend.I.dismissReports(ids), 'Dismissed')),
              ]),
            ]);
          }),
        ),
    ]);
  }
}
