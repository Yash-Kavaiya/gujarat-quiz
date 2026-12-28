// Gujarat Quiz — Cloud Functions (2nd gen, asia-south1).
//
// When `config/app.serverEconomy` is true, the app routes every coin movement through these
// callables, so balances, quiz rewards, streak milestones, leaderboard points, referrals,
// duel stakes and store purchases are decided on the server and can't be faked by a client.

import { initializeApp } from 'firebase-admin/app';
import { FieldValue, Firestore, Timestamp, getFirestore, Transaction, DocumentReference } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { setGlobalOptions } from 'firebase-functions/v2';
import { HttpsError, onCall, CallableRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { logger } from 'firebase-functions';

import {
  ECON, MOCK_SECTIONS, MOCK_SECTION_CAP, PRODUCTS, QuizKind, addDays, eloDelta, freezesThisWeek,
  checkin, grade, istDay, istWeekId, leaderboardPoints, previousWeekId, makeCode, playDay, priceFor, reward, shuffle,
} from './economy';
import { verifyApple, verifyGoogle } from './purchases';

initializeApp();
setGlobalOptions({ region: 'asia-south1', maxInstances: 20 });
const db: Firestore = getFirestore();

// ─── Types & helpers ─────────────────────────────────────────────
interface Wallet {
  name: string;
  coins: number;
  hints: number;
  freezes: number;
  proUntil: number | null; // epoch ms
  proLifetime: boolean;
  streak: number;
  longest: number;
  lastDay: string | null;
  frozenDays: string[];
  milestones: number[];
  freezeBuys: string[]; // IST days
  papers: string[];
  dailyDay: string | null;
  quizzes: number;
  elo: number;
  duelW: number;
  duelL: number;
  referralCode: string;
  referredBy: string | null;
  referralPaid: boolean;
  refMonth: string;
  refCount: number;
  createdAt: number;
  checkinDay?: string | null;
  checkinStreak?: number;
}

const walletRef = (uid: string) => db.collection('wallets').doc(uid) as DocumentReference<Wallet>;

/** Firestore TTL deletes sessions / duels after `expireAt` (see firestore.indexes.json). */
const inDays = (n: number) => Timestamp.fromMillis(Date.now() + n * 86400000);

function requireAuth(req: CallableRequest): string {
  if (!req.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  return req.auth.uid;
}

async function requireAdmin(uid: string) {
  if (!(await db.collection('admins').doc(uid).get()).exists) throw new HttpsError('permission-denied', 'Admins only.');
}

async function getWallet(tx: Transaction, uid: string): Promise<Wallet> {
  const snap = await tx.get(walletRef(uid));
  if (!snap.exists) throw new HttpsError('failed-precondition', 'Wallet not created. Call claimSignupBonus first.');
  return snap.data()!;
}

function isPro(w: Wallet, now = Date.now()): boolean {
  return w.proLifetime || (w.proUntil !== null && w.proUntil > now);
}

function addTxn(tx: Transaction, uid: string, label: string, delta: number, big = false) {
  tx.create(walletRef(uid).collection('txns').doc(), { label, delta, big, at: FieldValue.serverTimestamp() });
}

/** Public view of the wallet returned to the client. */
function view(w: Wallet) {
  return {
    coins: w.coins, hints: w.hints, freezes: w.freezes, pro: isPro(w), streak: w.streak, longest: w.longest,
    lastDay: w.lastDay, frozenDays: w.frozenDays, milestones: w.milestones, papers: w.papers, dailyDay: w.dailyDay,
    elo: w.elo, duelW: w.duelW, duelL: w.duelL, referralCode: w.referralCode, referredBy: w.referredBy,
    refCount: w.refCount, checkinDay: w.checkinDay ?? null, checkinStreak: w.checkinStreak ?? 0, freezesThisWeek: freezesThisWeek(w.freezeBuys, new Date()),
  };
}

/**
 * Random active question ids, optionally limited to topics.
 *
 * Every question carries a random `rand` in [0,1). We read a few short windows starting at
 * random points, so a 10-question quiz costs ~10–15 document reads however large the bank is
 * (scanning ids used to cost up to 3,000 reads per quiz).
 */
async function pickQuestionIds(topics: string[], count: number): Promise<string[]> {
  const base = () => {
    let q = db.collection('questions').where('active', '==', true);
    if (topics.length) q = q.where('topic', 'in', topics.slice(0, 30));
    return q;
  };
  const picked = new Set<string>();
  const WINDOW = 3; // small windows → less clustering of neighbours
  for (let i = 0; i < Math.ceil(count / WINDOW) + 4 && picked.size < count; i++) {
    const r = Math.random();
    const n = Math.min(WINDOW, count - picked.size);
    let snap = await base().orderBy('rand').startAt(r).limit(n).select().get();
    snap.docs.forEach((d) => picked.add(d.id));
    if (snap.size < n) {
      snap = await base().orderBy('rand').endBefore(r).limit(n - snap.size).select().get();
      snap.docs.forEach((d) => picked.add(d.id));
    }
    // Small bank for these topics: both windows cover it entirely, so stop early.
    if (snap.size === 0 && picked.size > 0) break;
  }
  if (picked.size < count) {
    // Questions uploaded before `rand` existed (run "Prepare questions" in the admin panel),
    // or a small bank: top up from whatever is there, bounded.
    const legacy = await base().select().limit(500).get();
    shuffle(legacy.docs).forEach((d) => { if (picked.size < count) picked.add(d.id); });
  }
  if (picked.size < count && topics.length) {
    const any = await db.collection('questions').where('active', '==', true).orderBy('rand').startAt(Math.random()).limit(count * 2).select().get();
    any.docs.forEach((d) => { if (picked.size < count) picked.add(d.id); });
  }
  return shuffle([...picked]).slice(0, count);
}

async function pickMockIds(): Promise<string[]> {
  const out: string[] = [];
  for (const topics of Object.values(MOCK_SECTIONS)) out.push(...(await pickQuestionIds(topics, MOCK_SECTION_CAP)));
  return out;
}

async function pickPaperIds(key: string): Promise<string[]> {
  const snap = await db.collection('questions').where('active', '==', true).where('paper', '==', key).select().limit(200).get();
  // Only the paper's own questions — never substitute a random set.
  return snap.docs.map((d) => d.id);
}

// ─── Wallet lifecycle ────────────────────────────────────────────
export const claimSignupBonus = onCall(async (req) => {
  const uid = requireAuth(req);
  const name = String(req.data?.name ?? 'Aspirant').trim().slice(0, 40) || 'Aspirant';
  return db.runTransaction(async (tx) => {
    const ref = walletRef(uid);
    const snap = await tx.get(ref);
    if (snap.exists) return view(snap.data()!);
    // unique referral code
    let code = '';
    for (let i = 0; i < 6 && !code; i++) {
      const c = makeCode();
      if (!(await tx.get(db.collection('referralCodes').doc(c))).exists) code = c;
    }
    if (!code) throw new HttpsError('resource-exhausted', 'Try again.');
    const w: Wallet = {
      name, coins: ECON.signupBonus, hints: 0, freezes: 0, proUntil: null, proLifetime: false,
      streak: 0, longest: 0, lastDay: null, frozenDays: [], milestones: [], freezeBuys: [], papers: [],
      dailyDay: null, quizzes: 0, elo: 1420, duelW: 0, duelL: 0, referralCode: code, referredBy: null,
      referralPaid: false, refMonth: '', refCount: 0, createdAt: Date.now(),
    };
    tx.create(ref, w);
    tx.create(db.collection('referralCodes').doc(code), { uid });
    addTxn(tx, uid, 'Signup bonus', ECON.signupBonus);
    return view(w);
  });
});

export const updateProfile = onCall(async (req) => {
  const uid = requireAuth(req);
  const name = String(req.data?.name ?? '').trim().slice(0, 40);
  if (!name) throw new HttpsError('invalid-argument', 'Name required.');
  await walletRef(uid).update({ name });
  return { ok: true };
});

/** Daily check-in reward: +20 coins, +100 extra on every 7th consecutive day. */
export const claimDaily = onCall(async (req) => {
  const uid = requireAuth(req);
  const today = istDay(new Date());
  return db.runTransaction(async (tx) => {
    const w = await getWallet(tx, uid);
    const c = checkin(w.checkinDay ?? null, w.checkinStreak ?? 0, today);
    if (!c) throw new HttpsError('already-exists', 'Already claimed today. Come back tomorrow!');
    const upd = { coins: w.coins + c.reward, checkinDay: today, checkinStreak: c.streak };
    tx.update(walletRef(uid), upd);
    addTxn(tx, uid, c.reward > ECON.checkinReward ? `Daily reward · day ${c.streak} bonus` : 'Daily reward', c.reward);
    return { reward: c.reward, wallet: view({ ...w, ...upd }) };
  });
});

// ─── Spending ────────────────────────────────────────────────────
/**
 * Spend coins on an item from the server price table. Quiz items also open a session
 * whose questions are chosen here; the reward is paid by submitQuiz for that session only.
 * data: { item: 'practice:<catId>' | 'daily' | 'mock' | 'pyq:<paperKey>' | 'hint' | 'freeze' }
 */
export const spend = onCall(async (req) => {
  const uid = requireAuth(req);
  const item = String(req.data?.item ?? '');
  const now = new Date();
  const today = istDay(now);

  // Choose questions outside the transaction (queries are read-only and may be large).
  let questionIds: string[] | null = null;
  let paperFree = false;
  if (item.startsWith('practice:') || item.startsWith('smart:') || item === 'daily') {
    const p = priceFor(item, { pro: false, hints: 0 });
    if (!p) throw new HttpsError('invalid-argument', `Unknown item ${item}`);
    questionIds = await pickQuestionIds(p.topics ?? [], p.count ?? 10);
  } else if (item === 'mock') {
    questionIds = await pickMockIds();
  } else if (item.startsWith('pyq:')) {
    const key = item.slice(4);
    questionIds = await pickPaperIds(key);
    const paper = await db.collection('papers').where('key', '==', key).limit(1).get();
    paperFree = !paper.empty && paper.docs[0].get('free') === true;
  }
  if (questionIds !== null && questionIds.length === 0) throw new HttpsError('failed-precondition', 'No questions available yet.');

  return db.runTransaction(async (tx) => {
    const w = await getWallet(tx, uid);
    const p = priceFor(item, { pro: isPro(w), hints: w.hints });
    if (!p) throw new HttpsError('invalid-argument', `Unknown item ${item}`);
    let cost = p.cost;
    const upd: Partial<Wallet> = {};

    if (item === 'daily' && w.dailyDay === today) throw new HttpsError('already-exists', 'Daily Challenge already played today.');
    if (item === 'freeze') {
      if (freezesThisWeek(w.freezeBuys, now) >= ECON.freezeWeeklyLimit) throw new HttpsError('resource-exhausted', `Limit of ${ECON.freezeWeeklyLimit} freezes per week reached.`);
      upd.freezes = w.freezes + 1;
      upd.freezeBuys = [...w.freezeBuys.filter((d) => d >= addDays(today, -14)), today];
    }
    if (item === 'hint' && w.hints > 0) upd.hints = w.hints - 1;
    if (item.startsWith('pyq:')) {
      const key = item.slice(4);
      if (paperFree || w.papers.includes(key)) cost = 0;
      else upd.papers = [...w.papers, key];
    }
    if (w.coins < cost) throw new HttpsError('failed-precondition', `You need ${cost} coins.`);
    upd.coins = w.coins - cost;
    tx.update(walletRef(uid), upd);
    if (cost > 0) addTxn(tx, uid, p.label, -cost);

    let sessionId: string | null = null;
    if (questionIds) {
      const kind: QuizKind = item.startsWith('pyq:') ? 'pyq' : (p.kind ?? 'practice');
      const sref = walletRef(uid).collection('sessions').doc();
      tx.create(sref, { kind, catId: p.catId ?? 'gpsc', label: p.label, questionIds, createdAt: Date.now(), expireAt: inDays(2), used: false });
      sessionId = sref.id;
    }
    return { wallet: view({ ...w, ...upd }), sessionId, questionIds };
  });
});

// ─── Quiz submission ─────────────────────────────────────────────
/** data: { sessionId, answers: { [questionId]: number|null }, secs } — or `choices` in question order (older apps). */
export const submitQuiz = onCall(async (req) => {
  const uid = requireAuth(req);
  const sessionId = String(req.data?.sessionId ?? '');
  const byId = req.data?.answers && typeof req.data.answers === 'object' ? (req.data.answers as Record<string, unknown>) : null;
  const listed: (number | null)[] = Array.isArray(req.data?.choices) ? req.data.choices.map((c: unknown) => (typeof c === 'number' ? c : null)) : [];
  const now = new Date();
  const today = istDay(now);
  const week = istWeekId(now);

  return db.runTransaction(async (tx) => {
    const sref = walletRef(uid).collection('sessions').doc(sessionId);
    const ssnap = await tx.get(sref);
    if (!ssnap.exists) throw new HttpsError('not-found', 'Unknown quiz session.');
    const s = ssnap.data() as { kind: QuizKind; catId: string; label: string; questionIds: string[]; createdAt: number; used: boolean };
    if (s.used) throw new HttpsError('already-exists', 'This quiz was already submitted.');
    if (Date.now() - s.createdAt > ECON.sessionMaxAgeMs) throw new HttpsError('deadline-exceeded', 'Quiz session expired.');

    const w = await getWallet(tx, uid);
    const qsnaps = s.questionIds.length ? await tx.getAll(...s.questionIds.map((id) => db.collection('questions').doc(id))) : [];
    const key: Record<string, { answer: number; topic: string }> = {};
    for (const q of qsnaps) if (q.exists) key[q.id] = { answer: q.get('answer'), topic: q.get('topic') };

    const lbRef = db.collection('leaderboard').doc(week).collection('entries').doc(uid);
    const lb = await tx.get(lbRef);
    let referrer: { ref: DocumentReference<Wallet>; w: Wallet } | null = null;
    if (w.referredBy && !w.referralPaid) {
      const rref = walletRef(w.referredBy);
      const rs = await tx.get(rref);
      if (rs.exists) referrer = { ref: rref, w: rs.data()! };
    }

    // all reads done — compute
    const choices = byId ? s.questionIds.map((id) => (typeof byId[id] === 'number' ? (byId[id] as number) : null)) : listed;
    const g = grade(s.questionIds, key, choices);
    const { earned, won } = reward(s.kind, g);
    const st = playDay({ streak: w.streak, longest: w.longest, lastDay: w.lastDay, freezes: w.freezes, frozenDays: w.frozenDays, milestones: w.milestones }, today);
    const upd: Partial<Wallet> = {
      coins: w.coins + earned + st.milestoneCoins,
      streak: st.state.streak, longest: st.state.longest, lastDay: st.state.lastDay, freezes: st.state.freezes,
      frozenDays: st.state.frozenDays.slice(-120), milestones: st.state.milestones, quizzes: w.quizzes + 1,
    };
    if (s.kind === 'daily') upd.dailyDay = today;
    if (earned > 0) addTxn(tx, uid, won ? `${s.kind === 'mock' ? 'Mock Test' : 'Daily Challenge'} · Win` : `Quiz reward (${g.score}%)`, earned, won);
    for (const m of st.newMilestones) addTxn(tx, uid, `Streak milestone · ${m}d`, ECON.milestones[m]);

    // referral payout on the referred user's first completed quiz
    let referralPaid = false;
    if (referrer && !w.referralPaid) {
      const month = today.slice(0, 7);
      const count = referrer.w.refMonth === month ? referrer.w.refCount : 0;
      upd.referralPaid = true;
      if (count < ECON.referralMonthlyCap) {
        upd.coins = (upd.coins ?? w.coins) + ECON.referralBonus;
        addTxn(tx, uid, 'Referral bonus', ECON.referralBonus);
        tx.update(referrer.ref, { coins: referrer.w.coins + ECON.referralBonus, refMonth: month, refCount: count + 1 });
        addTxn(tx, w.referredBy!, `Referral · ${w.name}`, ECON.referralBonus);
        referralPaid = true;
      }
    }
    tx.update(walletRef(uid), upd);
    tx.update(sref, { used: true, correct: g.correct, score: g.score, submittedAt: Date.now() });

    const pts = leaderboardPoints(g);
    if (pts > 0) tx.set(lbRef, { name: w.name, points: (lb.exists ? (lb.get('points') as number) : 0) + pts, updatedAt: FieldValue.serverTimestamp() });

    return {
      kind: s.kind, catId: s.catId, correct: g.correct, total: g.total, score: g.score, topics: g.topics,
      wrongIds: g.wrongIds, earned, won, milestoneCoins: st.milestoneCoins, newMilestones: st.newMilestones,
      usedFreezes: st.usedFreezes, referralPaid, wallet: view({ ...w, ...upd }),
    };
  });
});

// ─── Referrals ───────────────────────────────────────────────────
export const redeemReferral = onCall(async (req) => {
  const uid = requireAuth(req);
  const code = String(req.data?.code ?? '').trim().toUpperCase();
  return db.runTransaction(async (tx) => {
    const w = await getWallet(tx, uid);
    if (w.referredBy) throw new HttpsError('already-exists', 'You have already used a referral code.');
    if (Date.now() - w.createdAt > 7 * 86400000) throw new HttpsError('failed-precondition', 'Referral codes can only be used in your first 7 days.');
    const cs = await tx.get(db.collection('referralCodes').doc(code));
    if (!cs.exists) throw new HttpsError('not-found', 'Invalid referral code.');
    const referrerUid = cs.get('uid') as string;
    if (referrerUid === uid) throw new HttpsError('invalid-argument', 'That is your own code.');
    tx.update(walletRef(uid), { referredBy: referrerUid });
    return { ok: true, paysAfterFirstQuiz: w.quizzes === 0 };
  });
});

// ─── Live duels ──────────────────────────────────────────────────
// duels/{CODE}: { code, status: waiting|active|done|cancelled, host:{uid,name,elo}, guest, questionIds,
//                 perQ, answers:{uid:{i:choice}}, createdAt, startedAt, result }
const DUEL_Q = 10, DUEL_SECS = 20;

export const createDuel = onCall(async (req) => {
  const uid = requireAuth(req);
  const questionIds = await pickQuestionIds([], DUEL_Q);
  if (questionIds.length < DUEL_Q) throw new HttpsError('failed-precondition', 'Not enough questions yet.');
  return db.runTransaction(async (tx) => {
    const w = await getWallet(tx, uid);
    if (w.coins < ECON.duelStake) throw new HttpsError('failed-precondition', `You need ${ECON.duelStake} coins.`);
    let code = '';
    for (let i = 0; i < 6 && !code; i++) {
      const c = makeCode();
      if (!(await tx.get(db.collection('duels').doc(c))).exists) code = c;
    }
    if (!code) throw new HttpsError('resource-exhausted', 'Try again.');
    tx.update(walletRef(uid), { coins: w.coins - ECON.duelStake });
    addTxn(tx, uid, '1v1 Duel stake', -ECON.duelStake);
    tx.create(db.collection('duels').doc(code), {
      code, status: 'waiting', host: { uid, name: w.name, elo: w.elo }, guest: null, players: [uid],
      questionIds, perQ: DUEL_SECS, answers: { [uid]: {} }, createdAt: Date.now(), expireAt: inDays(30), startedAt: null, result: null,
    });
    return { code, wallet: view({ ...w, coins: w.coins - ECON.duelStake }) };
  });
});

export const joinDuel = onCall(async (req) => {
  const uid = requireAuth(req);
  const code = String(req.data?.code ?? '').trim().toUpperCase();
  return db.runTransaction(async (tx) => {
    const dref = db.collection('duels').doc(code);
    const d = await tx.get(dref);
    if (!d.exists) throw new HttpsError('not-found', 'No room with that code.');
    if (d.get('status') !== 'waiting') throw new HttpsError('failed-precondition', 'This room has already started.');
    if (d.get('host.uid') === uid) throw new HttpsError('invalid-argument', 'You created this room — share the code with a friend.');
    const w = await getWallet(tx, uid);
    if (w.coins < ECON.duelStake) throw new HttpsError('failed-precondition', `You need ${ECON.duelStake} coins.`);
    tx.update(walletRef(uid), { coins: w.coins - ECON.duelStake });
    addTxn(tx, uid, '1v1 Duel stake', -ECON.duelStake);
    tx.update(dref, {
      guest: { uid, name: w.name, elo: w.elo }, players: [d.get('host.uid'), uid], status: 'active',
      startedAt: Date.now(), [`answers.${uid}`]: {},
    });
    return { code, wallet: view({ ...w, coins: w.coins - ECON.duelStake }) };
  });
});

export const cancelDuel = onCall(async (req) => {
  const uid = requireAuth(req);
  const code = String(req.data?.code ?? '').trim().toUpperCase();
  return db.runTransaction(async (tx) => {
    const dref = db.collection('duels').doc(code);
    const d = await tx.get(dref);
    if (!d.exists || d.get('host.uid') !== uid) throw new HttpsError('not-found', 'Room not found.');
    if (d.get('status') !== 'waiting') throw new HttpsError('failed-precondition', 'The match has started.');
    const w = await getWallet(tx, uid);
    tx.update(walletRef(uid), { coins: w.coins + ECON.duelStake });
    addTxn(tx, uid, 'Duel cancelled · refund', ECON.duelStake);
    tx.update(dref, { status: 'cancelled' });
    return { wallet: view({ ...w, coins: w.coins + ECON.duelStake }) };
  });
});

/** Grades both players once both finished (or time ran out) and pays the winner. Idempotent. */
export const settleDuel = onCall(async (req) => {
  const uid = requireAuth(req);
  const code = String(req.data?.code ?? '').trim().toUpperCase();
  return db.runTransaction(async (tx) => {
    const dref = db.collection('duels').doc(code);
    const d = await tx.get(dref);
    if (!d.exists) throw new HttpsError('not-found', 'Room not found.');
    const players: string[] = d.get('players') ?? [];
    if (!players.includes(uid)) throw new HttpsError('permission-denied', 'Not your match.');
    if (d.get('status') === 'done') return d.get('result');
    if (d.get('status') !== 'active') throw new HttpsError('failed-precondition', 'Match not active.');
    const qids: string[] = d.get('questionIds');
    const answers: Record<string, Record<string, number>> = d.get('answers') ?? {};
    const deadline = (d.get('startedAt') as number) + (qids.length * (DUEL_SECS + 5) + 30) * 1000;
    const finished = players.every((p) => Object.keys(answers[p] ?? {}).length >= qids.length);
    if (!finished && Date.now() < deadline) throw new HttpsError('failed-precondition', 'Match still in progress.');

    const qs = await tx.getAll(...qids.map((id) => db.collection('questions').doc(id)));
    const key: Record<string, { answer: number; topic: string }> = {};
    for (const q of qs) if (q.exists) key[q.id] = { answer: q.get('answer'), topic: q.get('topic') };
    const [a, b] = players;
    const wa = await getWallet(tx, a), wb = await getWallet(tx, b);
    const choicesOf = (p: string) => qids.map((_, i) => (answers[p] ?? {})[String(i)] ?? null);
    const ga = grade(qids, key, choicesOf(a)), gb = grade(qids, key, choicesOf(b));
    const draw = ga.correct === gb.correct;
    const winner = draw ? null : ga.correct > gb.correct ? a : b;

    const pay = (p: string, w: Wallet, g: typeof ga) => {
      const won = winner === p;
      const coins = draw ? ECON.duelStake : won ? ECON.duelStake * 2 : 0;
      tx.update(walletRef(p), {
        coins: w.coins + coins, elo: w.elo + eloDelta(won, draw),
        duelW: w.duelW + (won ? 1 : 0), duelL: w.duelL + (!won && !draw ? 1 : 0),
      });
      if (coins) addTxn(tx, p, draw ? 'Duel draw · refund' : '1v1 Duel won', coins);
      return g.correct;
    };
    const result = { scores: { [a]: pay(a, wa, ga), [b]: pay(b, wb, gb) }, winner, draw };
    tx.update(dref, { status: 'done', result, settledAt: Date.now() });
    return result;
  });
});

// ─── Store purchases ─────────────────────────────────────────────
/**
 * data: { platform: 'android'|'ios', productId, token }  (token = Play purchaseToken, or the
 * App Store signed transaction JWS). Credits each purchase once.
 */
export const verifyPurchase = onCall(async (req) => {
  const uid = requireAuth(req);
  const platform = String(req.data?.platform ?? '');
  const productId = String(req.data?.productId ?? '');
  const token = String(req.data?.token ?? '');
  const product = PRODUCTS[productId];
  if (!product || !token) throw new HttpsError('invalid-argument', 'Unknown product.');

  let txId: string;
  let expiresAt: number | null = null;
  try {
    const r = platform === 'android' ? await verifyGoogle(productId, token, !product.consumable) : platform === 'ios' ? await verifyApple(token, productId) : null;
    if (!r) throw new Error('Unsupported platform');
    txId = `${platform}:${r.transactionId}`;
    expiresAt = r.expiresAt;
  } catch (e) {
    logger.warn('purchase verification failed', e);
    throw new HttpsError('permission-denied', 'Purchase could not be verified.');
  }

  return db.runTransaction(async (tx) => {
    const pref = db.collection('purchases').doc(Buffer.from(txId).toString('base64url').slice(0, 1400));
    const prev = await tx.get(pref);
    const w = await getWallet(tx, uid);
    if (prev.exists) {
      if (prev.get('uid') !== uid) throw new HttpsError('permission-denied', 'Purchase belongs to another account.');
      // renewals: refresh subscription expiry
      if (product.pro === 'monthly' && expiresAt && expiresAt > (w.proUntil ?? 0)) tx.update(walletRef(uid), { proUntil: expiresAt });
      return { wallet: view({ ...w, proUntil: Math.max(w.proUntil ?? 0, expiresAt ?? 0) || w.proUntil }), duplicate: true };
    }
    const upd: Partial<Wallet> = {};
    if (product.coins) upd.coins = w.coins + product.coins;
    if (product.hints) upd.hints = w.hints + product.hints;
    if (product.freezes) upd.freezes = w.freezes + product.freezes;
    if (product.pro === 'lifetime') upd.proLifetime = true;
    if (product.pro === 'monthly') upd.proUntil = expiresAt ?? Date.now() + 31 * 86400000;
    tx.update(walletRef(uid), upd);
    tx.create(pref, { uid, platform, productId, txId, at: FieldValue.serverTimestamp() });
    addTxn(tx, uid, product.label, product.coins ?? 0);
    return { wallet: view({ ...w, ...upd }), duplicate: false };
  });
});

// ─── Notifications ───────────────────────────────────────────────
/** Admin announcement: stored for every user's Inbox and pushed to the `all` topic. */
export const broadcast = onCall(async (req) => {
  const uid = requireAuth(req);
  await requireAdmin(uid);
  const title = String(req.data?.title ?? '').trim().slice(0, 120);
  const body = String(req.data?.body ?? '').trim().slice(0, 500);
  const kind = ['exam', 'coin', 'note', 'rank', 'streak', 'duel'].includes(req.data?.kind) ? req.data.kind : 'exam';
  if (!title) throw new HttpsError('invalid-argument', 'Title required.');
  const ref = await db.collection('announcements').add({ title, body, kind, at: FieldValue.serverTimestamp(), by: uid });
  let pushed = false;
  try {
    await getMessaging().send({ topic: 'all', notification: { title, body }, data: { kind, id: ref.id } });
    pushed = true;
  } catch (e) {
    logger.warn('topic push failed', e);
  }
  return { id: ref.id, pushed };
});

async function pushToUser(uid: string, title: string, body: string, kind: string) {
  const u = await db.collection('users').doc(uid).get();
  const tokens: string[] = ((u.get('fcmTokens') as string[] | undefined) ?? []).slice(-10);
  if (!tokens.length) return 0;
  const res = await getMessaging().sendEachForMulticast({ tokens, notification: { title, body }, data: { kind } });
  const dead = res.responses.map((r, j) => (r.success ? null : tokens[j])).filter((t): t is string => !!t);
  if (dead.length) await u.ref.update({ fcmTokens: FieldValue.arrayRemove(...dead) });
  return res.successCount;
}

/**
 * 19:30 IST every day: remind players whose streak breaks at midnight.
 * Reads only the players who last played yesterday (indexed equality query), page by page.
 */
export const streakReminder = onSchedule({ schedule: '30 19 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 540 }, async () => {
  const yesterday = addDays(istDay(new Date()), -1);
  let last: FirebaseFirestore.QueryDocumentSnapshot | null = null;
  let due = 0, sent = 0;
  for (;;) {
    let q = db.collection('wallets').where('lastDay', '==', yesterday).select('streak').limit(300);
    if (last) q = q.startAfter(last);
    const page = await q.get();
    if (page.empty) break;
    due += page.size;
    const results = await Promise.allSettled(page.docs.map((d) =>
      pushToUser(d.id, `🔥 ${d.get('streak')}-day streak at risk`, 'Play one quiz before midnight to keep it going.', 'streak')));
    results.forEach((r) => { if (r.status === 'fulfilled') sent += r.value; });
    last = page.docs[page.docs.length - 1];
    if (page.size < 300) break;
  }
  logger.info(`streakReminder: ${due} due, ${sent} pushes sent`);
});

// ─── Weekly tournament ───────────────────────────────────────────
/** Pays the top 3 of a finished week once and records the winners on `leaderboard/{week}`. */
async function closeWeekFor(weekId: string) {
  const meta = db.collection('leaderboard').doc(weekId);
  const top = await meta.collection('entries').orderBy('points', 'desc').limit(3).get();
  const result = await db.runTransaction(async (tx) => {
    const m = await tx.get(meta);
    if (m.get('closed') === true) return { alreadyClosed: true, winners: (m.get('winners') as unknown[]) ?? [] };
    const winners = top.docs.filter((d) => (d.get('points') as number) > 0);
    const wallets = await Promise.all(winners.map((d) => tx.get(walletRef(d.id))));
    const rec = winners.map((d, i) => ({
      uid: d.id, name: d.get('name') as string, points: d.get('points') as number,
      prize: wallets[i].exists ? (ECON.weeklyPrizes[i] ?? 0) : 0,
    }));
    rec.forEach((r, i) => {
      if (!r.prize) return;
      const w = wallets[i].data()!;
      tx.update(walletRef(r.uid), { coins: w.coins + r.prize });
      addTxn(tx, r.uid, `Weekly leaderboard · #${i + 1}`, r.prize, true);
    });
    tx.set(meta, { closed: true, closedAt: FieldValue.serverTimestamp(), winners: rec }, { merge: true });
    return { alreadyClosed: false, winners: rec };
  });
  if (!result.alreadyClosed) {
    await Promise.allSettled((result.winners as { uid: string; prize: number }[]).map((r, i) =>
      r.prize ? pushToUser(r.uid, `🏆 You finished #${i + 1} this week!`, `+${r.prize.toLocaleString('en-IN')} coins added to your balance.`, 'coin') : 0));
  }
  return result;
}

/** Monday 00:10 IST: close last week's leaderboard and pay the top 3. */
export const closeWeek = onSchedule({ schedule: '10 0 * * 1', timeZone: 'Asia/Kolkata' }, async () => {
  const r = await closeWeekFor(previousWeekId(new Date()));
  logger.info('closeWeek', r);
});

/** Admin: close a specific past week by hand (e.g. if the schedule was missed). */
export const closeWeekNow = onCall(async (req) => {
  const uid = requireAuth(req);
  await requireAdmin(uid);
  const weekId = String(req.data?.weekId ?? previousWeekId(new Date()));
  if (!/^\d{4}-\d{2}-\d{2}$/.test(weekId) || weekId >= istWeekId(new Date())) throw new HttpsError('invalid-argument', 'Only finished weeks can be closed.');
  return closeWeekFor(weekId);
});

// ─── Maintenance ─────────────────────────────────────────────────
/**
 * Admin: adds `rand` (needed for scalable random picking) and `updatedAt` (needed for the
 * app's incremental sync) to questions that don't have them. Safe to run any time.
 */
export const prepareQuestions = onCall({ timeoutSeconds: 540 }, async (req) => {
  const uid = requireAuth(req);
  await requireAdmin(uid);
  let last: FirebaseFirestore.QueryDocumentSnapshot | null = null;
  let updated = 0;
  for (;;) {
    let q = db.collection('questions').orderBy('__name__').limit(400);
    if (last) q = q.startAfter(last);
    const page = await q.get();
    if (page.empty) break;
    const b = db.batch();
    let n = 0;
    for (const d of page.docs) {
      const missing = typeof d.get('rand') !== 'number' || d.get('updatedAt') === undefined;
      if (missing) { b.update(d.ref, { rand: Math.random(), updatedAt: FieldValue.serverTimestamp() }); n++; }
    }
    if (n) await b.commit();
    updated += n;
    last = page.docs[page.docs.length - 1];
    if (page.size < 400) break;
  }
  return { updated };
});
