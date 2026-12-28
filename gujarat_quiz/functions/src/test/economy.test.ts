import { test } from 'node:test';
import assert from 'node:assert/strict';
import { ECON, addDays, checkin, previousWeekId, grade, istDay, istWeekId, leaderboardPoints, playDay, priceFor, reward, freezesThisWeek, makeCode } from '../economy';

const key = { a: { answer: 1, topic: 'polity' }, b: { answer: 0, topic: 'history' }, c: { answer: 2, topic: 'polity' } };

test('grade counts correct answers per topic and ignores removed questions', () => {
  const g = grade(['a', 'b', 'c', 'gone'], key, [1, 3, 2, 0]);
  assert.equal(g.correct, 2);
  assert.equal(g.total, 3);
  assert.equal(g.score, 67);
  assert.deepEqual(g.topics.polity, [2, 2]);
  assert.deepEqual(g.wrongIds, ['b']);
});

test('reward: practice pays per correct, daily/mock 80%+ wins 5000, duel pays nothing', () => {
  const g80 = { correct: 8, total: 10, score: 80, topics: {}, wrongIds: [] };
  assert.deepEqual(reward('practice', g80), { earned: 8 * 30 + 200, won: false });
  assert.deepEqual(reward('daily', g80), { earned: ECON.bigWin, won: true });
  assert.deepEqual(reward('mock', { ...g80, score: 79 }), { earned: 8 * 30, won: false });
  assert.deepEqual(reward('duel', g80), { earned: 0, won: false });
  assert.equal(leaderboardPoints(g80), 130);
});

test('price table', () => {
  assert.equal(priceFor('practice:gpsc', { pro: false, hints: 0 })?.cost, 100);
  assert.equal(priceFor('practice:hist', { pro: false, hints: 0 })?.cost, 40);
  assert.equal(priceFor('practice:mock', { pro: false, hints: 0 }), null);
  assert.equal(priceFor('practice:nope', { pro: false, hints: 0 }), null);
  assert.equal(priceFor('mock', { pro: true, hints: 0 })?.cost, 0);
  assert.equal(priceFor('hint', { pro: false, hints: 2 })?.cost, 0);
  assert.equal(priceFor('hint', { pro: false, hints: 0 })?.cost, 50);
  assert.equal(priceFor('steal', { pro: false, hints: 0 }), null);
});

test('IST days and weeks', () => {
  assert.equal(istDay(new Date('2026-12-13T19:00:00Z')), '2026-12-14'); // 00:30 IST
  assert.equal(istDay(new Date('2026-12-13T18:00:00Z')), '2026-12-13');
  assert.equal(istWeekId(new Date('2026-12-13T12:00:00Z')), '2026-12-07'); // Sunday → previous Monday
  assert.equal(istWeekId(new Date('2026-12-14T12:00:00Z')), '2026-12-14');
  assert.equal(addDays('2026-12-31', 1), '2027-01-01');
});

test('streak: consecutive, same-day, freeze-covered gap, broken gap, milestones', () => {
  const base = { streak: 0, longest: 0, lastDay: null, freezes: 1, frozenDays: [], milestones: [] };
  let r = playDay(base, '2026-12-01');
  assert.equal(r.state.streak, 1);
  r = playDay(r.state, '2026-12-01');
  assert.equal(r.state.streak, 1);
  r = playDay(r.state, '2026-12-03'); // missed 2nd → freeze used
  assert.equal(r.state.streak, 2);
  assert.deepEqual(r.usedFreezes, ['2026-12-02']);
  r = playDay(r.state, '2026-12-06'); // missed 4th & 5th, no freezes left
  assert.equal(r.state.streak, 1);
  assert.equal(r.state.longest, 2);
  let s = { ...base, streak: 6, lastDay: '2026-12-06', freezes: 0 };
  r = playDay(s, '2026-12-07');
  assert.equal(r.state.streak, 7);
  assert.equal(r.milestoneCoins, 100);
  r = playDay({ ...r.state, lastDay: '2026-12-07' }, '2026-12-08');
  assert.equal(r.milestoneCoins, 0);
});

test('freeze weekly limit and codes', () => {
  assert.equal(freezesThisWeek(['2026-12-07', '2026-12-09', '2026-12-01'], new Date('2026-12-10T06:00:00Z')), 2);
  const c = makeCode();
  assert.match(c, /^[A-HJ-NP-Z2-9]{6}$/);
});

test('smart practice validates topics', () => {
  assert.deepEqual(priceFor('smart:polity,history,polity', { pro: false, hints: 0 })?.topics, ['polity', 'history']);
  assert.equal(priceFor('smart:polity', { pro: false, hints: 0 })?.cost, ECON.smartCost);
  assert.equal(priceFor('smart:cricket', { pro: false, hints: 0 }), null);
  assert.equal(priceFor('smart:', { pro: false, hints: 0 }), null);
});

test('daily check-in: once a day, bonus every 7th consecutive day', () => {
  assert.deepEqual(checkin(null, 0, '2026-12-01'), { reward: 20, streak: 1 });
  assert.equal(checkin('2026-12-01', 1, '2026-12-01'), null);
  assert.deepEqual(checkin('2026-12-06', 6, '2026-12-07'), { reward: 120, streak: 7 });
  assert.deepEqual(checkin('2026-12-04', 6, '2026-12-07'), { reward: 20, streak: 1 });
});

test('previous leaderboard week', () => {
  assert.equal(previousWeekId(new Date('2026-12-14T06:00:00Z')), '2026-12-07');
});
