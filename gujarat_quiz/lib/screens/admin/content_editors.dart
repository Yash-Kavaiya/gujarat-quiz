import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/categories.dart';
import '../../data/questions.dart';
import '../../services/backend.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

enum FieldType { text, multiline, lines, integer, date, boolean, color, category }

class FieldSpec {
  final String key, label;
  final FieldType type;
  final bool required;
  const FieldSpec(this.key, this.label, this.type, {this.required = false});
}

const capsuleColors = [0xFF4A48C4, 0xFFD97A1C, 0xFF2F7D4F, 0xFFB23A3A, 0xFF2A3668, 0xFF8D5A97];

/// Generic list + form editor for an admin-managed Firestore collection.
class DocEditor extends StatefulWidget {
  final String collection, title, help;
  final List<FieldSpec> fields;
  final String Function(Map<String, dynamic>) titleOf, subtitleOf;
  final String? orderBy;
  /// Adds derived fields before saving (e.g. paper key); return an error string to block saving.
  final String? Function(Map<String, dynamic>)? prepare;
  final String Function(Map<String, dynamic>)? idFor;
  const DocEditor({
    super.key, required this.collection, required this.title, required this.help, required this.fields,
    required this.titleOf, required this.subtitleOf, this.orderBy, this.prepare, this.idFor,
  });
  @override
  State<DocEditor> createState() => _DocEditorState();
}

class _DocEditorState extends State<DocEditor> {
  List<(String, Map<String, dynamic>)>? docs;
  String? editingId; // null = not editing; '' = new
  final ctl = <String, TextEditingController>{};
  final values = <String, dynamic>{};
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final d = await Backend.I.listDocs(widget.collection, orderBy: widget.orderBy);
    if (mounted) setState(() => docs = d);
  }

  void _edit(String id, Map<String, dynamic> m) {
    setState(() {
      editingId = id;
      error = null;
      values.clear();
      for (final f in widget.fields) {
        final v = m[f.key];
        switch (f.type) {
          case FieldType.boolean:
            values[f.key] = v == true;
          case FieldType.color:
            values[f.key] = (v as num?)?.toInt() ?? capsuleColors.first;
          default:
            (ctl[f.key] ??= TextEditingController()).text = f.type == FieldType.lines && v is List ? v.join('\n') : (v ?? '').toString();
        }
      }
    });
  }

  Future<void> _save() async {
    final data = <String, dynamic>{};
    for (final f in widget.fields) {
      final raw = ctl[f.key]?.text.trim() ?? '';
      switch (f.type) {
        case FieldType.boolean:
        case FieldType.color:
          data[f.key] = values[f.key];
        case FieldType.integer:
          final n = int.tryParse(raw);
          if (n == null && (f.required || raw.isNotEmpty)) return setState(() => error = '${f.label} must be a number');
          data[f.key] = n ?? 0;
        case FieldType.date:
          if (raw.isNotEmpty && DateTime.tryParse(raw) == null) return setState(() => error = '${f.label} must be YYYY-MM-DD (or empty for TBA)');
          data[f.key] = raw.isEmpty ? null : raw;
        case FieldType.lines:
          data[f.key] = raw.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
        case FieldType.category:
          if (!categoriesById.containsKey(raw)) return setState(() => error = '${f.label}: unknown category id "$raw"');
          data[f.key] = raw;
        default:
          data[f.key] = raw;
      }
      if (f.required && (data[f.key] == null || data[f.key] == '' || (data[f.key] is List && (data[f.key] as List).isEmpty))) {
        return setState(() => error = '${f.label} is required');
      }
    }
    final err = widget.prepare?.call(data);
    if (err != null) return setState(() => error = err);
    setState(() => busy = true);
    try {
      final id = editingId!.isEmpty ? widget.idFor?.call(data) : editingId;
      await Backend.I.saveDoc(widget.collection, id, data);
      await Backend.I.loadContent();
      if (mounted) context.toast('Saved ✓');
      setState(() => editingId = null);
      await _load();
    } catch (e) {
      setState(() => error = '$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> _delete(String id, String name) async {
    final ok = await confirmDialog(context, title: 'Delete "$name"?', body: 'This removes it from the app for everyone.', ok: 'Delete', okColor: context.read<Backend>().ready ? const Color(0xFFB23A3A) : null);
    if (!ok) return;
    await Backend.I.deleteDoc(widget.collection, id);
    await Backend.I.loadContent();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDeco(t),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(widget.title, style: F.serif(22, w: FontWeight.w600, c: t.ink))),
          if (editingId == null) PrimaryBtn('+ Add', compact: true, fontSize: 13, pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 9), onTap: () => _edit('', {})),
        ]),
        const SizedBox(height: 4),
        Text(widget.help, style: F.sans(13, c: t.muted, h: 1.4)),
        const SizedBox(height: 14),
        if (editingId != null) _form(t) else if (docs == null)
          const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()))
        else if (docs!.isEmpty)
          Text('Nothing in Firestore yet — the app shows its built-in content. Use "Copy built-in content" in the Server tab to start from it.', style: F.sans(13, c: t.muted, h: 1.4))
        else
          for (final (id, m) in docs!)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.titleOf(m), style: F.sans(14, w: FontWeight.w600, c: t.ink)),
                    Text(widget.subtitleOf(m), style: F.sans(12, c: t.muted)),
                  ]),
                ),
                SecondaryBtn('Edit', compact: true, fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), onTap: () => _edit(id, m)),
                const SizedBox(width: 6),
                SecondaryBtn('Delete', compact: true, fg: t.bad, fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), onTap: () => _delete(id, widget.titleOf(m))),
              ]),
            ),
      ]),
    );
  }

  Widget _form(Tk t) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final f in widget.fields) ...[
        Text(f.label + (f.required ? ' *' : ''), style: F.sans(12, w: FontWeight.w600, c: t.muted)),
        const SizedBox(height: 4),
        switch (f.type) {
          FieldType.boolean => Align(
              alignment: Alignment.centerLeft,
              child: Switch(value: values[f.key] == true, activeThumbColor: t.ok, onChanged: (v) => setState(() => values[f.key] = v)),
            ),
          FieldType.color => Wrap(spacing: 8, children: [
              for (final c in capsuleColors)
                Tap(
                  onTap: () => setState(() => values[f.key] = c),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle, border: Border.all(color: values[f.key] == c ? t.ink : Colors.transparent, width: 3)),
                  ),
                ),
            ]),
          _ => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: cardDeco(t, r: 12),
              child: TextField(
                controller: ctl[f.key] ??= TextEditingController(),
                maxLines: f.type == FieldType.multiline || f.type == FieldType.lines ? 5 : 1,
                minLines: 1,
                keyboardType: f.type == FieldType.integer ? TextInputType.number : null,
                style: F.sans(14, c: t.ink),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: switch (f.type) {
                    FieldType.date => 'YYYY-MM-DD (empty = TBA)',
                    FieldType.lines => 'One item per line',
                    FieldType.category => 'Category id, e.g. ${categories.take(4).map((c) => c.id).join(', ')}…',
                    _ => null,
                  },
                  hintStyle: F.sans(13, c: t.muted),
                ),
              ),
            ),
        },
        const SizedBox(height: 12),
      ],
      if (error != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text('✕ $error', style: F.sans(12, w: FontWeight.w600, c: t.bad))),
      Row(children: [
        PrimaryBtn(busy ? 'Saving…' : 'Save', compact: true, onTap: busy ? null : _save),
        const SizedBox(width: 8),
        SecondaryBtn('Cancel', compact: true, onTap: () => setState(() => editingId = null)),
      ]),
    ]);
  }
}

// ─── Concrete editors ─────────────────────────────────────────
class ExamsEditor extends StatelessWidget {
  const ExamsEditor({super.key});
  @override
  Widget build(BuildContext context) => DocEditor(
        collection: 'exams',
        title: 'Exam calendar',
        help: 'Shown in the Exam hub with live day countdowns. Leave the date empty for "TBA".',
        fields: const [
          FieldSpec('name', 'Exam name', FieldType.text, required: true),
          FieldSpec('date', 'Exam date', FieldType.date),
          FieldSpec('posts', 'Number of posts', FieldType.integer),
          FieldSpec('status', 'Status (e.g. Applications open)', FieldType.text),
        ],
        titleOf: (m) => '${m['name']}',
        subtitleOf: (m) => '${m['date'] ?? 'TBA'} · ${m['posts'] ?? 0} posts · ${m['status'] ?? ''}',
      );
}

class CapsulesEditor extends StatelessWidget {
  const CapsulesEditor({super.key});
  @override
  Widget build(BuildContext context) => DocEditor(
        collection: 'capsules',
        title: 'Study capsules',
        help: 'Short revision notes. The first three appear as tabs; the rest under "More for you". "Quiz me" opens the chosen category.',
        orderBy: 'order',
        fields: const [
          FieldSpec('title', 'Title', FieldType.text, required: true),
          FieldSpec('gu', 'Gujarati title', FieldType.text),
          FieldSpec('topic', 'Topic label (e.g. Polity)', FieldType.text, required: true),
          FieldSpec('tldr', 'TL;DR (one line)', FieldType.multiline, required: true),
          FieldSpec('points', 'Key points', FieldType.lines, required: true),
          FieldSpec('mins', 'Reading time (minutes)', FieldType.integer),
          FieldSpec('qs', 'Questions in its quiz', FieldType.integer),
          FieldSpec('catId', 'Quiz category id', FieldType.category, required: true),
          FieldSpec('order', 'Sort order (0 = first)', FieldType.integer),
          FieldSpec('color', 'Accent colour', FieldType.color),
        ],
        titleOf: (m) => '${m['title']}',
        subtitleOf: (m) => '${m['topic']} · ${m['mins'] ?? 3}-min · quiz: ${m['catId']}',
      );
}

class PapersEditor extends StatelessWidget {
  const PapersEditor({super.key});
  @override
  Widget build(BuildContext context) => DocEditor(
        collection: 'papers',
        title: 'Previous-year papers',
        help: 'To fill a paper, bulk-upload its questions with the "paper" column set to exactly "YEAR · TITLE" (shown under each paper). Free papers cost nothing; others unlock for 80 coins.',
        fields: const [
          FieldSpec('year', 'Year', FieldType.text, required: true),
          FieldSpec('title', 'Paper title', FieldType.text, required: true),
          FieldSpec('qs', 'Number of questions', FieldType.integer),
          FieldSpec('free', 'Free paper', FieldType.boolean),
        ],
        prepare: (d) {
          d['key'] = '${d['year']} · ${d['title']}';
          return null;
        },
        idFor: (d) => '${d['key']}'.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-'),
        titleOf: (m) => '${m['year']} · ${m['title']}${m['free'] == true ? '  (free)' : ''}',
        subtitleOf: (m) {
          final tagged = allQuestions.where((q) => q.paper == m['key']).length;
          return 'paper key: ${m['key']} · $tagged questions uploaded';
        },
      );
}

/// Server switches, seeding and announcements.
class ServerPanel extends StatefulWidget {
  const ServerPanel({super.key});
  @override
  State<ServerPanel> createState() => _ServerPanelState();
}

class _ServerPanelState extends State<ServerPanel> {
  final title = TextEditingController(), body = TextEditingController();
  String kind = 'exam';
  bool busy = false;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> _run(String done, Future<void> Function() f) async {
    setState(() => busy = true);
    try {
      await f();
      if (mounted) context.toast(done);
    } catch (e) {
      if (mounted) context.toast('Failed: $e');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final be = context.watch<Backend>();
    Widget card(String h, String sub, List<Widget> children) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(20),
          decoration: cardDeco(t),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(h, style: F.serif(20, w: FontWeight.w600, c: t.ink)),
            const SizedBox(height: 4),
            Text(sub, style: F.sans(13, c: t.muted, h: 1.45)),
            const SizedBox(height: 12),
            ...children,
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      card('1 · Copy built-in data to Firestore',
          'Run once after setup. Server grading needs every question in Firestore, and copying the content lets you edit the built-in study capsules. Exams and past papers have no built-in data: add the real ones in their tabs. If you uploaded questions before this version, click Prepare questions once (needs Cloud Functions): it makes quizzes cheaper to run and lets phones download only what changed.', [
        Wrap(spacing: 8, runSpacing: 8, children: [
          PrimaryBtn('Copy ${questionBank.length} built-in questions', compact: true, fontSize: 13, onTap: busy ? null : () => _run('Questions copied ✓', () async {
                await Backend.I.seedBuiltInQuestions();
                await Backend.I.loadQuestions();
              })),
          SecondaryBtn('Prepare questions', compact: true, fontSize: 13, onTap: busy ? null : () => _run('Questions prepared ✓', () async {
                await Backend.I.call('prepareQuestions');
                await Backend.I.refreshQuestionStats();
                await Backend.I.loadQuestions();
              })),
          SecondaryBtn('Copy built-in content', compact: true, fontSize: 13, onTap: busy ? null : () => _run('Content copied ✓', () async {
                await Backend.I.seedBuiltInContent();
                await Backend.I.loadContent();
              })),
        ]),
      ]),
      card('2 · Server economy', 'When on, coins, rewards, streak bonuses, leaderboard points, referrals, duel stakes and purchases are decided by Cloud Functions and can\'t be faked. '
          'Deploy the functions first (README → Cloud Functions). Players\' devices switch on next launch and start a fresh server wallet with the 500-coin signup bonus.', [
        Row(children: [
          Switch(
            value: be.serverEconomy, activeThumbColor: t.ok,
            onChanged: busy
                ? null
                : (v) async {
                    final ok = await confirmDialog(context,
                        title: v ? 'Turn on server economy?' : 'Turn off server economy?',
                        body: v ? 'Make sure Cloud Functions are deployed and step 1 is done, or quizzes will fail to start.' : 'Coins go back to being tracked on each device.',
                        ok: v ? 'Turn on' : 'Turn off');
                    if (ok) await _run(v ? 'Server economy ON' : 'Server economy OFF', () => Backend.I.setServerEconomy(v));
                  },
          ),
          const SizedBox(width: 8),
          Text(be.serverEconomy ? 'ON — server is authoritative' : 'OFF — coins tracked on device', style: F.sans(14, w: FontWeight.w600, c: be.serverEconomy ? t.ok : t.muted)),
        ]),
      ]),
      card('3 · Send an announcement', 'Appears in every player\'s Inbox and is pushed to phones subscribed to notifications (requires Cloud Functions).', [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: cardDeco(t, r: 12),
          child: TextField(controller: title, style: F.sans(14, c: t.ink), decoration: InputDecoration(border: InputBorder.none, hintText: 'Title, e.g. GSSSB CCE notification out', hintStyle: F.sans(13, c: t.muted))),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          decoration: cardDeco(t, r: 12),
          child: TextField(controller: body, maxLines: 3, minLines: 1, style: F.sans(14, c: t.ink), decoration: InputDecoration(border: InputBorder.none, hintText: 'Details', hintStyle: F.sans(13, c: t.muted))),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, children: [
          for (final k in const [('exam', 'Exam'), ('note', 'Study note'), ('coin', 'Offer'), ('streak', 'Reminder')])
            ChoicePill(k.$2, kind == k.$1, () => setState(() => kind = k.$1), fs: 12),
        ]),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryBtn('Send to everyone →', compact: true, onTap: busy
              ? null
              : () => _run('Announcement sent ✓', () async {
                    if (title.text.trim().isEmpty) throw 'Title required';
                    await Backend.I.call('broadcast', {'title': title.text.trim(), 'body': body.text.trim(), 'kind': kind});
                    title.clear();
                    body.clear();
                  })),
        ),
      ]),
    ]);
  }
}
