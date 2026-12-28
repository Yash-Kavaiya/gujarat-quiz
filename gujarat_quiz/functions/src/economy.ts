// Pure game-economy logic shared by the callable functions. No Firebase imports,
// so it can be unit-tested directly. Keep in sync with `Econ` / categories in the app.

export const ECON = {
  signupBonus: 500,
  referralBonus: 500,
  referralMonthlyCap: 10,
  hintCost: 50,
  dailyEntry: 50,
  mockCost: 100,
  pyqCost: 80,
  freezeCost: 200,
  freezeWeeklyLimit: 2,
  bigWin: 5000,
  duelStake: 100,
  perCorrect: 30,
  perfectBonus: 200,
  winThreshold: 80,
  sessionMaxAgeMs: 3 * 60 * 60 * 1000,
  smartCost: 40,
  checkinReward: 20,
  checkinWeekBonus: 100, // on every 7th consecutive check-in
  weeklyPrizes: [5000, 5000, 5000], // top 3 of the weekly leaderboard
  milestones: { 7: 100, 14: 300, 30: 1000, 100: 5000 } as Record<number, number>,
};

/** Category → entry cost and question topics (empty = all topics). Mirrors lib/data/categories.dart. */
export const CATEGORIES: Record<string, { cost: number; topics: string[] }> = {
  gpsc: { cost: 100, topics: [] }, gsssb: { cost: 100, topics: [] }, psi: { cost: 80, topics: [] },
  talati: { cost: 80, topics: [] }, tet: { cost: 60, topics: [] }, gset: { cost: 80, topics: [] },
  lrd: { cost: 60, topics: [] }, bin: { cost: 60, topics: [] },
  hist: { cost: 40, topics: ['history', 'gk'] }, geo: { cost: 40, topics: ['geography', 'economy'] },
  pol: { cost: 40, topics: ['polity'] }, cur: { cost: 40, topics: ['current', 'economy', 'science'] },
  sci: { cost: 40, topics: ['science'] }, qa: { cost: 40, topics: ['aptitude'] },
  rea: { cost: 40, topics: ['reasoning', 'aptitude'] }, eng: { cost: 40, topics: ['english'] },
  guj: { cost: 40, topics: ['gujarati'] }, head: { cost: 80, topics: [] }, mam: { cost: 80, topics: [] },
  forest: { cost: 60, topics: ['environment', 'geography', 'science'] }, eco: { cost: 40, topics: ['economy'] },
  env: { cost: 40, topics: ['environment'] }, comp: { cost: 40, topics: ['computer'] },
  rev: { cost: 60, topics: ['gk', 'polity', 'geography'] }, mock: { cost: 100, topics: [] },
};

export const TOPICS = ['history', 'gk', 'polity', 'geography', 'economy', 'science', 'aptitude', 'reasoning',
  'english', 'gujarati', 'computer', 'environment', 'current'];

export const MOCK_SECTIONS: Record<string, string[]> = {
  'General Studies': ['history', 'gk', 'polity', 'geography', 'economy', 'science', 'environment', 'current', 'computer'],
  'Aptitude': ['aptitude', 'reasoning'],
  'Language': ['english', 'gujarati'],
};
export const MOCK_SECTION_CAP = 34;

/** What a quiz session is for. */
export type QuizKind = 'practice' | 'daily' | 'mock' | 'pyq' | 'duel';

export interface Spend {
  cost: number;
  label: string;
  kind?: QuizKind; // when set, a quiz session is opened
  catId?: string;
  topics?: string[];
  count?: number;
}

/** Price table. Returns null for unknown items. */
export function priceFor(item: string, opts: { pro: boolean; hints: number }): Spend | null {
  const [type, arg] = item.split(':', 2);
  switch (type) {
    case 'practice': {
      const c = CATEGORIES[arg];
      if (!c || arg === 'mock') return null;
      return { cost: c.cost, label: `Practice · ${arg}`, kind: 'practice', catId: arg, topics: c.topics, count: 10 };
    }
    case 'smart': {
      // smart:<topic>,<topic>,... — weakest topics chosen by the app
      const topics = (arg ?? '').split(',').map((t) => t.trim()).filter((t) => TOPICS.includes(t));
      if (!topics.length || topics.length > 5) return null;
      return { cost: ECON.smartCost, label: 'Smart practice', kind: 'practice', catId: 'smart', topics: [...new Set(topics)], count: 10 };
    }
    case 'daily':
      return { cost: ECON.dailyEntry, label: 'Daily Challenge entry', kind: 'daily', catId: 'pol', topics: ['polity', 'history', 'gk'], count: 15 };
    case 'mock':
      return { cost: opts.pro ? 0 : ECON.mockCost, label: 'GPSC Mock Test', kind: 'mock', catId: 'mock' };
    case 'pyq':
      if (!arg) return null;
      return { cost: ECON.pyqCost, label: `PYQ · ${arg}` };
    case 'hint':
      return { cost: opts.hints > 0 ? 0 : ECON.hintCost, label: 'Hint · 50/50' };
    case 'freeze':
      return { cost: ECON.freezeCost, label: 'Streak Freeze' };
    default:
      return null;
  }
}

/** Day key in India Standard Time (UTC+05:30), e.g. 2026-12-14. */
export function istDay(d: Date): string {
  const t = new Date(d.getTime() + 330 * 60 * 1000);
  return t.toISOString().slice(0, 10);
}
export function addDays(day: string, n: number): string {
  const d = new Date(day + 'T00:00:00Z');
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}
/** Monday of the IST week, used as the leaderboard week id. */
export function istWeekId(d: Date): string {
  const day = istDay(d);
  const dow = new Date(day + 'T00:00:00Z').getUTCDay(); // 0 = Sunday
  return addDays(day, -((dow + 6) % 7));
}

export interface Grade {
  correct: number;
  total: number;
  score: number;
  topics: Record<string, [number, number]>;
  wrongIds: string[];
}

/** Grades choices against the answer key. Missing / null / out-of-range choices count as wrong. */
export function grade(questionIds: string[], key: Record<string, { answer: number; topic: string }>, choices: (number | null)[]): Grade {
  let correct = 0;
  const topics: Record<string, [number, number]> = {};
  const wrongIds: string[] = [];
  questionIds.forEach((id, i) => {
    const k = key[id];
    if (!k) return; // question removed since the session started — not counted
    const ok = choices[i] === k.answer;
    const t = (topics[k.topic] ??= [0, 0]);
    t[1]++;
    if (ok) {
      correct++;
      t[0]++;
    } else {
      wrongIds.push(id);
    }
  });
  const total = Object.values(topics).reduce((a, t) => a + t[1], 0);
  return { correct, total, score: total === 0 ? 0 : Math.round((correct * 100) / total), topics, wrongIds };
}

/** Coins for a graded quiz. */
export function reward(kind: QuizKind, g: Grade): { earned: number; won: boolean } {
  const big = (kind === 'daily' || kind === 'mock') && g.score >= ECON.winThreshold;
  if (big) return { earned: ECON.bigWin, won: true };
  if (kind === 'duel') return { earned: 0, won: false };
  return { earned: g.correct * ECON.perCorrect + (g.score >= ECON.winThreshold ? ECON.perfectBonus : 0), won: false };
}

/** Leaderboard points: 10 per correct answer, +50 for 80%+. */
export function leaderboardPoints(g: Grade): number {
  return g.correct * 10 + (g.score >= ECON.winThreshold ? 50 : 0);
}

export interface StreakState {
  streak: number;
  longest: number;
  lastDay: string | null;
  freezes: number;
  frozenDays: string[];
  milestones: number[];
}

/**
 * Marks `today` as played. Missed days since lastDay are covered by owned freezes
 * (one per day); if freezes run out the streak restarts. Returns coins earned from milestones.
 */
export function playDay(s: StreakState, today: string): { state: StreakState; milestoneCoins: number; newMilestones: number[]; usedFreezes: string[] } {
  const st: StreakState = { ...s, frozenDays: [...s.frozenDays], milestones: [...s.milestones] };
  const usedFreezes: string[] = [];
  if (st.lastDay === today) return { state: st, milestoneCoins: 0, newMilestones: [], usedFreezes };
  if (st.lastDay === null) {
    st.streak = 1;
  } else {
    let d = addDays(st.lastDay, 1);
    let broken = false;
    while (d < today) {
      if (st.freezes > 0) {
        st.freezes--;
        st.frozenDays.push(d);
        usedFreezes.push(d);
      } else {
        broken = true;
        break;
      }
      d = addDays(d, 1);
    }
    st.streak = broken ? 1 : st.streak + 1;
  }
  st.lastDay = today;
  st.longest = Math.max(st.longest, st.streak);
  let milestoneCoins = 0;
  const newMilestones: number[] = [];
  for (const [days, coins] of Object.entries(ECON.milestones)) {
    const n = Number(days);
    if (st.streak >= n && !st.milestones.includes(n)) {
      st.milestones.push(n);
      newMilestones.push(n);
      milestoneCoins += coins;
    }
  }
  return { state: st, milestoneCoins, newMilestones, usedFreezes };
}

/** Freeze purchases in the current IST week. */
export function freezesThisWeek(purchaseDays: string[], now: Date): number {
  const wk = istWeekId(now);
  return purchaseDays.filter((d) => d >= wk).length;
}

export function eloDelta(won: boolean, draw: boolean): number {
  return draw ? 0 : won ? 16 : -14;
}

/** Referral codes: 6 chars, no ambiguous letters. */
const ALPHA = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
export function makeCode(rand: () => number = Math.random, len = 6): string {
  let s = '';
  for (let i = 0; i < len; i++) s += ALPHA[Math.floor(rand() * ALPHA.length)];
  return s;
}

/** In-app products and what they grant. Keep in sync with lib/services/purchases.dart. */
export const PRODUCTS: Record<string, { coins?: number; hints?: number; freezes?: number; pro?: 'monthly' | 'lifetime'; label: string; consumable: boolean }> = {
  coins_500: { coins: 500, label: 'Coin pack · 500', consumable: true },
  coins_1200: { coins: 1200, label: 'Coin pack · 1,200', consumable: true },
  coins_3000: { coins: 3000, label: 'Coin pack · 3,000', consumable: true },
  coins_8000: { coins: 8000, label: 'Coin pack · 8,000', consumable: true },
  coins_20000: { coins: 20000, label: 'Coin pack · 20,000', consumable: true },
  hints_5: { hints: 5, label: '5 Hints', consumable: true },
  hints_15: { hints: 15, label: '15 Hints', consumable: true },
  streak_freeze: { freezes: 1, label: 'Streak Freeze', consumable: true },
  pro_monthly: { pro: 'monthly', label: 'Aspirant Pro', consumable: false },
  pro_lifetime: { pro: 'lifetime', label: 'Pro Lifetime', consumable: false },
};

export function shuffle<T>(a: T[], rand: () => number = Math.random): T[] {
  const r = [...a];
  for (let i = r.length - 1; i > 0; i--) {
    const j = Math.floor(rand() * (i + 1));
    [r[i], r[j]] = [r[j], r[i]];
  }
  return r;
}

/** Daily check-in: +20, and +100 extra on every 7th consecutive day. Null when already claimed today. */
export function checkin(lastDay: string | null, streak: number, today: string): { reward: number; streak: number } | null {
  if (lastDay === today) return null;
  const s = lastDay === addDays(today, -1) ? streak + 1 : 1;
  return { reward: ECON.checkinReward + (s % 7 === 0 ? ECON.checkinWeekBonus : 0), streak: s };
}

/** The leaderboard week that ended most recently (the Monday before the current week). */
export function previousWeekId(now: Date): string {
  return addDays(istWeekId(now), -7);
}
