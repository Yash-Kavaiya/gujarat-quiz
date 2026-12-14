import 'package:flutter_test/flutter_test.dart';
import 'package:gujarat_quiz/services/question_import.dart';

void main() {
  test('CSV parser handles quotes, commas, newlines and BOM', () {
    final rows = parseCsv('﻿a,b,c\r\n"x, y","he said ""hi""","line1\nline2"\n\n');
    expect(rows.length, 2);
    expect(rows[1], ['x, y', 'he said "hi"', 'line1\nline2']);
  });

  test('template parses into 2 valid questions', () {
    final r = parseQuestions(csvTemplate);
    expect(r.length, 2);
    expect(r.every((x) => x.ok), isTrue);
    expect(r[0].data['answer'], 1);
    expect(r[0].data['gu'], isNotNull);
    expect(r[1].data['opts'], ['20', '25', '30', '35']);
  });

  test('validation catches bad answer, topic, missing options', () {
    const csv = 'question,option_a,option_b,answer,topic\n'
        'Q1,Yes,No,E,history\n'
        'Q2,Only,,A,history\n'
        'Q3,Yes,No,A,cricket\n'
        'Q4,Yes,No,No,polity\n';
    final r = parseQuestions(csv);
    expect(r[0].errors.single, contains('Answer'));
    expect(r[1].errors.single, contains('at least 2'));
    expect(r[2].errors.single, contains('Unknown topic'));
    expect(r[3].ok, isTrue);
    expect(r[3].data['answer'], 1); // matched by option text
  });

  test('missing header columns are reported', () {
    final r = parseQuestions('foo,bar\n1,2');
    expect(r.single.errors.single, contains('missing column'));
  });

  test('duplicates flagged against existing bank and within file', () {
    const csv = 'question,option_a,option_b,answer,topic\nWhat is 2+2?,3,4,B,aptitude\nwhat is 2 + 2,3,4,B,aptitude\nNew one,a,b,A,gk\n';
    final r = parseQuestions(csv, existing: ['Something else']);
    expect(r[0].duplicate, isFalse);
    expect(r[1].duplicate, isTrue);
    final r2 = parseQuestions(csv, existing: ['New one']);
    expect(r2[2].duplicate, isTrue);
  });

  test('JSON input with numeric and letter answers', () {
    final r = parseQuestions('{"questions":[{"question":"A?","options":["x","y","z"],"answer":2,"topic":"science"},'
        '{"q":"B?","opts":["x","y"],"answer":"A","topic":"science","why":"because"}]}');
    expect(r.every((x) => x.ok), isTrue);
    expect(r[0].data['answer'], 2);
    expect(r[1].data['why'], 'because');
  });

  test('questionFromMap rejects malformed docs', () {
    expect(questionFromMap('x', {'q': 'A', 'opts': ['a', 'b'], 'answer': 1, 'topic': 'gk'})?.answer, 1);
    expect(questionFromMap('x', {'q': 'A', 'opts': ['a'], 'answer': 3, 'topic': 'gk'}), isNull);
    expect(questionFromMap('x', {'q': 'A'}), isNull);
  });
}
