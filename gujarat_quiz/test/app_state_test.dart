import 'package:flutter_test/flutter_test.dart';
import 'package:gujarat_quiz/data/categories.dart';
import 'package:gujarat_quiz/data/content.dart';
import 'package:gujarat_quiz/data/questions.dart';
import 'package:gujarat_quiz/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppState> fresh(DateTime now) async {
  SharedPreferences.setMockInitialValues({});
  final s = AppState()..clock = () => now;
  await s.load();
  s.completeOnboarding(goalId: 'gpsc', displayName: 'Test User');
  return s;
}

List<int?> answersFor(List<Question> qs, int correct) =>
    [for (var i = 0; i < qs.length; i++) i < correct ? qs[i].answer : (qs[i].answer + 1) % qs[i].opts.length];

void main() {
  final day1 = DateTime(2026, 12, 7, 10); // Monday

  test('signup grants 500 coins and records a transaction', () async {
    final s = await fresh(day1);
    expect(s.coins, 500);
    expect(s.txns.first.label, 'Signup bonus');
    expect(s.referralCode, 'TEST500');
  });

  test('spend fails without enough coins', () async {
    final s = await fresh(day1);
    expect(s.spend(600, 'x'), isFalse);
    expect(s.spend(100, 'x'), isTrue);
    expect(s.coins, 400);
  });

  test('practice quiz pays 30 per correct + 200 bonus at 80%', () async {
    final s = await fresh(day1);
    final qs = questionBank.take(10).toList();
    final o = await s.finishQuiz(catId: 'hist', kind: 'practice', questions: qs, choices: answersFor(qs, 8), totalSecs: 100);
    expect(o.score, 80);
    expect(o.earned, 8 * 30 + 200);
    expect(o.won, isFalse);
    expect(s.coins, 500 + 440);
    expect(s.mistakes.length, 2);
    expect(s.streak, 1);
  });

  test('daily challenge at 80%+ wins 5,000 and is once per day', () async {
    final s = await fresh(day1);
    final qs = questionBank.take(15).toList();
    final o = await s.finishQuiz(catId: 'pol', kind: 'daily', questions: qs, choices: answersFor(qs, 13), totalSecs: 100);
    expect(o.won, isTrue);
    expect(o.earned, Econ.bigWin);
    expect(s.dailyDoneToday, isTrue);
    expect(s.notifs.first.title, contains('5,000'));
  });

  test('streak grows on consecutive days and resets after a gap', () async {
    var now = day1;
    final s = await fresh(day1);
    s.clock = () => now;
    final qs = questionBank.take(5).toList();
    Future<void> play() => s.finishQuiz(catId: 'hist', kind: 'practice', questions: qs, choices: answersFor(qs, 3), totalSecs: 10);
    await play();
    now = day1.add(const Duration(days: 1));
    await play();
    expect(s.streak, 2);
    await play(); // same day — no double count
    expect(s.streak, 2);
    now = day1.add(const Duration(days: 4));
    await play();
    expect(s.streak, 1);
    expect(s.longestStreak, 2);
  });

  test('owned freeze protects a missed day on launch', () async {
    var now = day1;
    SharedPreferences.setMockInitialValues({});
    final s = AppState()..clock = () => now;
    await s.load();
    s.completeOnboarding(goalId: 'gpsc');
    final qs = questionBank.take(5).toList();
    await s.finishQuiz(catId: 'hist', kind: 'practice', questions: qs, choices: answersFor(qs, 5), totalSecs: 10);
    expect(await s.buyFreeze(), isNull);
    expect(s.freezes, 1);

    // Skip day 2, relaunch on day 3.
    now = day1.add(const Duration(days: 2));
    final s2 = AppState()..clock = () => now;
    await s2.load();
    expect(s2.freezes, 0);
    expect(s2.frozenDays, contains('2026-12-08'));
    await s2.finishQuiz(catId: 'hist', kind: 'practice', questions: qs, choices: answersFor(qs, 5), totalSecs: 10);
    expect(s2.streak, 2);
  });

  test('freeze purchases are limited to 2 per week', () async {
    final s = await fresh(day1);
    s.earn(1000, 'test');
    expect(await s.buyFreeze(), isNull);
    expect(await s.buyFreeze(), isNull);
    expect(await s.buyFreeze(), isNotNull);
    expect(s.freezes, 2);
  });

  test('mistakes deck schedules cards with spaced repetition', () async {
    var now = day1;
    final s = await fresh(day1);
    s.clock = () => now;
    final qs = questionBank.take(3).toList();
    await s.finishQuiz(catId: 'hist', kind: 'practice', questions: qs, choices: [null, null, qs[2].answer], totalSecs: 10);
    expect(s.dueMistakes.length, 2);
    s.rateMistake(qs[0].id, const Duration(days: 3));
    expect(s.dueMistakes.length, 1);
    now = day1.add(const Duration(days: 3, minutes: 1));
    expect(s.dueMistakes.length, 2);
  });

  test('state persists across reloads', () async {
    final s = await fresh(day1);
    s.setTheme('midnight');
    s.toggleBookmark('gst');
    final s2 = AppState()..clock = () => day1;
    await s2.load();
    expect(s2.onboarded, isTrue);
    expect(s2.themeName, 'midnight');
    expect(s2.bookmarkedCapsules, contains('gst'));
    expect(s2.coins, 500);
  });

  test('question bank is well-formed', () {
    final ids = <String>{};
    for (final q in questionBank) {
      expect(ids.add(q.id), isTrue, reason: 'duplicate id ${q.id}');
      expect(q.answer, inInclusiveRange(0, q.opts.length - 1));
      expect(topicLabels.containsKey(q.topic), isTrue);
    }
  });

  test('weekly points count real quizzes, not practice vs the computer', () async {
    final s = await fresh(day1);
    final qs = questionBank.take(10).toList();
    await s.finishQuiz(catId: 'hist', kind: 'practice', questions: qs, choices: answersFor(qs, 8), totalSecs: 100);
    final afterQuiz = s.weeklyPoints;
    expect(afterQuiz, 8 * 10 + 50);
    await s.finishQuiz(catId: 'gpsc', kind: 'duel', questions: qs, choices: answersFor(qs, 10), totalSecs: 100);
    expect(s.weeklyPoints, afterQuiz);
  });

  test('a past paper only ever contains its own questions', () {
    expect(paperQuestions('2099 · Not uploaded'), isEmpty);
  });

  test('no made-up exams or papers ship with the app', () {
    expect(exams, isEmpty);
    expect(papers, isEmpty);
  });

  test('category question counts come from the real bank', () {
    final total = totalQuestionCount;
    expect(total, questionBank.map((q) => q.id).toSet().length);
    for (final c in categories) {
      expect(c.qCount, lessThanOrEqualTo(total));
    }
    expect(catById('pol').qCount, questionBank.where((q) => q.topic == 'polity').length);
  });

  test('a fresh profile has no placeholder name', () async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState();
    await s.load();
    expect(s.name, isEmpty);
  });
}
