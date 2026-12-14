// End-to-end test of Cloud Functions + Firestore rules against the local emulators.
// From gujarat_quiz/: npm --prefix functions/e2e ci && npx --prefix functions/e2e firebase emulators:exec --project demo-gq --only auth,firestore,functions "node functions/e2e/e2e.mjs"
import assert from 'node:assert/strict';
import { initializeApp as adminInit } from 'firebase-admin/app';
import { getFirestore as adminDb } from 'firebase-admin/firestore';
import { initializeApp } from 'firebase/app';
import { getAuth, connectAuthEmulator, signInAnonymously } from 'firebase/auth';
import { getFirestore, connectFirestoreEmulator, doc, setDoc, updateDoc, getDoc } from 'firebase/firestore';
import { getFunctions, connectFunctionsEmulator, httpsCallable } from 'firebase/functions';

const PROJECT = 'demo-gq';
adminInit({ projectId: PROJECT });
const adb = adminDb();

let passed = 0;
async function step(name, fn) {
  try {
    await fn();
    passed++;
    console.log(`  ✓ ${name}`);
  } catch (e) {
    console.log(`  ✗ ${name}\n    ${e.stack || e}`);
    process.exitCode = 1;
  }
}
async function rejects(p, re) {
  try {
    await p;
  } catch (e) {
    if (re && !re.test(String(e.message || e))) throw new Error(`wrong error: ${e.message}`);
    return;
  }
  throw new Error('expected rejection');
}

function client(name) {
  const app = initializeApp({ projectId: PROJECT, apiKey: 'fake-key' }, name);
  const auth = getAuth(app);
  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  const db = getFirestore(app);
  connectFirestoreEmulator(db, '127.0.0.1', 8080);
  const fns = getFunctions(app, 'asia-south1');
  connectFunctionsEmulator(fns, '127.0.0.1', 5001);
  const call = async (n, d = {}) => (await httpsCallable(fns, n)(d)).data;
  return { app, auth, db, call };
}

// ── seed: 40 questions (answer always index 1) + server economy on ──
const topics = ['history', 'gk', 'polity', 'geography', 'aptitude', 'english', 'gujarati', 'science'];
const answerKey = {};
const batch = adb.batch();
for (let i = 0; i < 40; i++) {
  const id = `q${i}`;
  answerKey[id] = 1;
  batch.set(adb.collection('questions').doc(id), { q: `Question ${i}?`, opts: ['a', 'b', 'c', 'd'], answer: 1, topic: topics[i % topics.length], why: '', active: true });
}
batch.set(adb.collection('config').doc('app'), { serverEconomy: true });
await batch.commit();

const A = client('A'), B = client('B');
await signInAnonymously(A.auth);
await signInAnonymously(B.auth);
const uidA = A.auth.currentUser.uid, uidB = B.auth.currentUser.uid;
let codeA;

console.log('Wallet & spending');
await step('signup bonus creates wallet with 500 coins and a referral code', async () => {
  const w = await A.call('claimSignupBonus', { name: 'Asha' });
  assert.equal(w.coins, 500);
  assert.match(w.referralCode, /^[A-Z2-9]{6}$/);
  codeA = w.referralCode;
  const again = await A.call('claimSignupBonus', { name: 'Asha' });
  assert.equal(again.coins, 500, 'idempotent');
});
await step('client cannot write its own wallet (rules)', async () => {
  await rejects(setDoc(doc(A.db, 'wallets', uidA), { coins: 999999 }), /permission/i);
  await rejects(updateDoc(doc(A.db, 'wallets', uidA), { coins: 999999 }), /permission/i);
  assert.equal((await getDoc(doc(A.db, 'wallets', uidA))).data().coins, 500, 'owner can read');
});
await step('unknown item and unaffordable spends are refused', async () => {
  await rejects(A.call('spend', { item: 'steal' }), /Unknown item/);
  await rejects(A.call('spend', { item: 'practice:mock' }), /Unknown item/);
});

let session;
console.log('Quiz grading');
await step('practice spend charges category cost and server picks 10 questions', async () => {
  const r = await A.call('spend', { item: 'practice:hist' });
  assert.equal(r.wallet.coins, 460);
  assert.equal(r.questionIds.length, 10);
  assert.ok(r.sessionId);
  session = r;
});
await step('submitQuiz grades on the server: 8/10 → 8×30 + 200 bonus', async () => {
  const choices = session.questionIds.map((id, i) => (i < 8 ? answerKey[id] : 3));
  const r = await A.call('submitQuiz', { sessionId: session.sessionId, choices, secs: 100 });
  assert.equal(r.correct, 8);
  assert.equal(r.score, 80);
  assert.equal(r.earned, 440);
  assert.equal(r.wallet.coins, 900);
  assert.equal(r.wallet.streak, 1);
  assert.equal(r.wrongIds.length, 2);
});
await step('the same session cannot be submitted twice', async () => {
  await rejects(A.call('submitQuiz', { sessionId: session.sessionId, choices: [] }), /already submitted/);
});
await step('forged session id is rejected', async () => {
  await rejects(A.call('submitQuiz', { sessionId: 'nope', choices: [] }), /Unknown quiz session/);
});
await step('leaderboard points written by server; client writes blocked in server mode', async () => {
  const wk = (await adb.collection('leaderboard').listDocuments())[0];
  const e = await wk.collection('entries').doc(uidA).get();
  assert.equal(e.get('points'), 8 * 10 + 50);
  await rejects(setDoc(doc(A.db, 'leaderboard', wk.id, 'entries', uidA), { name: 'Asha', points: 99999 }), /permission/i);
});
await step('daily challenge: 80%+ wins 5,000 and only once per day', async () => {
  const r = await A.call('spend', { item: 'daily' });
  assert.equal(r.questionIds.length, 15);
  const s = await A.call('submitQuiz', { sessionId: r.sessionId, choices: r.questionIds.map((id) => answerKey[id]) });
  assert.equal(s.won, true);
  assert.equal(s.earned, 5000);
  await rejects(A.call('spend', { item: 'daily' }), /already played/);
});
await step('mock test: paper built by sections, scored on the server', async () => {
  const r = await A.call('spend', { item: 'mock' });
  assert.ok(r.questionIds.length >= 30);
  const s = await A.call('submitQuiz', { sessionId: r.sessionId, choices: r.questionIds.map(() => 0) });
  assert.equal(s.correct, 0);
  assert.equal(s.earned, 0);
});

console.log('Power-ups');
await step('hint costs 50 coins; freeze limited to 2 per week', async () => {
  const before = (await adb.collection('wallets').doc(uidA).get()).get('coins');
  const h = await A.call('spend', { item: 'hint' });
  assert.equal(h.wallet.coins, before - 50);
  await A.call('spend', { item: 'freeze' });
  const f2 = await A.call('spend', { item: 'freeze' });
  assert.equal(f2.wallet.freezes, 2);
  await rejects(A.call('spend', { item: 'freeze' }), /per week/);
});

console.log('Referrals');
await step('own code rejected; friend code pays both after first quiz', async () => {
  await B.call('claimSignupBonus', { name: 'Bhavin' });
  await rejects(A.call('redeemReferral', { code: codeA }), /own code/);
  await rejects(B.call('redeemReferral', { code: 'ZZZZZZ' }), /Invalid referral/);
  await B.call('redeemReferral', { code: codeA });
  await rejects(B.call('redeemReferral', { code: codeA }), /already used/);
  const aBefore = (await adb.collection('wallets').doc(uidA).get()).get('coins');
  const r = await B.call('spend', { item: 'practice:pol' });
  const s = await B.call('submitQuiz', { sessionId: r.sessionId, choices: r.questionIds.map(() => 0) });
  assert.equal(s.referralPaid, true);
  assert.equal(s.wallet.coins, 500 - 40 + 500);
  assert.equal((await adb.collection('wallets').doc(uidA).get()).get('coins'), aBefore + 500);
});

console.log('Live duels');
let room;
await step('create (stake 100) and join by code', async () => {
  const aCoins = (await adb.collection('wallets').doc(uidA).get()).get('coins');
  room = (await A.call('createDuel')).code;
  await rejects(A.call('joinDuel', { code: room }), /You created this room/);
  await B.call('joinDuel', { code: room });
  const d = (await adb.collection('duels').doc(room).get()).data();
  assert.equal(d.status, 'active');
  assert.deepEqual(d.players, [uidA, uidB]);
  assert.equal((await adb.collection('wallets').doc(uidA).get()).get('coins'), aCoins - 100);
});
await step('players can only write their own answers (rules)', async () => {
  await updateDoc(doc(A.db, 'duels', room), { [`answers.${uidA}.0`]: 1 });
  await rejects(updateDoc(doc(B.db, 'duels', room), { [`answers.${uidA}.1`]: 1 }), /permission/i);
  await rejects(updateDoc(doc(B.db, 'duels', room), { status: 'done' }), /permission/i);
});
await step('cannot settle while in progress; winner gets 200 after both finish', async () => {
  await rejects(B.call('settleDuel', { code: room }), /still in progress/);
  const q = (await adb.collection('duels').doc(room).get()).get('questionIds');
  for (let i = 0; i < q.length; i++) {
    await updateDoc(doc(A.db, 'duels', room), { [`answers.${uidA}.${i}`]: answerKey[q[i]] });
    await updateDoc(doc(B.db, 'duels', room), { [`answers.${uidB}.${i}`]: i < 3 ? answerKey[q[i]] : 0 });
  }
  const aCoins = (await adb.collection('wallets').doc(uidA).get()).get('coins');
  const r = await B.call('settleDuel', { code: room });
  assert.equal(r.winner, uidA);
  assert.equal(r.scores[uidA], 10);
  assert.equal(r.scores[uidB], 3);
  assert.equal((await adb.collection('wallets').doc(uidA).get()).get('coins'), aCoins + 200);
  const again = await A.call('settleDuel', { code: room });
  assert.equal(again.winner, uidA, 'idempotent');
  assert.equal((await adb.collection('wallets').doc(uidA).get()).get('coins'), aCoins + 200, 'no double pay');
});
await step('host can cancel a waiting room for a refund', async () => {
  const before = (await adb.collection('wallets').doc(uidB).get()).get('coins');
  const code = (await B.call('createDuel')).code;
  await B.call('cancelDuel', { code });
  assert.equal((await adb.collection('wallets').doc(uidB).get()).get('coins'), before);
});

console.log('Admin');
await step('non-admins cannot broadcast or write questions', async () => {
  await rejects(A.call('broadcast', { title: 'hi' }), /Admins only/);
  await rejects(setDoc(doc(A.db, 'questions', 'x'), { q: 'x', opts: ['a', 'b'], answer: 0, topic: 'gk', active: true }), /permission/i);
  await rejects(setDoc(doc(A.db, 'config', 'app'), { serverEconomy: false }), /permission/i);
});
await step('admins can write questions and broadcast announcements', async () => {
  await adb.collection('admins').doc(uidA).set({ email: 'a@example.com' });
  await setDoc(doc(A.db, 'questions', 'x'), { q: 'x?', opts: ['a', 'b'], answer: 0, topic: 'gk', active: true });
  await rejects(setDoc(doc(A.db, 'questions', 'bad'), { q: 'x?', opts: ['a'], answer: 3, topic: 'gk', active: true }), /permission/i);
  const r = await A.call('broadcast', { title: 'GSSSB notified', body: 'Apply by 5 Jan', kind: 'exam' });
  assert.ok(r.id);
  assert.equal((await getDoc(doc(B.db, 'announcements', r.id))).data().title, 'GSSSB notified');
});

console.log(`\n${passed} passed${process.exitCode ? ', some FAILED' : ''}`);
process.exit(process.exitCode ?? 0);
