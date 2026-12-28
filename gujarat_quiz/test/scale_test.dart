import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gujarat_quiz/data/categories.dart';
import 'package:gujarat_quiz/data/questions.dart';
import 'package:gujarat_quiz/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> player(DateTime Function() clock) async {
  SharedPreferences.setMockInitialValues({});
  final s = AppState()..clock = clock;
  await s.load();
  await s.completeOnboarding(goalId: 'gpsc', displayName: 'Test User');
  return s;
}

Question q(String id, String topic, {String text = 'Q?', String? paper}) => Question(id, topic, text, const ['a', 'b'], 0, '', paper: paper);

void main() {
  tearDown(() {
    applyQuestions(reset: true);
    remoteTopicCounts = remotePaperCounts = null;
  });

  test('bank: Firestore copy replaces the built-in one, hidden questions disappear', () {
    final n = allQuestions.length;
    final first = questionBank.first;
    applyQuestions(upserts: [q(first.id, first.topic, text: 'edited'), q('new', 'polity', paper: '2025 · X')]);
    expect(allQuestions.length, n + 1);
    expect(qByIdOrNull(first.id)!.q, 'edited');
    expect(paperQuestions('2025 · X').single.id, 'new');
    applyQuestions(removed: [first.id, 'new']);
    expect(qByIdOrNull(first.id), isNull);
    expect(questionGone(first.id), isTrue);
    expect(allQuestions.length, n - 1);
    expect(paperCount('2025 · X'), 0);
  });

  test('bank: 20,000 questions, look-ups and counts stay fast', () {
    applyQuestions(upserts: [for (var i = 0; i < 20000; i++) q('x$i', topicLabels.keys.elementAt(i % topicLabels.length))]);
    qByIdOrNull('x1'); // builds the index
    final sw = Stopwatch()..start();
    for (var i = 0; i < 1000; i++) {
      expect(qByIdOrNull('x${i * 19}'), isNotNull);
      for (final c in categories) {
        c.qCount;
      }
    }
    expect(sw.elapsedMilliseconds, lessThan(500)); // 26,000 look-ups
    final picked = pickQuestions(catById('gpsc'), 10);
    expect(picked.map((x) => x.id).toSet().length, 10);
  });

  test('published counts drive category and mock sizes', () {
    remoteTopicCounts = {'polity': 900, 'aptitude': 10};
    expect(catById('pol').qCount, 900);
    expect(catById('gpsc').qCount, 910);
    expect(mockPaperSize, sectionCap + 10);
  });

  test('3 years of heavy play: synced data stays small, lifetime stats are exact', () async {
    var now = DateTime(2026, 1, 1, 10);
    final s = await player(() => now);
    final qs = questionBank.take(10).toList();
    var correct = 0;
    for (var i = 0; i < 1100; i++) {
      final k = i % 11;
      correct += k;
      await s.finishQuiz(catId: 'gpsc', kind: 'practice', questions: qs, totalSecs: 100,
          choices: [for (var j = 0; j < 10; j++) j < k ? qs[j].answer : (qs[j].answer + 1) % 4]);
      now = now.add(const Duration(days: 1));
    }
    expect(s.history.length, Keep.history);
    expect(s.quizzesTaken, 1100);
    expect(s.accuracy, (correct * 100 / 11000).round());
    expect(s.streak, 1100);
    expect(s.playedDays.length, Keep.days);
    expect(s.txns.length, lessThanOrEqualTo(Keep.txns));
    final stored = (await SharedPreferences.getInstance()).getString('gq_state_v1')!;
    expect(utf8.encode(stored).length, lessThan(200 * 1024));
    // survives a restart
    final s2 = AppState()..clock = () => now;
    await s2.load();
    expect(s2.quizzesTaken, 1100);
    expect(s2.accuracy, s.accuracy);
  });

  test('daily reward: once a day, bonus on day 7, restarts after a gap', () async {
    var now = DateTime(2026, 12, 1, 9);
    final s = await player(() => now);
    final got = <int>[];
    for (var i = 0; i < 7; i++) {
      got.add(await s.claimDaily());
      expect(s.canCheckin, isFalse);
      expect(await s.claimDaily(), 0);
      now = now.add(const Duration(days: 1));
    }
    expect(got, [20, 20, 20, 20, 20, 20, 120]);
    expect(s.coins, 500 + 240);
    now = now.add(const Duration(days: 1));
    expect(s.nextCheckinStreak, 1);
  });

  test('smart practice picks the weakest topics', () async {
    final s = await player(() => DateTime(2026, 12, 7));
    expect(s.smartTopics, isEmpty);
    Future<void> play(String topic, int right) {
      final qs = [for (var i = 0; i < 5; i++) q('$topic$i', topic)];
      return s.finishQuiz(catId: 'gpsc', kind: 'practice', questions: qs, choices: [for (var i = 0; i < 5; i++) i < right ? 0 : 1], totalSecs: 10);
    }

    await play('polity', 5);
    await play('science', 1);
    await play('history', 3);
    expect(s.smartTopics, ['science', 'history']);
  });

  test('saved questions persist; revising them is free and unscored', () async {
    final s = await player(() => DateTime(2026, 12, 7));
    final one = questionBank.first;
    expect(s.toggleSaved(one.id), isTrue);
    final before = (s.coins, s.quizzesTaken, s.weeklyPoints, s.streak);
    final o = await s.finishQuiz(catId: 'gpsc', kind: 'review', questions: [one], choices: [one.answer], totalSecs: 5);
    expect(o.score, 100);
    expect((s.coins, s.quizzesTaken, s.weeklyPoints, s.streak), before);
    final s2 = AppState();
    await s2.load();
    expect(s2.savedQuestions, {one.id});
  });
}
