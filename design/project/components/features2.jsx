// features2.jsx — Analytics, Mistakes review (spaced repetition), Exam hub, Notifications, Quick actions
const { useState: useS2, useEffect: useE2 } = React;

const f2 = {
  serif: "'Fraunces', serif", mono: "'JetBrains Mono', monospace",
  eyebrow: (t) => ({ fontSize: 11, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }),
  h1: { fontFamily: "'Fraunces', serif", fontSize: 30, fontWeight: 500, letterSpacing: -0.7, lineHeight: 1.05, marginTop: 4 },
  card: (t) => ({ background: t.card, border: `1px solid ${t.line}`, borderRadius: 18 }),
  pill: (t, on) => ({ padding: '7px 14px', borderRadius: 999, whiteSpace: 'nowrap', background: on ? t.ink : t.card, color: on ? t.paper : t.ink, border: `1px solid ${on ? t.ink : t.line}`, fontSize: 12, fontWeight: 600, cursor: 'pointer' }),
  btn: (t) => ({ padding: '12px 18px', borderRadius: 14, border: 'none', background: t.ink, color: t.paper, fontFamily: 'inherit', fontSize: 14, fontWeight: 600, cursor: 'pointer' }),
};
function F2Title({ t, children, action, onAction }) {
  return <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between', padding: '22px 20px 10px' }}>
    <div style={{ fontFamily: f2.serif, fontWeight: 600, fontSize: 20, color: t.ink, letterSpacing: -0.3 }}>{children}</div>
    {action && <div onClick={onAction} style={{ fontSize: 13, color: t.primary, fontWeight: 600, cursor: 'pointer' }}>{action}</div>}
  </div>;
}
function F2Shell({ t, coins, streak, onProfile, onNav, tab, children }) {
  const TopBar = window.TopBar_ext, TabBar = window.TabBar_ext;
  return <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
    <TopBar t={t} coins={coins} streak={streak} onProfile={onProfile}/>
    {children}
    <div style={{ height: 100 }}></div>
    {tab && <TabBar t={t} active={tab} onNav={onNav}/>}
  </div>;
}

// ─── Quick actions grid (used on Home) ─────────────────────────
function QuickActions({ t, onNav }) {
  const items = [
    ['mock', 'Mock test', '100 Qs', 'M'], ['analytics', 'Analytics', 'Your stats', '↗'],
    ['mistakes', 'Mistakes', '18 due', '↺'], ['notes', 'Capsules', '3-min reads', '¶'],
    ['duel', '1v1 Duel', 'Win 200', '⚔'], ['exams', 'Exam hub', 'Dates & PYQs', '▤'],
    ['streak', 'Streak', 'Calendar', '✦'], ['shop', 'Coin shop', '+50% today', '◎'],
  ];
  return <div style={{ padding: '18px 20px 0', display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: 8 }}>
    {items.map(([id, label, sub, g]) => (
      <div key={id} onClick={() => onNav(id)} style={{ ...f2.card(t), borderRadius: 14, padding: '12px 4px 10px', textAlign: 'center', cursor: 'pointer' }}>
        <div style={{ width: 34, height: 34, borderRadius: 10, margin: '0 auto', background: t.soft, color: t.primaryDeep, display: 'flex', alignItems: 'center', justifyContent: 'center', fontFamily: f2.serif, fontWeight: 700, fontSize: 16 }}>{g}</div>
        <div style={{ fontSize: 11, fontWeight: 700, color: t.ink, marginTop: 6 }}>{label}</div>
        <div style={{ fontSize: 9, color: t.muted, marginTop: 1 }}>{sub}</div>
      </div>
    ))}
  </div>;
}

// ─── Analytics ─────────────────────────────────────────────────
function Analytics({ t, coins, streak, onNav, onProfile }) {
  const [range, setRange] = useS2('30d');
  const series = { '7d': [58, 61, 60, 66, 64, 70, 72], '30d': [48, 52, 50, 55, 58, 54, 60, 62, 61, 66, 64, 70, 69, 72], 'All': [35, 40, 44, 47, 50, 49, 55, 58, 60, 63, 66, 68, 70, 72] }[range];
  const W = 320, H = 110, max = 100, min = 30;
  const pts = series.map((v, i) => [i * (W / (series.length - 1)), H - ((v - min) / (max - min)) * H]);
  const path = pts.map((p, i) => (i ? 'L' : 'M') + p[0].toFixed(1) + ' ' + p[1].toFixed(1)).join(' ');
  const cutY = H - ((68 - min) / (max - min)) * H;
  const topics = [
    ['Gujarat History', 84], ['Polity', 78], ['Geography', 71], ['Gujarati Grammar', 69], ['Current Affairs', 58], ['Science & Tech', 52], ['Aptitude', 41], ['Reasoning', 47],
  ];
  const col = (v) => v >= 75 ? t.ok : v >= 55 ? t.primary : t.bad;
  return <F2Shell t={t} coins={coins} streak={streak} onProfile={onProfile} onNav={onNav} tab="profile">
    <div style={{ padding: '4px 20px 0' }}>
      <div style={f2.eyebrow(t)}>Performance · GPSC Class 1 & 2</div>
      <div style={f2.h1}>You're <span style={{ fontStyle: 'italic', color: t.primary }}>4 marks</span><br/>above cutoff.</div>
    </div>
    <div style={{ padding: '18px 20px 0' }}>
      <div style={{ ...f2.card(t), padding: 18, display: 'flex', alignItems: 'center', gap: 16 }}>
        <div style={{ position: 'relative', width: 96, height: 96, flexShrink: 0 }}>
          <svg width="96" height="96" viewBox="0 0 96 96" style={{ transform: 'rotate(-90deg)' }}>
            <circle cx="48" cy="48" r="40" fill="none" stroke={t.soft} strokeWidth="9"></circle>
            <circle cx="48" cy="48" r="40" fill="none" stroke={t.ok} strokeWidth="9" strokeLinecap="round" strokeDasharray={2 * Math.PI * 40} strokeDashoffset={2 * Math.PI * 40 * (1 - 0.72)}></circle>
          </svg>
          <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
            <div style={{ fontFamily: f2.serif, fontSize: 26, fontWeight: 600, lineHeight: 1 }}>144</div>
            <div style={{ fontSize: 9, color: t.muted, letterSpacing: 1 }}>/ 200</div>
          </div>
        </div>
        <div style={{ flex: 1, display: 'flex', flexDirection: 'column', gap: 8 }}>
          {[['Predicted score', '144', t.ink], ['Last year cutoff', '140', t.muted], ['Percentile', '91.4', t.ok]].map(([l, v, c]) => (
            <div key={l} style={{ display: 'flex', justifyContent: 'space-between', fontSize: 12 }}>
              <span style={{ color: t.muted }}>{l}</span><span style={{ fontFamily: f2.mono, fontWeight: 700, color: c }}>{v}</span>
            </div>
          ))}
        </div>
      </div>
    </div>
    <F2Title t={t}>Accuracy trend</F2Title>
    <div style={{ padding: '0 20px' }}>
      <div style={{ ...f2.card(t), padding: 16 }}>
        <div style={{ display: 'flex', gap: 6, marginBottom: 14 }}>
          {['7d', '30d', 'All'].map(r => <div key={r} onClick={() => setRange(r)} style={{ ...f2.pill(t, r === range), padding: '5px 12px', fontSize: 11 }}>{r}</div>)}
          <div style={{ marginLeft: 'auto', fontFamily: f2.mono, fontSize: 18, fontWeight: 700, color: t.ok }}>{series[series.length - 1]}%</div>
        </div>
        <svg width="100%" viewBox={`-4 -6 ${W + 8} ${H + 12}`} style={{ display: 'block', overflow: 'visible' }}>
          <line x1="0" x2={W} y1={cutY} y2={cutY} stroke={t.bad} strokeWidth="1" strokeDasharray="4 4"></line>
          <text x={W} y={cutY - 5} textAnchor="end" fontSize="9" fill={t.bad} fontFamily="JetBrains Mono">cutoff 68%</text>
          <path d={path + ` L ${W} ${H} L 0 ${H} Z`} fill={t.primary} opacity="0.1"></path>
          <path d={path} fill="none" stroke={t.primary} strokeWidth="2.5" strokeLinejoin="round" strokeLinecap="round"></path>
          <circle cx={pts[pts.length - 1][0]} cy={pts[pts.length - 1][1]} r="4.5" fill={t.primary} stroke={t.card} strokeWidth="2"></circle>
        </svg>
      </div>
    </div>
    <F2Title t={t}>Topic mastery</F2Title>
    <div style={{ padding: '0 20px', display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8 }}>
      {topics.map(([n, v]) => (
        <div key={n} style={{ borderRadius: 14, padding: '12px 12px', background: col(v) + '16', border: `1px solid ${col(v)}40` }}>
          <div style={{ fontSize: 12, fontWeight: 600, color: t.ink }}>{n}</div>
          <div style={{ display: 'flex', alignItems: 'baseline', gap: 4, marginTop: 4 }}>
            <div style={{ fontFamily: f2.serif, fontSize: 24, fontWeight: 600, color: col(v) }}>{v}</div>
            <div style={{ fontSize: 10, color: t.muted }}>%</div>
          </div>
        </div>
      ))}
    </div>
    <F2Title t={t}>Focus next</F2Title>
    <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
      {[['Aptitude · Time & Work', 'Lowest accuracy, high weight (18 Qs in paper)', '+6 marks'], ['Reasoning · Syllogisms', 'Avg 41s per Q — 2× your pace', '+3 marks']].map(([h, s, g]) => (
        <div key={h} style={{ ...f2.card(t), borderRadius: 14, padding: '12px 14px', display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 14, fontWeight: 600 }}>{h}</div>
            <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>{s}</div>
          </div>
          <div style={{ fontSize: 11, fontWeight: 700, color: t.ok, fontFamily: f2.mono }}>{g}</div>
        </div>
      ))}
    </div>
  </F2Shell>;
}

// ─── Mistakes review (spaced repetition) ───────────────────────
function MistakesReview({ t, coins, streak, onNav, onProfile }) {
  const deck = [
    { q: 'Which Article of the Constitution deals with the Right to Education?', a: 'Article 21A', why: 'Inserted by the 86th Amendment, 2002.', topic: 'Polity', missed: 2 },
    { q: 'Who founded Ahmedabad in 1411 CE?', a: 'Ahmad Shah I', why: 'Sultan of the Muzaffarid dynasty, on the banks of the Sabarmati.', topic: 'History', missed: 1 },
    { q: 'Highest peak in Gujarat?', a: 'Gorakhnath (Girnar)', why: '~1,117 m, in Junagadh district.', topic: 'Geography', missed: 3 },
    { q: 'Kandla port was renamed to?', a: 'Deendayal Port', why: 'Renamed in 2017.', topic: 'Geography', missed: 1 },
  ];
  const [i, setI] = useS2(0);
  const [flip, setFlip] = useS2(false);
  const [done, setDone] = useS2(0);
  const card = deck[i % deck.length];
  function rate() { setFlip(false); setDone(d => d + 1); setI(x => x + 1); }
  const due = 18 - done;
  return <F2Shell t={t} coins={coins} streak={streak} onProfile={onProfile} onNav={onNav} tab="browse">
    <div style={{ padding: '4px 20px 0' }}>
      <div style={f2.eyebrow(t)}>Mistakes deck · spaced repetition</div>
      <div style={f2.h1}>Fix what<br/><span style={{ fontStyle: 'italic', color: t.primary }}>you missed.</span></div>
    </div>
    <div style={{ padding: '16px 20px 0', display: 'flex', alignItems: 'center', gap: 10 }}>
      <div style={{ flex: 1, height: 6, borderRadius: 3, background: t.soft, overflow: 'hidden' }}>
        <div style={{ height: '100%', width: `${(done / 18) * 100}%`, background: t.ok, transition: 'width .3s' }}></div>
      </div>
      <div style={{ fontFamily: f2.mono, fontSize: 12, fontWeight: 700 }}>{Math.max(due, 0)} due</div>
    </div>
    <div style={{ padding: '18px 20px 0' }}>
      <div onClick={() => setFlip(f => !f)} style={{ ...f2.card(t), borderRadius: 22, padding: '22px 20px', minHeight: 260, cursor: 'pointer', display: 'flex', flexDirection: 'column', background: flip ? t.ink : t.card, color: flip ? t.paper : t.ink, transition: 'background .25s' }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 10, letterSpacing: 1.5, textTransform: 'uppercase', fontWeight: 700, opacity: 0.7 }}>
          <span>{card.topic}</span><span>Missed {card.missed}×</span>
        </div>
        {!flip ? <>
          <div style={{ fontFamily: f2.serif, fontSize: 22, lineHeight: 1.3, fontWeight: 500, marginTop: 18 }}>{card.q}</div>
          <div style={{ marginTop: 'auto', fontSize: 12, color: t.muted, textAlign: 'center' }}>Tap to reveal answer</div>
        </> : <>
          <div style={{ fontSize: 11, opacity: 0.6, marginTop: 18 }}>Answer</div>
          <div style={{ fontFamily: f2.serif, fontSize: 30, fontWeight: 600, marginTop: 4, color: t.gold }}>{card.a}</div>
          <div style={{ fontSize: 14, opacity: 0.85, marginTop: 10, lineHeight: 1.45 }}>{card.why}</div>
        </>}
      </div>
    </div>
    <div style={{ padding: '14px 20px 0', display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 8, opacity: flip ? 1 : 0.35, pointerEvents: flip ? 'auto' : 'none' }}>
      {[['Again', '1 min', t.bad], ['Good', '3 days', t.primary], ['Easy', '9 days', t.ok]].map(([l, s, c]) => (
        <div key={l} onClick={rate} style={{ borderRadius: 14, padding: '12px 0', textAlign: 'center', border: `1.5px solid ${c}`, background: c + '14', cursor: 'pointer' }}>
          <div style={{ fontSize: 14, fontWeight: 700, color: c }}>{l}</div>
          <div style={{ fontSize: 10, color: t.muted, marginTop: 2, fontFamily: f2.mono }}>{s}</div>
        </div>
      ))}
    </div>
    <F2Title t={t}>Bookmarked</F2Title>
    <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
      {[['Polity', 24], ['Gujarat History', 17], ['Current Affairs · Nov 2026', 11]].map(([n, c]) => (
        <div key={n} style={{ ...f2.card(t), borderRadius: 14, padding: '12px 14px', display: 'flex', alignItems: 'center' }}>
          <div style={{ flex: 1, fontSize: 14, fontWeight: 600 }}>{n}</div>
          <div style={{ fontFamily: f2.mono, fontSize: 12, color: t.muted }}>{c} Qs ›</div>
        </div>
      ))}
    </div>
  </F2Shell>;
}

// ─── Exam hub: countdowns, alerts, previous-year papers ────────
function ExamHub({ t, coins, streak, onNav, onProfile }) {
  const [tracked, setTracked] = useS2({ gpsc: true, gsssb: true });
  const exams = [
    { id: 'gpsc', name: 'GPSC Class 1 & 2 Prelims', date: '08 Feb 2027', days: 57, posts: 412, status: 'Admit card soon' },
    { id: 'gsssb', name: 'GSSSB CCE Group A', date: '14 Mar 2027', days: 91, posts: 4300, status: 'Applications open' },
    { id: 'psi', name: 'PSI / LRD Written', date: '25 Apr 2027', days: 133, posts: 1382, status: 'Notified' },
    { id: 'talati', name: 'Talati cum Mantri', date: 'TBA', days: null, posts: 3014, status: 'Expected' },
  ];
  const [year, setYear] = useS2('2025');
  const pyqs = { '2025': ['GPSC Prelims GS-1', 'GPSC Prelims GS-2', 'GSSSB CCE Prelims'], '2024': ['GPSC Prelims GS-1', 'Talati Mantri', 'PSI Prelims'], '2023': ['Bin Sachivalay Clerk', 'GPSC Mains GS-3', 'LRD Constable'] }[year];
  const next = exams[0];
  return <F2Shell t={t} coins={coins} streak={streak} onProfile={onProfile} onNav={onNav} tab="leader">
    <div style={{ padding: '4px 20px 0', display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between' }}>
      <div>
        <div style={f2.eyebrow(t)}>Exam hub</div>
        <div style={f2.h1}>Know the date.<br/><span style={{ fontStyle: 'italic', color: t.primary }}>Own the date.</span></div>
      </div>
      <div onClick={() => onNav('notifs')} style={{ position: 'relative', width: 40, height: 40, borderRadius: 12, ...f2.card(t), display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', fontSize: 16 }}>
        ◔<div style={{ position: 'absolute', top: -4, right: -4, minWidth: 18, height: 18, borderRadius: 9, background: t.bad, color: '#fff', fontSize: 10, fontWeight: 700, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>3</div>
      </div>
    </div>
    <div style={{ padding: '18px 20px 0' }}>
      <div style={{ borderRadius: 22, padding: 20, background: t.ink, color: t.paper, display: 'flex', alignItems: 'center', gap: 16 }}>
        <div style={{ textAlign: 'center' }}>
          <div style={{ fontFamily: f2.serif, fontSize: 58, fontWeight: 600, lineHeight: 0.9, color: t.gold, letterSpacing: -2 }}>{next.days}</div>
          <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', opacity: 0.7, marginTop: 4 }}>days left</div>
        </div>
        <div style={{ flex: 1, borderLeft: '1px solid rgba(255,255,255,0.15)', paddingLeft: 16 }}>
          <div style={{ fontSize: 15, fontWeight: 600 }}>{next.name}</div>
          <div style={{ fontSize: 12, opacity: 0.7, marginTop: 3 }}>{next.date} · {next.posts} posts</div>
          <div style={{ fontSize: 11, opacity: 0.85, marginTop: 8 }}>Plan: 2 mocks/week · 40 Qs/day</div>
        </div>
      </div>
    </div>
    <F2Title t={t}>Upcoming exams</F2Title>
    <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
      {exams.map(e => (
        <div key={e.id} style={{ ...f2.card(t), borderRadius: 14, padding: '12px 14px', display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ width: 46, textAlign: 'center' }}>
            <div style={{ fontFamily: f2.serif, fontSize: 20, fontWeight: 600, color: e.days ? t.ink : t.muted }}>{e.days ?? '—'}</div>
            <div style={{ fontSize: 9, color: t.muted }}>days</div>
          </div>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontSize: 13, fontWeight: 600 }}>{e.name}</div>
            <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>{e.date} · {e.posts.toLocaleString('en-IN')} posts · {e.status}</div>
          </div>
          <div onClick={() => setTracked(s => ({ ...s, [e.id]: !s[e.id] }))} style={{ padding: '6px 10px', borderRadius: 999, fontSize: 11, fontWeight: 700, cursor: 'pointer', background: tracked[e.id] ? t.primary : t.soft, color: tracked[e.id] ? '#fff' : t.ink }}>{tracked[e.id] ? 'Tracking' : 'Track'}</div>
        </div>
      ))}
    </div>
    <F2Title t={t}>Previous year papers</F2Title>
    <div style={{ padding: '0 20px 10px', display: 'flex', gap: 6 }}>
      {['2025', '2024', '2023'].map(y => <div key={y} onClick={() => setYear(y)} style={f2.pill(t, y === year)}>{y}</div>)}
    </div>
    <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
      {pyqs.map((p, k) => (
        <div key={p} style={{ ...f2.card(t), borderRadius: 14, padding: '12px 14px', display: 'flex', alignItems: 'center', gap: 12 }}>
          <div style={{ width: 36, height: 44, borderRadius: 6, background: t.soft, display: 'flex', alignItems: 'center', justifyContent: 'center', fontFamily: f2.mono, fontSize: 10, fontWeight: 700, color: t.primaryDeep }}>{year.slice(2)}</div>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 13, fontWeight: 600 }}>{p}</div>
            <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>{100 + k * 50} Qs · with answer key & solutions</div>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 4, fontSize: 12, fontWeight: 700, color: k === 0 ? t.ok : t.primaryDeep }}>
            {k === 0 ? 'Free' : <><window.Coin size={13}/> 80</>}
          </div>
        </div>
      ))}
    </div>
  </F2Shell>;
}

// ─── Notifications ─────────────────────────────────────────────
function Notifications({ t, coins, streak, onNav, onProfile }) {
  const [items, setItems] = useS2([
    { k: 'exam', title: 'GSSSB CCE: 4,300 posts notified', sub: 'Applications close 05 Jan 2027', time: '12m', unread: true },
    { k: 'coin', title: 'You won 5,000 coins', sub: 'Daily Challenge · Top 3 finish', time: '1h', unread: true },
    { k: 'duel', title: 'Darshan challenged you', sub: 'GPSC GS · 10 Qs · 100 coins', time: '2h', unread: true, action: 'Accept' },
    { k: 'rank', title: 'You climbed 38 places', sub: 'Now #142 this week', time: '5h' },
    { k: 'streak', title: 'Streak at risk', sub: 'Play 1 quiz before midnight', time: 'Yesterday' },
    { k: 'note', title: 'New capsule: Gujarat Budget 2026–27', sub: '4-min read · 16 Qs', time: '2d' },
  ]);
  const glyph = { exam: '▤', coin: '◎', duel: '⚔', rank: '↑', streak: '✦', note: '¶' };
  const unread = items.filter(x => x.unread).length;
  return <F2Shell t={t} coins={coins} streak={streak} onProfile={onProfile} onNav={onNav} tab="home">
    <div style={{ padding: '4px 20px 0', display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between' }}>
      <div>
        <div style={f2.eyebrow(t)}>{unread} unread</div>
        <div style={f2.h1}>Inbox</div>
      </div>
      <div onClick={() => setItems(xs => xs.map(x => ({ ...x, unread: false })))} style={{ fontSize: 13, color: t.primary, fontWeight: 600, cursor: 'pointer' }}>Mark all read</div>
    </div>
    <div style={{ margin: '16px 20px 0', ...f2.card(t), overflow: 'hidden' }}>
      {items.map((n, i) => (
        <div key={i} onClick={() => setItems(xs => xs.map((x, j) => j === i ? { ...x, unread: false } : x))} style={{ display: 'flex', gap: 12, padding: '14px', borderBottom: i < items.length - 1 ? `1px solid ${t.line}` : 'none', background: n.unread ? t.soft : 'transparent', cursor: 'pointer' }}>
          <div style={{ width: 36, height: 36, borderRadius: 10, flexShrink: 0, background: n.k === 'coin' ? t.gold : n.k === 'streak' ? t.bad + '22' : t.card, border: `1px solid ${t.line}`, display: 'flex', alignItems: 'center', justifyContent: 'center', fontFamily: f2.serif, fontWeight: 700, color: n.k === 'streak' ? t.bad : t.primaryDeep }}>{glyph[n.k]}</div>
          <div style={{ flex: 1, minWidth: 0 }}>
            <div style={{ fontSize: 14, fontWeight: n.unread ? 700 : 500 }}>{n.title}</div>
            <div style={{ fontSize: 12, color: t.muted, marginTop: 2 }}>{n.sub}</div>
            {n.action && <div onClick={(e) => { e.stopPropagation(); onNav('duel'); }} style={{ display: 'inline-block', marginTop: 8, padding: '6px 12px', borderRadius: 999, background: t.ink, color: t.paper, fontSize: 12, fontWeight: 700 }}>{n.action} →</div>}
          </div>
          <div style={{ fontSize: 11, color: t.muted, whiteSpace: 'nowrap' }}>{n.time}</div>
        </div>
      ))}
    </div>
  </F2Shell>;
}

Object.assign(window, { QuickActions, Analytics, MistakesReview, ExamHub, Notifications });
