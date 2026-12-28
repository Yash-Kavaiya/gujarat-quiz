import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/questions.dart';
import '../../services/backend.dart';
import '../../services/question_import.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'content_editors.dart';
import 'reports.dart';

/// Admin panel: sign in, bulk-upload questions (CSV / JSON), manage the question bank.
/// Open on the web app at  /#/admin
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final be = context.watch<Backend>();
    final canWrite = be.ready && be.isAdmin;
    return Scaffold(
      backgroundColor: t.paper,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 60), children: [
              _header(t, be),
              const SizedBox(height: 16),
              if (!be.ready)
                _Banner(
                  color: t.primary,
                  title: 'Firebase not configured — validate-only mode',
                  body: 'You can check CSV / JSON files here, but uploads need a Firebase project. Run `flutterfire configure` (see README → Firebase setup), then redeploy.',
                )
              else if (!be.hasAccount)
                const _LoginCard()
              else if (!be.isAdmin)
                _Banner(
                  color: t.bad,
                  title: 'Signed in, but not an admin',
                  body: 'Ask the project owner to create a Firestore document  admins/${be.user!.uid}  (any fields, e.g. {"email": "${be.user!.email}"}), then reload this page.',
                  copy: be.user!.uid,
                ),
              const SizedBox(height: 16),
              Wrap(runSpacing: 8, children: [
                for (final (i, l) in const ['Bulk upload', 'Question bank', 'Add one', 'Exams', 'Capsules', 'Papers', 'Reports', 'Server'].indexed)
                  Padding(padding: const EdgeInsets.only(right: 8), child: ChoicePill(l, tab == i, () => setState(() => tab = i))),
              ]),
              const SizedBox(height: 16),
              if (tab == 0) _BulkUpload(canWrite: canWrite),
              if (tab == 1) (canWrite ? const _QuestionBank() : _needAdmin(t)),
              if (tab == 2) _AddOne(canWrite: canWrite),
              if (tab >= 3) (canWrite ? const [ExamsEditor(), CapsulesEditor(), PapersEditor(), ReportsPanel(), ServerPanel()][tab - 3] : _needAdmin(t)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _needAdmin(Tk t) => Container(
        padding: const EdgeInsets.all(24),
        decoration: cardDeco(t),
        child: Text('Sign in as an admin to view and edit the question bank.', style: F.sans(14, c: t.muted)),
      );

  Widget _header(Tk t, Backend be) => Row(children: [
        if (Navigator.of(context).canPop()) ...[IconBtn('←', onTap: () => Navigator.pop(context)), const SizedBox(width: 12)],
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('GUJARAT QUIZ · ADMIN', style: F.eyebrow(t)),
            const SizedBox(height: 2),
            Text('Question manager', style: F.serif(30, c: t.ink, ls: -0.7)),
          ]),
        ),
        _StatusChip(be: be),
        if (be.hasAccount) ...[
          const SizedBox(width: 8),
          SecondaryBtn(compact: true, 'Sign out', fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), onTap: be.signOut),
        ],
      ]);
}

class _StatusChip extends StatelessWidget {
  final Backend be;
  const _StatusChip({required this.be});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final (label, c) = !be.ready
        ? ('Offline', t.muted)
        : be.isAdmin
            ? ('Admin · ${be.user?.email ?? ''}', t.ok)
            : be.hasAccount
                ? (be.user?.email ?? 'Signed in', t.primary)
                : ('Connected', t.primary);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: withA(c, 0.1), borderRadius: BorderRadius.circular(999), border: Border.all(color: withA(c, 0.4))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        ConstrainedBox(constraints: const BoxConstraints(maxWidth: 220), child: Text(label, overflow: TextOverflow.ellipsis, style: F.sans(12, w: FontWeight.w600, c: c))),
      ]),
    );
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final String title, body;
  final String? copy;
  const _Banner({required this.color, required this.title, required this.body, this.copy});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: withA(color, 0.08), borderRadius: BorderRadius.circular(16), border: Border(left: BorderSide(color: color, width: 3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: F.sans(14, w: FontWeight.w700, c: t.ink)),
        const SizedBox(height: 4),
        SelectableText(body, style: F.sans(13, c: t.muted, h: 1.5)),
        if (copy != null) ...[
          const SizedBox(height: 8),
          SecondaryBtn(compact: true, 'Copy UID', fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), onTap: () {
            Clipboard.setData(ClipboardData(text: copy!));
            context.toast('UID copied');
          }),
        ],
      ]),
    );
  }
}

// ─── Login ─────────────────────────────────────────────────────
class _LoginCard extends StatefulWidget {
  const _LoginCard();
  @override
  State<_LoginCard> createState() => _LoginCardState();
}

class _LoginCardState extends State<_LoginCard> {
  final email = TextEditingController(), pass = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await Backend.I.signIn(email.text.trim(), pass.text);
    } catch (e) {
      error = '$e'.replaceAll(RegExp(r'^\[.*?\]\s*'), '');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDeco(t),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Admin sign in', style: F.serif(22, w: FontWeight.w600, c: t.ink)),
        const SizedBox(height: 4),
        Text('Use an email/password user from Firebase Authentication.', style: F.sans(13, c: t.muted)),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 280, child: _Field(ctl: email, hint: 'Email')),
          SizedBox(width: 220, child: _Field(ctl: pass, hint: 'Password', obscure: true, onSubmit: _go)),
          PrimaryBtn(compact: true, busy ? 'Signing in…' : 'Sign in →', onTap: busy ? null : _go),
        ]),
        if (error != null) ...[const SizedBox(height: 10), Text(error!, style: F.sans(12, c: t.bad))],
      ]),
    );
  }
}

class _Field extends StatelessWidget {
  final TextEditingController ctl;
  final String hint;
  final bool obscure;
  final int maxLines;
  final VoidCallback? onSubmit;
  const _Field({required this.ctl, required this.hint, this.obscure = false, this.maxLines = 1, this.onSubmit});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: cardDeco(t, r: 12),
      child: TextField(
        controller: ctl,
        obscureText: obscure,
        maxLines: maxLines,
        minLines: 1,
        onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
        style: F.sans(14, c: t.ink),
        cursorColor: t.primary,
        decoration: InputDecoration(border: InputBorder.none, hintText: hint, hintStyle: F.sans(14, c: t.muted)),
      ),
    );
  }
}

// ─── Bulk upload ───────────────────────────────────────────────
class _BulkUpload extends StatefulWidget {
  final bool canWrite;
  const _BulkUpload({required this.canWrite});
  @override
  State<_BulkUpload> createState() => _BulkUploadState();
}

class _BulkUploadState extends State<_BulkUpload> {
  List<ImportRow> rows = [];
  String? fileName;
  bool skipDupes = true, pasteOpen = false, uploading = false;
  int progress = 0;
  String filter = 'all';
  final paste = TextEditingController();

  @override
  void dispose() {
    paste.dispose();
    super.dispose();
  }

  void _parse(String text, String? name) {
    setState(() {
      fileName = name;
      rows = parseQuestions(text, fileName: name, existing: allQuestions.map((q) => q.q));
      filter = 'all';
    });
  }

  Future<void> _pick() async {
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: const ['csv', 'json', 'txt']);
    if (files.isEmpty) return;
    final f = files.first;
    _parse(await f.xFile.readAsString(), f.name);
  }

  Future<void> _upload() async {
    final items = rows.where((r) => r.errors.isEmpty && (!skipDupes || !r.duplicate)).map((r) => r.data).toList();
    if (items.isEmpty) return;
    final ok = await confirmDialog(context, title: 'Upload ${items.length} questions?', body: 'They go live in the app immediately (active = true).', ok: 'Upload');
    if (!ok) return;
    setState(() {
      uploading = true;
      progress = 0;
    });
    try {
      final n = await Backend.I.uploadQuestions(items, onProgress: (d) => setState(() => progress = d));
      if (!mounted) return;
      context.toast('Uploaded $n questions ✓');
      setState(() => rows = []);
    } catch (e) {
      if (mounted) context.toast('Upload failed: $e');
    }
    if (mounted) setState(() => uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final valid = rows.where((r) => r.errors.isEmpty && !r.duplicate).length;
    final errs = rows.where((r) => r.errors.isNotEmpty).length;
    final dupes = rows.where((r) => r.duplicate && r.errors.isEmpty).length;
    final toUpload = valid + (skipDupes ? 0 : dupes);
    final shown = rows.where((r) => filter == 'all' || (filter == 'errors' && r.errors.isNotEmpty) || (filter == 'dupes' && r.duplicate) || (filter == 'valid' && r.ok)).take(300).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: cardDeco(t),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Bulk upload questions', style: F.serif(22, w: FontWeight.w600, c: t.ink)),
          const SizedBox(height: 4),
          Text('CSV or JSON. Every row is validated before upload; duplicates of existing questions are flagged.', style: F.sans(13, c: t.muted)),
          const SizedBox(height: 16),
          Wrap(spacing: 10, runSpacing: 10, children: [
            PrimaryBtn(compact: true, '⇪ Choose CSV / JSON file', onTap: uploading ? null : _pick),
            SecondaryBtn(compact: true, pasteOpen ? 'Hide paste box' : 'Paste text', onTap: () => setState(() => pasteOpen = !pasteOpen)),
            SecondaryBtn(compact: true, 'Copy CSV template', onTap: () {
              Clipboard.setData(const ClipboardData(text: csvTemplate));
              context.toast('Template copied — paste into Excel / Google Sheets');
            }),
            SecondaryBtn(compact: true, 'Load template as sample', onTap: () => _parse(csvTemplate, 'template.csv')),
          ]),
          if (pasteOpen) ...[
            const SizedBox(height: 12),
            _Field(ctl: paste, hint: 'Paste CSV (with header row) or a JSON array…', maxLines: 8),
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: SecondaryBtn(compact: true, 'Validate pasted text', onTap: () => _parse(paste.text, null))),
          ],
          const SizedBox(height: 16),
          _FormatHelp(),
        ]),
      ),
      if (rows.isNotEmpty) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: cardDeco(t),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(fileName ?? 'Pasted text', style: F.sans(14, w: FontWeight.w700, c: t.ink)),
              const SizedBox(width: 6),
              ChoicePill('All ${rows.length}', filter == 'all', () => setState(() => filter = 'all'), fs: 12),
              ChoicePill('✓ Valid $valid', filter == 'valid', () => setState(() => filter = 'valid'), fs: 12),
              ChoicePill('✕ Errors $errs', filter == 'errors', () => setState(() => filter = 'errors'), fs: 12),
              ChoicePill('≈ Duplicates $dupes', filter == 'dupes', () => setState(() => filter = 'dupes'), fs: 12),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Checkbox(value: skipDupes, activeColor: t.primary, onChanged: (v) => setState(() => skipDupes = v ?? true)),
              Text('Skip duplicates', style: F.sans(13, c: t.ink)),
              const Spacer(),
              if (uploading) ...[
                SizedBox(width: 160, child: Bar(value: toUpload == 0 ? 0 : progress / toUpload, color: t.ok, track: t.soft)),
                const SizedBox(width: 10),
                Text('$progress / $toUpload', style: F.mono(12, c: t.ink)),
              ] else
                PrimaryBtn(compact: true, widget.canWrite ? 'Upload $toUpload questions →' : 'Sign in as admin to upload',
                    bg: t.ok, fg: Colors.white, onTap: widget.canWrite && toUpload > 0 ? _upload : null),
            ]),
            const SizedBox(height: 8),
            for (final r in shown) _RowTile(r),
            if (shown.length == 300) Padding(padding: const EdgeInsets.all(8), child: Text('Showing first 300 rows.', style: F.sans(12, c: t.muted))),
          ]),
        ),
      ],
    ]);
  }
}

class _FormatHelp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: t.soft, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('FORMAT', style: F.eyebrow(t, size: 10)),
        const SizedBox(height: 6),
        SelectableText('CSV columns: ${csvColumns.join(', ')}', style: F.mono(12, w: FontWeight.w500, c: t.ink)),
        const SizedBox(height: 4),
        Text('• answer = A/B/C/D (or 1–4, or the exact option text)   • option_c / option_d optional   • question_gu optional (Gujarati)',
            style: F.sans(12, c: t.muted, h: 1.5)),
        SelectableText('• topic = ${topicLabels.keys.join(' · ')}', style: F.sans(12, c: t.muted, h: 1.5)),
        Text('• JSON: [{"question", "question_gu", "options": [..], "answer": "B", "topic", "explanation"}]', style: F.sans(12, c: t.muted, h: 1.5)),
      ]),
    );
  }
}

class _RowTile extends StatelessWidget {
  final ImportRow r;
  const _RowTile(this.r);
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final opts = (r.data['opts'] as List?)?.cast<String>() ?? const [];
    final a = r.data['answer'] as int? ?? 0;
    final c = r.errors.isNotEmpty ? t.bad : r.duplicate ? t.primary : t.ok;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: withA(c, 0.05), borderRadius: BorderRadius.circular(12), border: Border.all(color: withA(c, 0.3))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 44, child: Text('#${r.line}', style: F.mono(11, w: FontWeight.w500, c: t.muted))),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text((r.data['q'] as String?)?.isNotEmpty == true ? r.data['q'] as String : '(empty)', style: F.sans(13, w: FontWeight.w600, c: t.ink)),
            if (r.data['gu'] != null) Text(r.data['gu'] as String, style: F.sans(12, c: t.muted, italic: true)),
            const SizedBox(height: 4),
            Text(
              [for (var i = 0; i < opts.length; i++) '${i == a ? '✓ ' : ''}${String.fromCharCode(65 + i)}. ${opts[i]}'].join('   '),
              style: F.sans(12, c: t.muted),
            ),
            for (final e in r.errors) Text('✕ $e', style: F.sans(12, w: FontWeight.w600, c: t.bad)),
            if (r.duplicate && r.errors.isEmpty) Text('≈ Already in the question bank (or repeated in this file)', style: F.sans(12, w: FontWeight.w600, c: t.primary)),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: t.card, borderRadius: BorderRadius.circular(999), border: Border.all(color: t.line)),
          child: Text(topicLabels[r.data['topic']] ?? '${r.data['topic']}', style: F.sans(11, w: FontWeight.w600, c: t.ink)),
        ),
      ]),
    );
  }
}

// ─── Question bank (manage) ────────────────────────────────────
class _QuestionBank extends StatefulWidget {
  const _QuestionBank();
  @override
  State<_QuestionBank> createState() => _QuestionBankState();
}

class _QuestionBankState extends State<_QuestionBank> {
  List<(String, Map<String, dynamic>)>? docs;
  int? total;
  String query = '', topic = 'all';
  final selected = <String>{};
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await Backend.I.listQuestions(limit: 500);
      final n = await Backend.I.countQuestions();
      if (!mounted) return;
      setState(() {
        docs = d.map((x) => (x.id, x.data())).toList();
        total = n;
        selected.clear();
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<void> _deleteSelected() async {
    final ok = await confirmDialog(context, title: 'Delete ${selected.length} questions?', body: 'This cannot be undone.', ok: 'Delete', okColor: context.read<Backend>().ready ? const Color(0xFFB23A3A) : null);
    if (!ok) return;
    await Backend.I.deleteQuestions(selected.toList());
    await Backend.I.loadQuestions();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    if (error != null) return Text(error!, style: F.sans(13, c: t.bad));
    if (docs == null) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
    final q = query.toLowerCase();
    final list = docs!.where((d) => (topic == 'all' || d.$2['topic'] == topic) && (q.isEmpty || '${d.$2['q']}'.toLowerCase().contains(q))).toList();
    final counts = <String, int>{};
    for (final d in docs!) {
      counts.update('${d.$2['topic']}', (v) => v + 1, ifAbsent: () => 1);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDeco(t),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('${total ?? docs!.length} live questions in Firestore  ·  ${questionBank.length} built-in', style: F.sans(14, w: FontWeight.w700, c: t.ink))),
          SecondaryBtn(compact: true, '↻ Refresh', fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), onTap: _load),
          if (selected.isNotEmpty) ...[
            const SizedBox(width: 8),
            PrimaryBtn(compact: true, 'Delete ${selected.length}', bg: t.bad, fg: Colors.white, fontSize: 12, pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), onTap: _deleteSelected),
          ],
        ]),
        const SizedBox(height: 12),
        _SearchField(onChanged: (v) => setState(() => query = v)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          ChoicePill('All', topic == 'all', () => setState(() => topic = 'all'), fs: 11),
          for (final e in counts.entries) ChoicePill('${topicLabels[e.key] ?? e.key} ${e.value}', topic == e.key, () => setState(() => topic = e.key), fs: 11),
        ]),
        const SizedBox(height: 8),
        if (list.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text('No questions yet — use Bulk upload.', style: F.sans(13, c: t.muted))),
        for (final (id, m) in list.take(300))
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.line))),
            child: Row(children: [
              Checkbox(
                value: selected.contains(id), activeColor: t.primary,
                onChanged: (v) => setState(() => v == true ? selected.add(id) : selected.remove(id)),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${m['q']}', style: F.sans(13, w: FontWeight.w600, c: m['active'] == true ? t.ink : t.muted)),
                  Text('${topicLabels[m['topic']] ?? m['topic']} · ✓ ${(m['opts'] as List)[(m['answer'] as int).clamp(0, (m['opts'] as List).length - 1)]}',
                      style: F.sans(11, c: t.muted)),
                ]),
              ),
              Text(m['active'] == true ? 'Live' : 'Hidden', style: F.sans(11, w: FontWeight.w600, c: m['active'] == true ? t.ok : t.muted)),
              Switch(
                value: m['active'] == true, activeThumbColor: t.ok,
                onChanged: (v) async {
                  await Backend.I.setQuestionActive(id, v);
                  setState(() => m['active'] = v);
                },
              ),
            ]),
          ),
      ]),
    );
  }
}

class _SearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _SearchField({required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: cardDeco(t, r: 12),
      child: TextField(
        onChanged: onChanged,
        style: F.sans(14, c: t.ink),
        decoration: InputDecoration(border: InputBorder.none, hintText: '⌕  Search questions', hintStyle: F.sans(14, c: t.muted)),
      ),
    );
  }
}

// ─── Add single question ───────────────────────────────────────
class _AddOne extends StatefulWidget {
  final bool canWrite;
  const _AddOne({required this.canWrite});
  @override
  State<_AddOne> createState() => _AddOneState();
}

class _AddOneState extends State<_AddOne> {
  final q = TextEditingController(), gu = TextEditingController(), why = TextEditingController();
  final opts = List.generate(4, (_) => TextEditingController());
  int answer = 0;
  String topic = 'history';
  List<String> errors = [];
  bool busy = false;

  @override
  void dispose() {
    for (final c in [q, gu, why, ...opts]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final rows = parseQuestions(
      '[${_json()}]',
      existing: allQuestions.map((x) => x.q),
    );
    final r = rows.first;
    setState(() => errors = [...r.errors, if (r.duplicate) 'This question already exists']);
    if (errors.isNotEmpty) return;
    setState(() => busy = true);
    try {
      await Backend.I.uploadQuestions([r.data]);
      if (!mounted) return;
      context.toast('Question added ✓');
      for (final c in [q, gu, why, ...opts]) {
        c.clear();
      }
    } catch (e) {
      if (mounted) context.toast('Failed: $e');
    }
    if (mounted) setState(() => busy = false);
  }

  String _json() {
    String esc(String s) => s.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll('\n', r'\n');
    final o = opts.map((c) => '"${esc(c.text.trim())}"').join(',');
    return '{"question":"${esc(q.text.trim())}","question_gu":"${esc(gu.text.trim())}","options":[$o],"answer":"${String.fromCharCode(65 + answer)}","topic":"$topic","explanation":"${esc(why.text.trim())}"}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: cardDeco(t),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Add a question', style: F.serif(22, w: FontWeight.w600, c: t.ink)),
        const SizedBox(height: 14),
        _Field(ctl: q, hint: 'Question (English)', maxLines: 3),
        const SizedBox(height: 8),
        _Field(ctl: gu, hint: 'પ્રશ્ન (Gujarati, optional)', maxLines: 2),
        const SizedBox(height: 12),
        Text('Options — tap the letter to mark the correct answer', style: F.sans(12, c: t.muted)),
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Tap(
                onTap: () => setState(() => answer = i),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: answer == i ? t.ok : t.soft, borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: Text(String.fromCharCode(65 + i), style: F.mono(13, c: answer == i ? Colors.white : t.ink)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _Field(ctl: opts[i], hint: 'Option ${String.fromCharCode(65 + i)}${i >= 2 ? ' (optional)' : ''}')),
            ]),
          ),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final k in topicLabels.keys) ChoicePill(topicLabels[k]!, topic == k, () => setState(() => topic = k), fs: 11),
        ]),
        const SizedBox(height: 12),
        _Field(ctl: why, hint: 'Explanation (shown after answering)', maxLines: 3),
        for (final e in errors) Padding(padding: const EdgeInsets.only(top: 6), child: Text('✕ $e', style: F.sans(12, w: FontWeight.w600, c: t.bad))),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryBtn(compact: true, widget.canWrite ? (busy ? 'Saving…' : 'Save question →') : 'Sign in as admin to save', onTap: widget.canWrite && !busy ? _save : null),
        ),
      ]),
    );
  }
}
