// Gujarat Quiz — Cloud Functions (2nd gen, asia-south1).
//
// When `config/app.serverEconomy` is true, the app routes every coin movement through these
// callables, so balances, quiz rewards, streak milestones, leaderboard points, referrals,
// duel stakes and store purchases are decided on the server and can't be faked by a client.

import { initializeApp } from 'firebase-admin/app';
import { FieldValue, Firestore, getFirestore, Transaction, DocumentReference } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { setGlobalOptions } from 'firebase-functions/v2';
import { HttpsError, onCall, CallableRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { logger } from 'firebase-functions';

import {
  ECON, MOCK_SECTIONS, MOCK_SECTION_CAP, PRODUCTS, QuizKind, addDays, eloDelta, freezesThisWeek,
  grade, istDay, istWeekId, leaderboardPoints, makeCode, playDay, priceFor, reward, shuffle,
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
}

const walletRef = (uid: string) => db.collection('wallets').doc(uid) as DocumentReference<Wallet>;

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
    refCount: w.refCount, freezesThisWeek: freezesThisWeek(w.freezeBuys, new Date()),
  };
}

/** Random active question ids, optionally limited to topics. */
async function pickQuestionIds(topics: string[], count: number): Promise<string[]> {
  let q = db.collection('questions').where('active', '==', true);
  if (topics.length) q = q.where('topic', 'in', topics.slice(0, 30));
  const snap = await q.select().limit(3000).get();
  let ids = shuffle(snap.docs.map((d) => d.id));
  if (ids.length < count && topics.length) {
    // top up from the whole bank, like the app does offline
    const all = await db.collection('questions').where('active', '==', true).select().limit(3000).get();
    const extra = shuffle(all.docs.map((d) => d.id).filter((id) => !ids.includes(id)));
    ids = [...ids, ...extra];
  }
  return ids.slice(0, count);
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
  if (item.startsWith('practice:') || item === 'daily') {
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
      tx.create(sref, { kind, catId: p.catId ?? 'gpsc', label: p.label, questionIds, createdAt: Date.now(), used: false });
      sessionId = sref.id;
    }
    return { wallet: view({ ...w, ...upd }), sessionId, questionIds };
  });
});

// ─── Quiz submission ─────────────────────────────────────────────
/** data: { sessionId, choices: (number|null)[], secs } */
export const submitQuiz = onCall(async (req) => {
  const uid = requireAuth(req);
  const sessionId = String(req.data?.sessionId ?? '');
  const choices: (number | null)[] = Array.isArray(req.data?.choices) ? req.data.choices.map((c: unknown) => (typeof c === 'number' ? c : null)) : [];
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
      questionIds, perQ: DUEL_SECS, answers: { [uid]: {} }, createdAt: Date.now(), startedAt: null, result: null,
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

/** 19:30 IST every day: remind players whose streak will break at midnight. */
export const streakReminder = onSchedule({ schedule: '30 19 * * *', timeZone: 'Asia/Kolkata' }, async () => {
  const today = istDay(new Date());
  const snap = await db.collection('wallets').where('streak', '>', 0).select('streak', 'lastDay').limit(5000).get();
  const due = snap.docs.filter((d) => d.get('lastDay') !== today && d.get('lastDay') === addDays(today, -1));
  let sent = 0;
  for (let i = 0; i < due.length; i += 100) {
    const users = await db.getAll(...due.slice(i, i + 100).map((d) => db.collection('users').doc(d.id)));
    for (const u of users) {
      const tokens: string[] = (u.get('fcmTokens') as string[] | undefined) ?? [];
      if (!tokens.length) continue;
      const streak = due.find((d) => d.id === u.id)?.get('streak') ?? 0;
      const res = await getMessaging().sendEachForMulticast({
        tokens: tokens.slice(-10),
        notification: { title: `🔥 ${streak}-day streak at risk`, body: 'Play one quiz before midnight to keep it going.' },
        data: { kind: 'streak' },
      });
      sent += res.successCount;
      const dead = res.responses.map((r, j) => (r.success ? null : tokens.slice(-10)[j])).filter((t): t is string => !!t);
      if (dead.length) await u.ref.update({ fcmTokens: FieldValue.arrayRemove(...dead) });
    }
  }
  logger.info(`streakReminder: ${due.length} due, ${sent} pushes sent`);
});
