import 'dart:convert';

import '../data/questions.dart';

/// One parsed row from a bulk upload, with validation errors (if any).
class ImportRow {
  final int line;
  final Map<String, dynamic> data; // Firestore-ready question map
  final List<String> errors;
  bool duplicate;
  ImportRow(this.line, this.data, this.errors, {this.duplicate = false});
  bool get ok => errors.isEmpty && !duplicate;
}

/// CSV columns (header row required, order doesn't matter, case-insensitive):
const csvColumns = ['question', 'question_gu', 'option_a', 'option_b', 'option_c', 'option_d', 'answer', 'topic', 'explanation', 'paper'];

const csvTemplate = 'question,question_gu,option_a,option_b,option_c,option_d,answer,topic,explanation\n'
    '"Who was the first Chief Minister of Gujarat?","ગુજરાતના પ્રથમ મુખ્યમંત્રી કોણ હતા?",Morarji Desai,Jivraj Narayan Mehta,Balwantrai Mehta,Hitendra Desai,B,history,"Dr. Jivraj Mehta served as CM from 1 May 1960 to 1963."\n'
    '"What is 15% of 200?",,20,25,30,35,C,aptitude,"200 × 15 / 100 = 30."\n';

/// RFC-4180-style CSV parser: quoted fields, escaped quotes (""), newlines inside quotes, BOM, CRLF.
List<List<String>> parseCsv(String input) {
  var s = input.startsWith('﻿') ? input.substring(1) : input;
  s = s.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < s.length && s[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(c);
      }
    } else if (c == '"') {
      inQuotes = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\n') {
      row.add(field.toString());
      field.clear();
      if (row.any((f) => f.trim().isNotEmpty)) rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
  }
  row.add(field.toString());
  if (row.any((f) => f.trim().isNotEmpty)) rows.add(row);
  return rows;
}

String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9઀-૿]+'), ' ').trim();

/// Parses CSV or JSON text into validated rows. `existing` = question texts already in the bank (for dedupe).
List<ImportRow> parseQuestions(String text, {String? fileName, Iterable<String> existing = const []}) {
  final trimmed = text.trimLeft();
  final isJson = (fileName?.toLowerCase().endsWith('.json') ?? false) || trimmed.startsWith('[') || trimmed.startsWith('{');
  final raw = <(int, Map<String, dynamic>)>[];
  final out = <ImportRow>[];

  if (isJson) {
    try {
      var decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['questions'] is List) decoded = decoded['questions'];
      if (decoded is! List) return [ImportRow(1, {}, ['JSON must be an array of questions (or {"questions": [...]})'])];
      for (var i = 0; i < decoded.length; i++) {
        final m = decoded[i];
        if (m is Map) {
          raw.add((i + 1, Map<String, dynamic>.from(m)));
        } else {
          out.add(ImportRow(i + 1, {}, ['Item is not an object']));
        }
      }
    } catch (e) {
      return [ImportRow(1, {}, ['Invalid JSON: $e'])];
    }
  } else {
    final rows = parseCsv(text);
    if (rows.isEmpty) return [];
    final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
    final missing = ['question', 'option_a', 'option_b', 'answer', 'topic'].where((c) => !header.contains(c)).toList();
    if (missing.isNotEmpty) return [ImportRow(1, {}, ['Header row is missing column(s): ${missing.join(', ')}'])];
    for (var r = 1; r < rows.length; r++) {
      final m = <String, dynamic>{};
      for (var c = 0; c < header.length && c < rows[r].length; c++) {
        m[header[c]] = rows[r][c].trim();
      }
      m['options'] = [m['option_a'], m['option_b'], m['option_c'], m['option_d']]
          .whereType<String>()
          .where((o) => o.isNotEmpty)
          .toList();
      raw.add((r + 1, m));
    }
  }

  final seen = existing.map(_norm).toSet();
  for (final (line, m) in raw) {
    final errors = <String>[];
    final q = (m['question'] ?? m['q'] ?? '').toString().trim();
    final gu = (m['question_gu'] ?? m['gu'] ?? '').toString().trim();
    final opts = ((m['options'] ?? m['opts']) as List? ?? const []).map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    final topic = (m['topic'] ?? '').toString().trim().toLowerCase();
    final why = (m['explanation'] ?? m['why'] ?? '').toString().trim();
    final paper = (m['paper'] ?? '').toString().trim();
    final ansRaw = (m['answer'] ?? '').toString().trim();

    if (q.isEmpty) errors.add('Question text is empty');
    if (opts.length < 2) errors.add('Needs at least 2 options');
    if (opts.length > 6) errors.add('At most 6 options');
    if (opts.toSet().length != opts.length) errors.add('Duplicate options');
    if (!topicLabels.containsKey(topic)) errors.add('Unknown topic "$topic" (use: ${topicLabels.keys.join(', ')})');

    // Answer: letter (A–F), 1-based number, or the exact option text.
    int? answer;
    final up = ansRaw.toUpperCase();
    if (RegExp(r'^[A-F]$').hasMatch(up)) {
      answer = up.codeUnitAt(0) - 65;
    } else if (int.tryParse(ansRaw) != null) {
      answer = int.parse(ansRaw) - 1;
    } else if (ansRaw.isNotEmpty) {
      final i = opts.indexWhere((o) => o.toLowerCase() == ansRaw.toLowerCase());
      if (i >= 0) answer = i;
    }
    if (m['answer'] is int) answer = m['answer'] as int; // JSON: 0-based index
    if (answer == null || answer < 0 || answer >= opts.length) errors.add('Answer "$ansRaw" doesn\'t match an option (use A–${String.fromCharCode(64 + opts.length.clamp(1, 6))})');

    final data = <String, dynamic>{
      'q': q,
      if (gu.isNotEmpty) 'gu': gu,
      'opts': opts,
      'answer': answer ?? 0,
      'topic': topic,
      'why': why,
      if (paper.isNotEmpty) 'paper': paper,
      'active': true,
    };
    final key = _norm(q);
    final dup = q.isNotEmpty && seen.contains(key);
    if (!dup) seen.add(key);
    out.add(ImportRow(line, data, errors, duplicate: dup));
  }
  out.sort((a, b) => a.line.compareTo(b.line));
  return out;
}

/// Converts a Firestore question map to the in-app model.
Question? questionFromMap(String id, Map<String, dynamic> m) {
  try {
    final opts = List<String>.from(m['opts'] as List);
    final a = m['answer'] as int;
    if (opts.length < 2 || a < 0 || a >= opts.length) return null;
    return Question(id, m['topic'] as String, m['q'] as String, opts, a, (m['why'] ?? '') as String,
        gu: m['gu'] as String?, paper: m['paper'] as String?);
  } catch (_) {
    return null;
  }
}
