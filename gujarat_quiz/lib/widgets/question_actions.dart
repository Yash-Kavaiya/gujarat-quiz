import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/questions.dart';
import '../services/backend.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'common.dart';

const reportReasons = {
  'wrong_answer': 'The answer is wrong',
  'typo': 'Spelling or translation mistake',
  'outdated': 'Out of date',
  'other': 'Something else',
};

/// "Save" and "Report" under an answered question.
class QuestionActions extends StatelessWidget {
  final Question q;
  const QuestionActions(this.q, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final app = context.watch<AppState>();
    final saved = app.savedQuestions.contains(q.id);
    Widget btn(String label, Color c, VoidCallback onTap) => Semantics(
          button: true,
          child: Tap(
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4), child: Text(label, style: F.sans(12, w: FontWeight.w600, c: c))),
          ),
        );
    return Row(children: [
      btn(saved ? '★ Saved' : '☆ Save', saved ? t.primary : t.muted, () {
        if (!app.toggleSaved(q.id)) context.toast('You can save up to ${Keep.saved} questions.');
      }),
      const SizedBox(width: 14),
      btn('⚑ Report a mistake', t.muted, () => showGqSheet(context, (_) => _ReportSheet(q))),
    ]);
  }
}

class _ReportSheet extends StatefulWidget {
  final Question q;
  const _ReportSheet(this.q);
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  final note = TextEditingController();
  String reason = 'wrong_answer';
  bool busy = false;
  String? error;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await Backend.I.reportQuestion(widget.q, reason, note.text.trim());
      if (!mounted) return;
      context.toast('Report sent. Thank you!');
      Navigator.pop(context);
    } on ServerError catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('What\'s wrong with it?', style: F.serif(24, w: FontWeight.w600, c: t.ink)),
        const SizedBox(height: 6),
        Text(widget.q.q, maxLines: 2, overflow: TextOverflow.ellipsis, style: F.sans(13, c: t.muted, h: 1.4)),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in reportReasons.entries) ChoicePill(e.value, reason == e.key, () => setState(() => reason = e.key), fs: 12),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: cardDeco(t, r: 14),
          child: TextField(
            controller: note, maxLength: 500, minLines: 2, maxLines: 4, style: F.sans(14, c: t.ink), cursorColor: t.primary,
            decoration: InputDecoration(border: InputBorder.none, hintText: 'Details or a source (optional)', hintStyle: F.sans(14, c: t.muted)),
          ),
        ),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: F.sans(12, c: t.bad))),
        const SizedBox(height: 14),
        PrimaryBtn(busy ? 'Sending…' : 'Send report', onTap: busy ? null : _send),
      ]),
    );
  }
}
