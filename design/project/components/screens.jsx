// screens.jsx — All Gujarat Quiz screen components.
// Uses window.Coin + IOS* frame primitives.

const { useState, useEffect, useRef, useMemo } = React;

// ─── Design tokens ────────────────────────────────────────────
const TOKENS = {
  saffron:    { ink: '#1B140A', paper: '#FAF5EC', card: '#FFFFFF', primary: '#D97A1C', primaryDeep: '#B45B0B', accent: '#2A3668', gold: '#E79E1F', ok: '#2F7D4F', bad: '#B23A3A', muted: '#6E6356', soft: '#F1E8D6', line: 'rgba(27,20,10,0.08)' },
  indigo:     { ink: '#0D0F22', paper: '#F3F1FA', card: '#FFFFFF', primary: '#4A48C4', primaryDeep: '#2E2C8E', accent: '#E79E1F', gold: '#E79E1F', ok: '#2F7D4F', bad: '#B23A3A', muted: '#6E6980', soft: '#E7E2F3', line: 'rgba(13,15,34,0.08)' },
  midnight:   { ink: '#F4EDE0', paper: '#141318', card: '#1E1C24', primary: '#E79E1F', primaryDeep: '#B4771A', accent: '#8D88F7', gold: '#F4C13A', ok: '#6ED197', bad: '#F07272', muted: '#8B8496', soft: '#252330', line: 'rgba(255,255,255,0.08)' },
};

// ─── Categories ───────────────────────────────────────────────
const CATEGORIES = [
  { id: 'gpsc',    short: 'GPSC',     name: 'GPSC Class 1 & 2',        gu: 'જીપીએસસી',      count: 1840, cost: 100, diff: 'Hard',   hot: true,  tag: 'Flagship' },
  { id: 'gsssb',   short: 'GSSSB',    name: 'GSSSB Clerk (CCE)',       gu: 'જીએસએસએસબી',    count: 1420, cost: 100, diff: 'Medium', hot: true,  tag: '5k vacancies' },
  { id: 'psi',     short: 'PSI',      name: 'Police Sub Inspector',    gu: 'પોલીસ એસ.આઈ.',   count: 980,  cost: 80,  diff: 'Hard',   hot: false, tag: 'Exam in 42d' },
  { id: 'talati',  short: 'Talati',   name: 'Talati cum Mantri',       gu: 'તલાટી',          count: 1160, cost: 80,  diff: 'Medium', hot: true,  tag: 'Trending' },
  { id: 'tet',     short: 'TET/TAT',  name: 'Teacher Eligibility',     gu: 'શિક્ષક પાત્રતા',  count: 760,  cost: 60,  diff: 'Medium' },
  { id: 'gset',    short: 'GSET',     name: 'Gujarat Eligibility Test',gu: 'જી-સેટ',         count: 540,  cost: 80,  diff: 'Hard' },
  { id: 'lrd',     short: 'LRD',      name: 'Police Constable / LRD',  gu: 'કોન્સ્ટેબલ',       count: 890,  cost: 60,  diff: 'Easy' },
  { id: 'bin',     short: 'Bin Sach', name: 'Bin Sachivalay Clerk',    gu: 'બિન સચિવાલય',    count: 670,  cost: 60,  diff: 'Medium' },
  { id: 'hist',    short: 'History',  name: 'Gujarat History',         gu: 'ઈતિહાસ',         count: 420,  cost: 40,  diff: 'Easy' },
  { id: 'geo',     short: 'Geo',      name: 'Geography & Economy',     gu: 'ભૂગોળ',          count: 380,  cost: 40,  diff: 'Medium' },
  { id: 'pol',     short: 'Polity',   name: 'Polity & Constitution',   gu: 'રાજનીતિ',        count: 460,  cost: 40,  diff: 'Medium' },
  { id: 'cur',     short: 'Current',  name: 'Current Affairs',         gu: 'કરંટ અફેર્સ',     count: 320,  cost: 40,  diff: 'Easy',   hot: true, tag: 'Weekly' },
  { id: 'sci',     short: 'Science',  name: 'Science & Tech',          gu: 'વિજ્ઞાન',         count: 510,  cost: 40,  diff: 'Medium' },
  { id: 'qa',      short: 'Aptitude', name: 'Quantitative Aptitude',   gu: 'ગણિત',           count: 680,  cost: 40,  diff: 'Hard' },
  { id: 'rea',     short: 'Reason',   name: 'Logical Reasoning',       gu: 'તર્કશક્તિ',        count: 590,  cost: 40,  diff: 'Medium' },
  { id: 'eng',     short: 'English',  name: 'English Language',        gu: 'અંગ્રેજી',         count: 440,  cost: 40,  diff: 'Easy' },
  { id: 'guj',     short: 'Gujarati', name: 'Gujarati Grammar',        gu: 'વ્યાકરણ',         count: 520,  cost: 40,  diff: 'Easy' },
  { id: 'head',    short: 'Head',     name: 'GSSSB Head/Senior Clerk', gu: 'હેડ ક્લાર્ક',      count: 640,  cost: 80,  diff: 'Medium' },
  { id: 'mam',     short: 'Mamlatdar',name: 'Nayab Mamlatdar / DySO',  gu: 'મામલતદાર',       count: 480,  cost: 80,  diff: 'Hard' },
  { id: 'forest',  short: 'Forest',   name: 'Forest Guard / RFO',      gu: 'વન વિભાગ',        count: 410,  cost: 60,  diff: 'Medium' },
  { id: 'eco',     short: 'Econ',     name: 'Gujarat Budget & Econ.',  gu: 'અર્થવ્યવસ્થા',    count: 290,  cost: 40,  diff: 'Medium' },
  { id: 'env',     short: 'Env',      name: 'Environment & Ecology',   gu: 'પર્યાવરણ',        count: 260,  cost: 40,  diff: 'Easy' },
  { id: 'comp',    short: 'Comp',     name: 'Computer Knowledge',      gu: 'કમ્પ્યુટર',        count: 340,  cost: 40,  diff: 'Easy' },
  { id: 'rev',     short: 'Revenue',  name: 'Revenue / Talati GK',     gu: 'મહેસૂલ',          count: 380,  cost: 60,  diff: 'Medium' },
  { id: 'mock',    short: 'Mocks',    name: 'Full-Syllabus Mocks',     gu: 'મોક ટેસ્ટ',        count: 120,  cost: 100, diff: 'Hard',   hot: true, tag: 'Win 5,000' },
];

// ─── Sample quiz ──────────────────────────────────────────────
const SAMPLE_QUIZ = [
  { q: 'Who was the first Chief Minister of Gujarat after its formation in 1960?',
    gu: 'ગુજરાતના પ્રથમ મુખ્યમંત્રી કોણ હતા?',
    opts: ['Morarji Desai', 'Jivraj Narayan Mehta', 'Balwantrai Mehta', 'Hitendra Desai'],
    answer: 1,
    topic: 'Gujarat History',
    why: 'Dr. Jivraj Narayan Mehta served as Gujarat\'s first CM from 1 May 1960 until 1963.' },
  { q: 'The Statue of Unity, inaugurated in 2018, stands on which river?',
    gu: 'સ્ટેચ્યૂ ઓફ યુનિટી કઈ નદી પર આવેલ છે?',
    opts: ['Tapi', 'Sabarmati', 'Narmada', 'Mahi'],
    answer: 2,
    topic: 'Geography',
    why: 'The 182m statue sits on Sadhu Bet islet on the Narmada, facing the Sardar Sarovar Dam.' },
  { q: 'Which article of the Constitution deals with the right to education?',
    gu: 'બંધારણનો કયો અનુચ્છેદ શિક્ષણના અધિકાર સાથે સંબંધિત છે?',
    opts: ['Article 19', 'Article 21', 'Article 21A', 'Article 29'],
    answer: 2,
    topic: 'Polity',
    why: 'Article 21A, added by the 86th Amendment (2002), makes education a fundamental right for 6–14-year-olds.' },
  { q: 'Gujarat\'s state flower is:',
    gu: 'ગુજરાતનું રાજ્ય ફૂલ છે:',
    opts: ['Lotus', 'Marigold', 'African Marigold (Galgota)', 'Rose'],
    answer: 2,
    topic: 'Gujarat GK',
    why: 'Galgota (African Marigold) was notified as Gujarat\'s state flower.' },
  { q: 'The "Salt Satyagraha" of 1930 started from which Gujarat location?',
    gu: 'મીઠાનો સત્યાગ્રહ ગુજરાતના કયા સ્થળેથી શરૂ થયો?',
    opts: ['Porbandar', 'Sabarmati Ashram', 'Bardoli', 'Kheda'],
    answer: 1,
    topic: 'Freedom Movement',
    why: 'Gandhi began the 390km Dandi March from Sabarmati Ashram on 12 March 1930.' },
];

// ═══════════════════════════════════════════════════════════════
// Shared UI primitives
// ═══════════════════════════════════════════════════════════════
function TopBar({ t, coins, streak, onProfile }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: '8px 20px 14px',
    }}>
      <div onClick={onProfile} style={{
        display: 'flex', alignItems: 'center', gap: 10, cursor: 'pointer',
      }}>
        <div style={{
          width: 38, height: 38, borderRadius: 12,
          background: `linear-gradient(135deg, ${t.primary}, ${t.primaryDeep})`,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          color: '#fff', fontFamily: "'Fraunces', serif", fontWeight: 700, fontSize: 18,
          boxShadow: `0 4px 12px ${t.primary}40`,
        }}>AP</div>
        <div>
          <div style={{ fontSize: 11, color: t.muted, letterSpacing: 0.5, textTransform: 'uppercase' }}>Namaste</div>
          <div style={{ fontSize: 15, fontWeight: 600, color: t.ink, lineHeight: 1.1 }}>Aakash P.</div>
        </div>
      </div>
      <div style={{ display: 'flex', gap: 8 }}>
        <Pill t={t} icon="🔥" label={`${streak} day`} small />
        <CoinPill t={t} amount={coins} />
      </div>
    </div>
  );
}

function Pill({ t, icon, label, small }) {
  return (
    <div style={{
      display: 'inline-flex', alignItems: 'center', gap: 6,
      padding: small ? '6px 10px' : '8px 12px',
      background: t.card, border: `1px solid ${t.line}`,
      borderRadius: 999, fontSize: 13, fontWeight: 600, color: t.ink,
      fontVariantNumeric: 'tabular-nums',
    }}>
      <span style={{ fontSize: 14 }}>{icon}</span>{label}
    </div>
  );
}

function CoinPill({ t, amount }) {
  return (
    <div style={{
      display: 'inline-flex', alignItems: 'center', gap: 7,
      padding: '6px 12px 6px 8px',
      background: t.card, border: `1px solid ${t.line}`,
      borderRadius: 999, fontSize: 14, fontWeight: 700, color: t.ink,
      fontVariantNumeric: 'tabular-nums',
      fontFamily: "'JetBrains Mono', ui-monospace, monospace",
    }}>
      <Coin size={22} />
      {amount.toLocaleString('en-IN')}
    </div>
  );
}

function SectionTitle({ t, children, action }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'baseline', justifyContent: 'space-between',
      padding: '20px 20px 10px',
    }}>
      <div style={{
        fontFamily: "'Fraunces', serif", fontWeight: 600,
        fontSize: 20, color: t.ink, letterSpacing: -0.3,
      }}>{children}</div>
      {action && <div style={{ fontSize: 13, color: t.primary, fontWeight: 600 }}>{action}</div>}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Onboarding / signup bonus
// ═══════════════════════════════════════════════════════════════
function Onboarding({ t, onDone }) {
  const [phase, setPhase] = useState(0); // 0 welcome, 1 goal, 2 bonus, 3 ready
  const [goal, setGoal] = useState(null);
  const goals = [
    { id: 'gpsc', label: 'GPSC Class 1 & 2', sub: 'Prelims 2026' },
    { id: 'gsssb', label: 'GSSSB Clerk', sub: 'CCE pattern' },
    { id: 'talati', label: 'Talati cum Mantri', sub: 'GPSSB' },
    { id: 'psi', label: 'Police Sub Inspector', sub: 'Physical + Written' },
    { id: 'explore', label: 'Just exploring', sub: 'Show me everything' },
  ];

  return (
    <div style={{
      height: '100%', background: t.paper, color: t.ink,
      display: 'flex', flexDirection: 'column', position: 'relative',
      paddingTop: 54,
    }}>
      {/* decorative watermark */}
      <svg style={{ position: 'absolute', right: -40, top: 40, opacity: 0.05, pointerEvents: 'none' }}
           width="280" height="280" viewBox="0 0 100 100">
        <circle cx="50" cy="50" r="40" fill="none" stroke={t.ink} strokeWidth="0.5"/>
        <path d="M50 10 L50 90 M10 50 L90 50" stroke={t.ink} strokeWidth="0.3"/>
        <text x="50" y="56" textAnchor="middle" fontFamily="'Fraunces', serif" fontSize="22" fontWeight="700" fill={t.ink}>ગ</text>
      </svg>

      {phase === 0 && (
        <div style={{ padding: '48px 28px 28px', display: 'flex', flexDirection: 'column', height: '100%' }}>
          <div style={{
            fontSize: 11, letterSpacing: 2, textTransform: 'uppercase',
            color: t.muted, fontWeight: 600, marginBottom: 14,
          }}>Gujarat · Est. 1960</div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontWeight: 500,
            fontSize: 44, lineHeight: 1.02, letterSpacing: -1.2, color: t.ink,
          }}>
            Every<br/>
            aspirant<br/>
            <span style={{ fontStyle: 'italic', color: t.primary }}>deserves</span><br/>
            a fair shot.
          </div>
          <div style={{
            marginTop: 20, fontSize: 15, lineHeight: 1.5, color: t.muted, maxWidth: 300,
          }}>
            17,000+ questions sourced from GPSC, GSSSB & GPSSB papers.
            Bilingual. Offline. Built for Gujarat.
          </div>

          <div style={{ marginTop: 'auto', display: 'flex', flexDirection: 'column', gap: 10 }}>
            <button onClick={() => setPhase(1)} style={primaryBtn(t)}>
              Get started →
            </button>
            <button style={{ ...primaryBtn(t), background: 'transparent', color: t.ink, border: `1px solid ${t.line}` }}>
              I already have an account
            </button>
          </div>
        </div>
      )}

      {phase === 1 && (
        <div style={{ padding: '40px 24px 28px', display: 'flex', flexDirection: 'column', height: '100%' }}>
          <div style={{ fontSize: 13, color: t.muted, fontWeight: 600 }}>Step 1 of 2</div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 30, lineHeight: 1.1,
            fontWeight: 500, marginTop: 8, letterSpacing: -0.6,
          }}>What are you preparing for?</div>
          <div style={{ marginTop: 20, display: 'flex', flexDirection: 'column', gap: 10 }}>
            {goals.map(g => (
              <div key={g.id} onClick={() => setGoal(g.id)} style={{
                padding: '14px 16px', borderRadius: 14,
                background: goal === g.id ? t.ink : t.card,
                color: goal === g.id ? t.paper : t.ink,
                border: `1.5px solid ${goal === g.id ? t.ink : t.line}`,
                cursor: 'pointer', transition: 'all 0.15s',
                display: 'flex', alignItems: 'center', justifyContent: 'space-between',
              }}>
                <div>
                  <div style={{ fontSize: 16, fontWeight: 600 }}>{g.label}</div>
                  <div style={{ fontSize: 13, opacity: 0.7, marginTop: 2 }}>{g.sub}</div>
                </div>
                <div style={{
                  width: 20, height: 20, borderRadius: 10,
                  border: `1.5px solid ${goal === g.id ? t.paper : t.line}`,
                  background: goal === g.id ? t.paper : 'transparent',
                }}/>
              </div>
            ))}
          </div>
          <button onClick={() => setPhase(2)} disabled={!goal}
                  style={{ ...primaryBtn(t), marginTop: 'auto', opacity: goal ? 1 : 0.3 }}>
            Continue →
          </button>
        </div>
      )}

      {phase === 2 && (
        <div style={{
          padding: '40px 28px', display: 'flex', flexDirection: 'column',
          height: '100%', alignItems: 'center', justifyContent: 'center',
          textAlign: 'center', position: 'relative',
        }}>
          <div style={{ position: 'relative', marginTop: -40 }}>
            <div style={{
              position: 'absolute', inset: -30,
              background: `radial-gradient(circle, ${t.primary}33, transparent 70%)`,
              filter: 'blur(20px)',
            }}/>
            <div style={{ position: 'relative', animation: 'coin-float 2.5s ease-in-out infinite' }}>
              <Coin size={120} glow />
            </div>
          </div>
          <div style={{
            marginTop: 32, fontSize: 11, letterSpacing: 2, textTransform: 'uppercase',
            color: t.primary, fontWeight: 700,
          }}>Welcome gift</div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 44, lineHeight: 1,
            fontWeight: 600, marginTop: 10, letterSpacing: -1.2,
            fontVariantNumeric: 'tabular-nums',
          }}>
            +500 coins
          </div>
          <div style={{ marginTop: 14, fontSize: 15, color: t.muted, maxWidth: 280, lineHeight: 1.5 }}>
            Enough for 5 practice quizzes or 1 full mock test — on the house.
          </div>
          <button onClick={onDone} style={{ ...primaryBtn(t), marginTop: 'auto', width: '100%' }}>
            Claim & continue
          </button>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Home / dashboard
// ═══════════════════════════════════════════════════════════════
function Home({ t, coins, streak, onCategory, onNav, onProfile, onLeaderboard, onReferral }) {
  const featured = CATEGORIES.filter(c => c.hot).slice(0, 3);
  const recent = CATEGORIES.slice(4, 8);

  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBar t={t} coins={coins} streak={streak} onProfile={onProfile} />

      {/* Daily challenge hero */}
      <div style={{ padding: '0 20px' }}>
        <div style={{
          position: 'relative', overflow: 'hidden', borderRadius: 20,
          background: `linear-gradient(135deg, ${t.accent} 0%, ${t.primaryDeep} 100%)`,
          padding: '20px 22px',
          color: '#fff',
        }}>
          <svg style={{ position: 'absolute', right: -20, bottom: -20, opacity: 0.15 }} width="160" height="160" viewBox="0 0 100 100">
            <circle cx="50" cy="50" r="45" fill="none" stroke="#fff" strokeWidth="0.5"/>
            <circle cx="50" cy="50" r="30" fill="none" stroke="#fff" strokeWidth="0.5"/>
            <circle cx="50" cy="50" r="15" fill="#fff"/>
          </svg>
          <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', opacity: 0.85, fontWeight: 700 }}>
            Today · 18 April
          </div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 24, lineHeight: 1.1,
            fontWeight: 500, marginTop: 6, letterSpacing: -0.5, maxWidth: 220,
          }}>
            Daily Challenge:<br/>Constitution & Polity
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 14, marginTop: 16, fontSize: 13, opacity: 0.9 }}>
            <span>⏱ 10 min</span>
            <span>·</span>
            <span>15 Qs</span>
            <span>·</span>
            <span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}>
              <Coin size={14}/> 5,000 prize pool
            </span>
          </div>
          <button onClick={() => onCategory('pol', true)} style={{
            marginTop: 16, padding: '10px 18px', borderRadius: 999,
            background: '#fff', color: t.accent, border: 'none',
            fontWeight: 700, fontSize: 14, cursor: 'pointer',
          }}>
            Enter · 50 coins →
          </button>
        </div>
      </div>

      {/* Quick stats strip */}
      <div style={{ padding: '18px 20px 4px', display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
        <StatTile t={t} value="72%" label="Accuracy" trend="+4" />
        <StatTile t={t} value="#142" label="Rank" trend="↑ 38" />
        <StatTile t={t} value="28" label="Quizzes" />
      </div>

      {window.QuickActions && <window.QuickActions t={t} onNav={onNav}/>}

      {/* Featured */}
      <SectionTitle t={t} action="See all 25 →">Recommended for you</SectionTitle>
      <div style={{
        display: 'flex', gap: 12, padding: '0 20px 4px', overflowX: 'auto',
        scrollbarWidth: 'none',
      }}>
        {featured.map(c => (
          <FeatureCard key={c.id} t={t} cat={c} onClick={() => onCategory(c.id)} />
        ))}
      </div>

      {/* Referral strip */}
      <div style={{ padding: '18px 20px 4px' }}>
        <div onClick={onReferral} style={{
          padding: 16, borderRadius: 16, background: t.card,
          border: `1px dashed ${t.primary}`, display: 'flex',
          alignItems: 'center', justifyContent: 'space-between',
          cursor: 'pointer',
        }}>
          <div>
            <div style={{ fontSize: 14, fontWeight: 600 }}>Invite a friend</div>
            <div style={{ fontSize: 12, color: t.muted, marginTop: 2 }}>
              You both get <b style={{ color: t.primary }}>+500 coins</b> on their first quiz
            </div>
          </div>
          <div style={{ display: 'flex' }}>
            {['AS','RM','+'].map((l,i) => (
              <div key={i} style={{
                width: 30, height: 30, borderRadius: 15,
                background: i === 2 ? t.primary : t.soft,
                color: i === 2 ? '#fff' : t.ink,
                border: `2px solid ${t.card}`,
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                fontSize: 11, fontWeight: 700, marginLeft: i === 0 ? 0 : -8,
              }}>{l}</div>
            ))}
          </div>
        </div>
      </div>

      {/* Browse categories */}
      <SectionTitle t={t} action="Filter">Continue preparing</SectionTitle>
      <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {recent.map(c => <CategoryRow key={c.id} t={t} cat={c} onClick={() => onCategory(c.id)} />)}
      </div>

      {/* Leaderboard teaser */}
      <div style={{ padding: '18px 20px 20px' }}>
        <div onClick={onLeaderboard} style={{
          padding: '14px 16px', borderRadius: 16, background: t.ink, color: t.paper,
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
          cursor: 'pointer',
        }}>
          <div>
            <div style={{ fontSize: 11, opacity: 0.7, letterSpacing: 1.5, textTransform: 'uppercase' }}>This week</div>
            <div style={{ fontSize: 16, fontWeight: 600, marginTop: 2 }}>Leaderboard closes in 3d 14h</div>
          </div>
          <div style={{ fontFamily: "'JetBrains Mono', monospace", fontSize: 13, opacity: 0.8 }}>→</div>
        </div>
      </div>

      <div style={{ height: 90 }}/>
      <TabBar t={t} active="home" onNav={onNav}/>
    </div>
  );
}

function StatTile({ t, value, label, trend }) {
  return (
    <div style={{
      background: t.card, borderRadius: 14, padding: '12px 12px',
      border: `1px solid ${t.line}`,
    }}>
      <div style={{
        fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 600,
        color: t.ink, letterSpacing: -0.5, fontVariantNumeric: 'tabular-nums',
      }}>{value}</div>
      <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginTop: 2 }}>
        <div style={{ fontSize: 11, color: t.muted }}>{label}</div>
        {trend && <div style={{ fontSize: 10, color: t.ok, fontWeight: 600 }}>{trend}</div>}
      </div>
    </div>
  );
}

function FeatureCard({ t, cat, onClick }) {
  return (
    <div onClick={onClick} style={{
      flex: '0 0 170px', padding: 14, borderRadius: 18,
      background: t.card, border: `1px solid ${t.line}`,
      cursor: 'pointer', position: 'relative', overflow: 'hidden',
    }}>
      <div style={{
        position: 'absolute', right: -24, top: -24,
        width: 80, height: 80, borderRadius: 40,
        background: `linear-gradient(135deg, ${t.primary}22, ${t.accent}11)`,
      }}/>
      {cat.hot && (
        <div style={{
          position: 'absolute', top: 10, right: 10,
          fontSize: 9, letterSpacing: 1, fontWeight: 700,
          textTransform: 'uppercase', padding: '3px 7px',
          background: t.primary, color: '#fff', borderRadius: 4,
        }}>Hot</div>
      )}
      <div style={{
        width: 42, height: 42, borderRadius: 12,
        background: t.soft, display: 'flex', alignItems: 'center', justifyContent: 'center',
        fontFamily: "'Fraunces', serif", fontSize: 18, fontWeight: 700, color: t.primaryDeep,
        marginBottom: 40, position: 'relative',
      }}>{cat.short[0]}</div>
      <div style={{ fontSize: 14, fontWeight: 600, color: t.ink, lineHeight: 1.2 }}>{cat.name}</div>
      <div style={{ fontSize: 11, color: t.muted, marginTop: 4 }}>{cat.count.toLocaleString('en-IN')} Qs · {cat.diff}</div>
      <div style={{
        marginTop: 10, display: 'flex', alignItems: 'center', gap: 4,
        fontSize: 12, fontWeight: 600, color: t.primary,
      }}>
        <Coin size={14}/> {cat.cost}
      </div>
    </div>
  );
}

function CategoryRow({ t, cat, onClick }) {
  return (
    <div onClick={onClick} style={{
      padding: '12px 14px', borderRadius: 14, background: t.card,
      border: `1px solid ${t.line}`, display: 'flex', alignItems: 'center', gap: 12,
      cursor: 'pointer',
    }}>
      <div style={{
        width: 38, height: 38, borderRadius: 10,
        background: t.soft, display: 'flex', alignItems: 'center', justifyContent: 'center',
        fontFamily: "'Fraunces', serif", fontSize: 15, fontWeight: 700, color: t.primaryDeep,
        flexShrink: 0,
      }}>{cat.short.slice(0,2).toUpperCase()}</div>
      <div style={{ flex: 1, minWidth: 0 }}>
        <div style={{ fontSize: 14, fontWeight: 600, color: t.ink, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
          {cat.name}
        </div>
        <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>
          {cat.gu} · {cat.count.toLocaleString('en-IN')} Qs
        </div>
      </div>
      <div style={{
        display: 'inline-flex', alignItems: 'center', gap: 4,
        padding: '6px 10px', background: t.soft, borderRadius: 999,
        fontSize: 12, fontWeight: 700, color: t.primaryDeep,
      }}>
        <Coin size={13}/> {cat.cost}
      </div>
    </div>
  );
}

function TabBar({ t, active, onNav }) {
  const tabs = [
    { id: 'home', label: 'Home', icon: '◱' },
    { id: 'browse', label: 'Categories', icon: '▦' },
    { id: 'leader', label: 'Compete', icon: '⚑' },
    { id: 'profile', label: 'Profile', icon: '◌' },
  ];
  return (
    <div style={{
      position: 'absolute', left: 12, right: 12, bottom: 12,
      height: 64, background: t.card,
      borderRadius: 24, border: `1px solid ${t.line}`,
      display: 'flex', alignItems: 'center', justifyContent: 'space-around',
      boxShadow: '0 10px 30px rgba(0,0,0,0.1)',
      backdropFilter: 'blur(20px)',
    }}>
      {tabs.map(tab => (
        <div key={tab.id} onClick={() => onNav(tab.id)} style={{
          display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 2,
          cursor: 'pointer', padding: '6px 14px', minWidth: 64,
        }}>
          <div style={{ fontSize: 20, color: active === tab.id ? t.primary : t.muted, lineHeight: 1 }}>{tab.icon}</div>
          <div style={{ fontSize: 10, fontWeight: 600, color: active === tab.id ? t.ink : t.muted }}>{tab.label}</div>
        </div>
      ))}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Browse (all 25 categories)
// ═══════════════════════════════════════════════════════════════
function Browse({ t, onCategory, onNav, coins, streak, onProfile }) {
  const [filter, setFilter] = useState('all');
  const filtered = filter === 'all' ? CATEGORIES
    : filter === 'hot' ? CATEGORIES.filter(c => c.hot)
    : CATEGORIES.filter(c => c.diff === filter);

  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBar t={t} coins={coins} streak={streak} onProfile={onProfile} />
      <div style={{ padding: '4px 20px 0' }}>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 34, fontWeight: 500,
          letterSpacing: -0.8, lineHeight: 1,
        }}>Categories</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 4 }}>
          25 active · 17,342 questions total
        </div>
      </div>
      <div style={{ padding: '14px 20px', display: 'flex', gap: 8, overflowX: 'auto', scrollbarWidth: 'none' }}>
        {[
          ['all','All'],['hot','🔥 Hot'],['Easy','Easy'],['Medium','Medium'],['Hard','Hard'],
        ].map(([id, label]) => (
          <div key={id} onClick={() => setFilter(id)} style={{
            padding: '7px 14px', borderRadius: 999,
            background: filter === id ? t.ink : t.card,
            color: filter === id ? t.paper : t.ink,
            fontSize: 13, fontWeight: 600, cursor: 'pointer',
            border: `1px solid ${filter === id ? t.ink : t.line}`, whiteSpace: 'nowrap',
          }}>{label}</div>
        ))}
      </div>
      <div style={{ padding: '0 20px 100px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {filtered.map(c => <CategoryRow key={c.id} t={t} cat={c} onClick={() => onCategory(c.id)} />)}
      </div>
      <TabBar t={t} active="browse" onNav={onNav}/>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Quiz play
// ═══════════════════════════════════════════════════════════════
function Quiz({ t, categoryId, onFinish, onBack, coins }) {
  const cat = CATEGORIES.find(c => c.id === categoryId) || CATEGORIES[0];
  const [idx, setIdx] = useState(0);
  const [selected, setSelected] = useState(null);
  const [revealed, setRevealed] = useState(false);
  const [answers, setAnswers] = useState([]);
  const [timeLeft, setTimeLeft] = useState(30);
  const [coinPop, setCoinPop] = useState(false);
  const total = SAMPLE_QUIZ.length;
  const q = SAMPLE_QUIZ[idx];

  useEffect(() => {
    if (revealed) return;
    if (timeLeft <= 0) { reveal(null); return; }
    const id = setTimeout(() => setTimeLeft(v => v - 1), 1000);
    return () => clearTimeout(id);
  }, [timeLeft, revealed]);

  useEffect(() => {
    setSelected(null); setRevealed(false); setTimeLeft(30);
  }, [idx]);

  function reveal(choice) {
    setSelected(choice);
    setRevealed(true);
    const correct = choice === q.answer;
    setAnswers(a => [...a, { choice, correct, time: 30 - timeLeft }]);
    if (correct) setTimeout(() => setCoinPop(true), 150);
    setTimeout(() => setCoinPop(false), 1400);
  }

  function next() {
    if (idx + 1 >= total) {
      const correct = answers.filter(a => a.correct).length;
      const score = Math.round((correct / total) * 100);
      const earned = Math.round(correct * 30 + (score >= 80 ? 200 : 0));
      onFinish({ correct, total, score, earned, won: score >= 80, category: cat, answers });
    } else {
      setIdx(i => i + 1);
    }
  }

  const timerPct = (timeLeft / 30) * 100;
  const timerColor = timeLeft > 15 ? t.ok : timeLeft > 7 ? t.primary : t.bad;

  return (
    <div style={{
      height: '100%', background: t.paper, color: t.ink, paddingTop: 54,
      display: 'flex', flexDirection: 'column',
    }}>
      {/* Header */}
      <div style={{ padding: '6px 20px 12px', display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
        <button onClick={onBack} style={{
          width: 36, height: 36, borderRadius: 12,
          background: t.card, border: `1px solid ${t.line}`,
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          cursor: 'pointer', color: t.ink, fontSize: 14,
        }}>←</button>
        <div style={{ textAlign: 'center' }}>
          <div style={{ fontSize: 10, color: t.muted, letterSpacing: 1.5, textTransform: 'uppercase', fontWeight: 600 }}>
            {cat.short} · Practice
          </div>
          <div style={{
            fontSize: 14, fontFamily: "'JetBrains Mono', monospace",
            fontWeight: 700, color: t.ink, marginTop: 2, fontVariantNumeric: 'tabular-nums',
          }}>
            {String(idx+1).padStart(2,'0')} / {String(total).padStart(2,'0')}
          </div>
        </div>
        <CoinPill t={t} amount={coins} />
      </div>

      {/* Progress dots */}
      <div style={{ padding: '0 20px', display: 'flex', gap: 4 }}>
        {Array.from({ length: total }).map((_, i) => {
          const a = answers[i];
          const color = i < idx
            ? (a?.correct ? t.ok : t.bad)
            : i === idx ? t.ink : t.line;
          return (
            <div key={i} style={{
              flex: 1, height: 4, borderRadius: 2, background: color,
              transition: 'background 0.3s',
            }}/>
          );
        })}
      </div>

      {/* Timer ring */}
      <div style={{ padding: '18px 20px 0', display: 'flex', alignItems: 'center', gap: 12 }}>
        <div style={{ position: 'relative', width: 44, height: 44 }}>
          <svg width="44" height="44" viewBox="0 0 44 44" style={{ transform: 'rotate(-90deg)' }}>
            <circle cx="22" cy="22" r="18" fill="none" stroke={t.soft} strokeWidth="3"/>
            <circle cx="22" cy="22" r="18" fill="none" stroke={timerColor} strokeWidth="3"
                    strokeDasharray={`${2 * Math.PI * 18}`}
                    strokeDashoffset={`${2 * Math.PI * 18 * (1 - timerPct/100)}`}
                    style={{ transition: 'stroke-dashoffset 1s linear' }}
                    strokeLinecap="round"/>
          </svg>
          <div style={{
            position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center',
            fontFamily: "'JetBrains Mono', monospace", fontSize: 13, fontWeight: 700, color: timerColor,
            fontVariantNumeric: 'tabular-nums',
          }}>{timeLeft}</div>
        </div>
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 11, color: t.muted, letterSpacing: 1, textTransform: 'uppercase', fontWeight: 600 }}>
            {q.topic}
          </div>
          <div style={{ fontSize: 13, color: t.ink, marginTop: 2 }}>
            {revealed ? (selected === q.answer ? 'Nailed it.' : 'Close — review below.') : '30 seconds to answer'}
          </div>
        </div>
      </div>

      {/* Question */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 22, lineHeight: 1.3,
          fontWeight: 500, color: t.ink, letterSpacing: -0.3,
        }}>{q.q}</div>
        <div style={{
          fontSize: 14, color: t.muted, marginTop: 8, lineHeight: 1.4,
          fontStyle: 'italic',
        }}>{q.gu}</div>
      </div>

      {/* Options */}
      <div style={{ padding: '20px 20px 0', display: 'flex', flexDirection: 'column', gap: 10, flex: 1 }}>
        {q.opts.map((opt, i) => {
          let bg = t.card, border = t.line, textColor = t.ink, weight = 500;
          if (revealed) {
            if (i === q.answer) { bg = t.ok + '18'; border = t.ok; textColor = t.ok; weight = 600; }
            else if (i === selected) { bg = t.bad + '18'; border = t.bad; textColor = t.bad; weight = 600; }
          } else if (selected === i) { border = t.ink; weight = 600; }

          return (
            <div key={i}
                 onClick={() => !revealed && reveal(i)}
                 style={{
                   padding: '14px 16px', borderRadius: 14,
                   background: bg, border: `1.5px solid ${border}`,
                   cursor: revealed ? 'default' : 'pointer',
                   display: 'flex', alignItems: 'center', gap: 12,
                   color: textColor, fontSize: 15, fontWeight: weight,
                   transition: 'all 0.2s',
                 }}>
              <div style={{
                width: 28, height: 28, borderRadius: 8,
                background: revealed && i === q.answer ? t.ok
                          : revealed && i === selected ? t.bad
                          : t.soft,
                color: (revealed && (i === q.answer || i === selected)) ? '#fff' : t.ink,
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                fontWeight: 700, fontSize: 13, fontFamily: "'JetBrains Mono', monospace",
                flexShrink: 0,
              }}>{String.fromCharCode(65 + i)}</div>
              <div style={{ flex: 1 }}>{opt}</div>
              {revealed && i === q.answer && <span style={{ fontSize: 16 }}>✓</span>}
              {revealed && i === selected && i !== q.answer && <span style={{ fontSize: 16 }}>✕</span>}
            </div>
          );
        })}
      </div>

      {/* Explanation */}
      {revealed && (
        <div style={{
          margin: '16px 20px 0', padding: '12px 14px', borderRadius: 12,
          background: t.soft, borderLeft: `3px solid ${t.primary}`,
        }}>
          <div style={{ fontSize: 11, color: t.primary, fontWeight: 700, letterSpacing: 1, textTransform: 'uppercase' }}>
            Why
          </div>
          <div style={{ fontSize: 13, color: t.ink, marginTop: 4, lineHeight: 1.4 }}>{q.why}</div>
        </div>
      )}

      {/* Footer */}
      <div style={{
        padding: '14px 20px 28px', display: 'flex', gap: 10,
      }}>
        {!revealed ? (
          <>
            <button style={{ ...secondaryBtn(t), flex: 1 }}>
              <span style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
                <Coin size={14}/> 50 · Hint
              </span>
            </button>
            <button onClick={() => reveal(null)} style={{ ...secondaryBtn(t), flex: 1 }}>Skip</button>
          </>
        ) : (
          <button onClick={next} style={{ ...primaryBtn(t), flex: 1 }}>
            {idx + 1 >= total ? 'See results →' : 'Next question →'}
          </button>
        )}
      </div>

      {/* Coin pop */}
      {coinPop && (
        <div style={{
          position: 'absolute', top: '40%', left: '50%', transform: 'translate(-50%, -50%)',
          display: 'flex', alignItems: 'center', gap: 8,
          padding: '10px 18px', borderRadius: 999,
          background: t.ink, color: t.paper, fontWeight: 700, fontSize: 18,
          fontFamily: "'JetBrains Mono', monospace", zIndex: 100,
          animation: 'coin-pop 1.4s cubic-bezier(.2,.7,.3,1) forwards',
          pointerEvents: 'none', boxShadow: '0 10px 30px rgba(0,0,0,0.3)',
        }}>
          <Coin size={24} spinning/> +30
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Results
// ═══════════════════════════════════════════════════════════════
function Results({ t, result, onHome, onRetry }) {
  const { correct, total, score, earned, won, category } = result;
  const [bannerDone, setBannerDone] = useState(false);

  useEffect(() => {
    const id = setTimeout(() => setBannerDone(true), 400);
    return () => clearTimeout(id);
  }, []);

  if (won) {
    return (
      <div style={{
        height: '100%', background: `linear-gradient(180deg, ${t.ink} 0%, ${t.primaryDeep} 100%)`,
        color: t.paper, paddingTop: 60, position: 'relative', overflow: 'hidden',
        display: 'flex', flexDirection: 'column',
      }}>
        <svg style={{ position: 'absolute', inset: 0, width: '100%', height: '100%', opacity: 0.08 }}>
          <defs>
            <pattern id="dots" width="20" height="20" patternUnits="userSpaceOnUse">
              <circle cx="10" cy="10" r="1" fill="#fff"/>
            </pattern>
          </defs>
          <rect width="100%" height="100%" fill="url(#dots)"/>
        </svg>

        <div style={{ textAlign: 'center', padding: '20px 28px' }}>
          <div style={{
            fontSize: 11, letterSpacing: 3, textTransform: 'uppercase',
            fontWeight: 700, opacity: 0.7,
          }}>Tournament Win</div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 56, lineHeight: 1,
            fontWeight: 500, marginTop: 10, letterSpacing: -2,
            fontStyle: 'italic',
          }}>
            शाबाश!
          </div>
          <div style={{ fontSize: 14, opacity: 0.8, marginTop: 6 }}>
            You scored top of the pack in {category.name}
          </div>
        </div>

        <div style={{
          position: 'relative', display: 'flex', alignItems: 'center',
          justifyContent: 'center', margin: '40px 0 20px',
        }}>
          <CoinBurst count={12}/>
          <div style={{ position: 'relative', animation: 'coin-float 3s ease-in-out infinite' }}>
            <Coin size={140} glow/>
          </div>
        </div>

        <div style={{ textAlign: 'center', padding: '20px 28px' }}>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 74, lineHeight: 1,
            fontWeight: 600, letterSpacing: -3,
            fontVariantNumeric: 'tabular-nums',
            background: `linear-gradient(180deg, #FFE8A8, #F4C13A)`,
            WebkitBackgroundClip: 'text', WebkitTextFillColor: 'transparent',
          }}>
            +5,000
          </div>
          <div style={{
            fontSize: 13, letterSpacing: 2, textTransform: 'uppercase',
            fontWeight: 700, marginTop: 4, opacity: 0.8,
          }}>Coins added to balance</div>

          <div style={{
            marginTop: 28, padding: 14, borderRadius: 16,
            background: 'rgba(255,255,255,0.08)', backdropFilter: 'blur(10px)',
            display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 12,
          }}>
            <ResStat label="Score" value={`${score}%`} t={t} dark/>
            <ResStat label="Correct" value={`${correct}/${total}`} t={t} dark/>
            <ResStat label="Rank" value="#1" t={t} dark/>
          </div>
        </div>

        <div style={{ marginTop: 'auto', padding: '0 20px 40px', display: 'flex', gap: 10 }}>
          <button onClick={onHome} style={{ ...secondaryBtn(t), flex: 1, background: 'rgba(255,255,255,0.1)', color: t.paper, borderColor: 'rgba(255,255,255,0.2)' }}>
            Home
          </button>
          <button onClick={onRetry} style={{ ...primaryBtn(t), flex: 1, background: t.paper, color: t.ink }}>
            Play again →
          </button>
        </div>
      </div>
    );
  }

  // Regular results
  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 60, display: 'flex', flexDirection: 'column' }}>
      <div style={{ padding: '20px 24px' }}>
        <div style={{
          fontSize: 11, letterSpacing: 2, textTransform: 'uppercase',
          color: t.muted, fontWeight: 700,
        }}>{category.name} · Results</div>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 38, lineHeight: 1,
          fontWeight: 500, marginTop: 12, letterSpacing: -1,
        }}>
          {score >= 60 ? 'Solid run.' : score >= 40 ? 'Good effort.' : 'Keep going.'}
        </div>
        <div style={{ fontSize: 14, color: t.muted, marginTop: 6 }}>
          {score >= 60 ? 'Score 80%+ in a paid mock to win 5,000 coins.' : 'Review the misses below — most aspirants fix these on the 2nd pass.'}
        </div>
      </div>

      {/* Score arc */}
      <div style={{
        margin: '0 24px', padding: 20, borderRadius: 20,
        background: t.card, border: `1px solid ${t.line}`,
        display: 'flex', alignItems: 'center', gap: 20,
      }}>
        <div style={{ position: 'relative', width: 100, height: 100 }}>
          <svg width="100" height="100" viewBox="0 0 100 100" style={{ transform: 'rotate(-90deg)' }}>
            <circle cx="50" cy="50" r="42" fill="none" stroke={t.soft} strokeWidth="8"/>
            <circle cx="50" cy="50" r="42" fill="none"
                    stroke={score >= 60 ? t.ok : score >= 40 ? t.primary : t.bad}
                    strokeWidth="8" strokeLinecap="round"
                    strokeDasharray={`${2 * Math.PI * 42}`}
                    strokeDashoffset={`${2 * Math.PI * 42 * (1 - score/100)}`}
                    style={{ transition: 'stroke-dashoffset 1.5s ease' }}/>
          </svg>
          <div style={{
            position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column',
            alignItems: 'center', justifyContent: 'center',
          }}>
            <div style={{
              fontFamily: "'Fraunces', serif", fontSize: 30, fontWeight: 600,
              letterSpacing: -1, fontVariantNumeric: 'tabular-nums', lineHeight: 1,
            }}>{score}</div>
            <div style={{ fontSize: 10, color: t.muted, letterSpacing: 1 }}>SCORE</div>
          </div>
        </div>
        <div style={{ flex: 1 }}>
          <ResStat label="Correct" value={`${correct} of ${total}`} t={t}/>
          <div style={{ height: 1, background: t.line, margin: '10px 0' }}/>
          <ResStat label="Avg. time" value="18s" t={t}/>
          <div style={{ height: 1, background: t.line, margin: '10px 0' }}/>
          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
            <div style={{ fontSize: 12, color: t.muted }}>Earned</div>
            <div style={{
              display: 'inline-flex', alignItems: 'center', gap: 6,
              fontFamily: "'JetBrains Mono', monospace", fontWeight: 700,
              color: t.primary, fontSize: 16,
            }}>
              <Coin size={18}/> +{earned}
            </div>
          </div>
        </div>
      </div>

      {/* Topic breakdown */}
      <div style={{ padding: '20px 24px 0' }}>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 18, fontWeight: 600, marginBottom: 10,
        }}>By topic</div>
        {[
          { topic: 'History', pct: 80, n: 4 },
          { topic: 'Geography', pct: 67, n: 3 },
          { topic: 'Polity', pct: 50, n: 2 },
        ].map((row, i) => (
          <div key={i} style={{ marginBottom: 10 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 12, marginBottom: 4 }}>
              <span style={{ color: t.ink, fontWeight: 600 }}>{row.topic}</span>
              <span style={{ color: t.muted, fontFamily: "'JetBrains Mono', monospace" }}>{row.pct}% · {row.n}Q</span>
            </div>
            <div style={{ height: 6, background: t.soft, borderRadius: 3, overflow: 'hidden' }}>
              <div style={{
                height: '100%', width: `${row.pct}%`,
                background: row.pct >= 70 ? t.ok : row.pct >= 50 ? t.primary : t.bad,
                borderRadius: 3,
              }}/>
            </div>
          </div>
        ))}
      </div>

      <div style={{ marginTop: 'auto', padding: '20px 20px 30px', display: 'flex', gap: 10 }}>
        <button onClick={onHome} style={{ ...secondaryBtn(t), flex: 1 }}>Home</button>
        <button onClick={onRetry} style={{ ...primaryBtn(t), flex: 1 }}>Review & retry →</button>
      </div>
    </div>
  );
}

function ResStat({ label, value, t, dark }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
      <div style={{ fontSize: 12, color: dark ? 'rgba(255,255,255,0.7)' : t.muted }}>{label}</div>
      <div style={{
        fontFamily: "'Fraunces', serif", fontSize: 17, fontWeight: 600,
        fontVariantNumeric: 'tabular-nums', color: dark ? '#fff' : t.ink,
      }}>{value}</div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Leaderboard
// ═══════════════════════════════════════════════════════════════
function Leaderboard({ t, onNav, coins, streak, onProfile }) {
  const rows = [
    { name: 'Priyank V.', city: 'Surat',     score: 4820, rank: 1, delta: '+12' },
    { name: 'Kaushal M.', city: 'Ahmedabad', score: 4790, rank: 2, delta: '+5' },
    { name: 'Dhruvi P.',  city: 'Rajkot',    score: 4715, rank: 3, delta: '−1' },
    { name: 'Harsh S.',   city: 'Vadodara',  score: 4602, rank: 4, delta: '+2' },
    { name: 'Mira J.',    city: 'Bhavnagar', score: 4588, rank: 5 },
    { name: 'Yash T.',    city: 'Gandhinagar',score: 4570, rank: 6 },
    { name: 'You',        city: 'Ahmedabad', score: 4012, rank: 142, me: true, delta: '↑ 38' },
  ];
  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBar t={t} coins={coins} streak={streak} onProfile={onProfile} />
      <div style={{ padding: '4px 20px 0' }}>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 34, fontWeight: 500,
          letterSpacing: -0.8, lineHeight: 1,
        }}>Compete</div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 4 }}>
          Weekly leaderboard · Top 3 win 5,000 coins each · Closes Sun 21:00
        </div>
      </div>

      {/* Podium */}
      <div style={{
        margin: '20px 20px 0', padding: '24px 16px 16px',
        borderRadius: 20, background: t.ink, color: t.paper,
        display: 'flex', alignItems: 'flex-end', gap: 8, position: 'relative', overflow: 'hidden',
      }}>
        <svg style={{ position: 'absolute', inset: 0, opacity: 0.05 }} width="100%" height="100%">
          <pattern id="lb-dots" width="12" height="12" patternUnits="userSpaceOnUse">
            <circle cx="6" cy="6" r="1" fill="#fff"/>
          </pattern>
          <rect width="100%" height="100%" fill="url(#lb-dots)"/>
        </svg>
        {[rows[1], rows[0], rows[2]].map((r, i) => {
          const heights = [64, 88, 52];
          const colors = ['#C0C0C0', t.gold, '#CD7F32'];
          return (
            <div key={i} style={{ flex: 1, textAlign: 'center', position: 'relative', zIndex: 1 }}>
              <div style={{
                width: 48, height: 48, borderRadius: 24, margin: '0 auto',
                background: colors[i], color: t.ink,
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                fontFamily: "'Fraunces', serif", fontWeight: 700, fontSize: 18,
                marginBottom: 8, border: `2px solid ${t.paper}`,
              }}>{r.name.split(' ').map(s=>s[0]).join('')}</div>
              <div style={{ fontSize: 12, fontWeight: 600, marginBottom: 2 }}>{r.name}</div>
              <div style={{ fontSize: 10, opacity: 0.6, marginBottom: 6 }}>{r.city}</div>
              <div style={{
                height: heights[i], borderRadius: '12px 12px 0 0',
                background: colors[i], color: t.ink,
                display: 'flex', flexDirection: 'column',
                alignItems: 'center', justifyContent: 'center',
              }}>
                <div style={{ fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 700 }}>
                  {r.rank}
                </div>
                <div style={{
                  fontFamily: "'JetBrains Mono', monospace", fontSize: 11, fontWeight: 600,
                }}>{r.score}</div>
              </div>
            </div>
          );
        })}
      </div>

      {/* Table */}
      <div style={{ padding: '16px 20px 100px' }}>
        <div style={{
          display: 'flex', fontSize: 10, letterSpacing: 1, textTransform: 'uppercase',
          color: t.muted, fontWeight: 700, padding: '8px 12px',
        }}>
          <div style={{ width: 30 }}>#</div>
          <div style={{ flex: 1 }}>Aspirant</div>
          <div style={{ width: 60, textAlign: 'right' }}>Score</div>
          <div style={{ width: 44, textAlign: 'right' }}>Δ</div>
        </div>
        {rows.slice(3).map((r, i) => (
          <div key={i} style={{
            display: 'flex', alignItems: 'center',
            padding: '12px', borderRadius: 12,
            background: r.me ? t.primary : 'transparent',
            color: r.me ? '#fff' : t.ink,
            fontSize: 14, fontWeight: 500,
            borderBottom: r.me ? 'none' : `1px solid ${t.line}`,
            marginTop: r.me ? 8 : 0,
          }}>
            <div style={{ width: 30, fontFamily: "'JetBrains Mono', monospace", fontWeight: 700, opacity: r.me ? 1 : 0.6 }}>
              {r.rank}
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ fontWeight: 600 }}>{r.name}</div>
              <div style={{ fontSize: 11, opacity: 0.7 }}>{r.city}</div>
            </div>
            <div style={{ width: 60, textAlign: 'right', fontFamily: "'JetBrains Mono', monospace", fontWeight: 700 }}>
              {r.score}
            </div>
            <div style={{
              width: 44, textAlign: 'right', fontSize: 11, fontWeight: 600,
              color: r.me ? '#fff' : r.delta?.startsWith('+') || r.delta?.startsWith('↑') ? t.ok : t.bad,
              opacity: r.delta ? 1 : 0,
            }}>
              {r.delta || '—'}
            </div>
          </div>
        ))}
      </div>
      <TabBar t={t} active="leader" onNav={onNav}/>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Screen: Profile + coin history
// ═══════════════════════════════════════════════════════════════
function Profile({ t, onNav, coins, streak, onProfile, onReferral }) {
  const history = [
    { k: 'signup',   label: 'Signup bonus',            delta: '+500',  date: '2d ago' },
    { k: 'daily',    label: 'Daily login streak · D7', delta: '+100',  date: '1d ago' },
    { k: 'quiz',     label: 'Practice · Polity',       delta: '−40',   date: '1d ago' },
    { k: 'reward',   label: 'Quiz reward (88%)',       delta: '+80',   date: '1d ago' },
    { k: 'ref',      label: 'Referral · Darshan',      delta: '+500',  date: '3h ago' },
    { k: 'mock',     label: 'GPSC Mock Test',          delta: '−100',  date: '2h ago' },
    { k: 'win',      label: 'Daily Challenge · Top 3', delta: '+5,000',date: '14m ago', big: true },
  ];
  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBar t={t} coins={coins} streak={streak} onProfile={onProfile}/>

      {/* Coin vault header */}
      <div style={{
        margin: '4px 20px 0', padding: '22px 20px',
        borderRadius: 24, position: 'relative', overflow: 'hidden',
        background: `linear-gradient(135deg, ${t.primary}, ${t.primaryDeep})`,
        color: '#fff',
      }}>
        <svg style={{ position: 'absolute', right: -30, top: -30, opacity: 0.15 }} width="200" height="200" viewBox="0 0 100 100">
          <circle cx="50" cy="50" r="40" fill="none" stroke="#fff" strokeWidth="0.4" strokeDasharray="2 2"/>
        </svg>
        <div style={{ position: 'relative', zIndex: 1 }}>
          <div style={{ fontSize: 11, letterSpacing: 2, textTransform: 'uppercase', opacity: 0.8, fontWeight: 700 }}>
            Coin Balance
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 12, marginTop: 6 }}>
            <Coin size={42}/>
            <div style={{
              fontFamily: "'Fraunces', serif", fontSize: 48, fontWeight: 600,
              letterSpacing: -1.5, lineHeight: 1, fontVariantNumeric: 'tabular-nums',
            }}>
              {coins.toLocaleString('en-IN')}
            </div>
          </div>
          <div style={{ display: 'flex', gap: 8, marginTop: 14 }}>
            <button onClick={onReferral} style={{
              padding: '9px 14px', borderRadius: 999, border: '1px solid rgba(255,255,255,0.4)',
              background: 'rgba(255,255,255,0.15)', color: '#fff', fontSize: 13,
              fontWeight: 600, cursor: 'pointer',
            }}>Earn more</button>
            <button style={{
              padding: '9px 14px', borderRadius: 999, border: 'none',
              background: '#fff', color: t.primaryDeep, fontSize: 13,
              fontWeight: 700, cursor: 'pointer',
            }}>Buy coin pack →</button>
          </div>
        </div>
      </div>

      {/* History */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 20, fontWeight: 600, marginBottom: 4,
        }}>Recent activity</div>
      </div>
      <div style={{
        margin: '8px 20px', background: t.card, border: `1px solid ${t.line}`,
        borderRadius: 18, overflow: 'hidden',
      }}>
        {history.map((h, i) => {
          const positive = h.delta.startsWith('+');
          return (
            <div key={i} style={{
              display: 'flex', alignItems: 'center', gap: 12,
              padding: '12px 14px',
              borderBottom: i === history.length - 1 ? 'none' : `1px solid ${t.line}`,
              background: h.big ? t.soft : 'transparent',
            }}>
              <div style={{
                width: 34, height: 34, borderRadius: 10,
                background: positive ? t.ok + '18' : t.bad + '18',
                color: positive ? t.ok : t.bad,
                display: 'flex', alignItems: 'center', justifyContent: 'center',
                fontWeight: 700, fontFamily: "'JetBrains Mono', monospace", fontSize: 15,
              }}>{positive ? '+' : '−'}</div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 14, fontWeight: 600, color: t.ink }}>{h.label}</div>
                <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>{h.date}</div>
              </div>
              <div style={{
                fontFamily: "'JetBrains Mono', monospace", fontWeight: 700,
                color: positive ? t.ok : t.bad, fontSize: h.big ? 18 : 15,
              }}>{h.delta}</div>
            </div>
          );
        })}
      </div>
      <div style={{ height: 100 }}/>
      <TabBar t={t} active="profile" onNav={onNav}/>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Referral bottom sheet
// ═══════════════════════════════════════════════════════════════
function ReferralSheet({ t, onClose }) {
  const [copied, setCopied] = useState(false);
  function copy() {
    navigator.clipboard?.writeText('AAKASH500').catch(()=>{});
    setCopied(true);
    setTimeout(() => setCopied(false), 1500);
  }
  return (
    <div style={{
      position: 'absolute', inset: 0, zIndex: 100,
      background: 'rgba(0,0,0,0.4)', backdropFilter: 'blur(4px)',
      display: 'flex', alignItems: 'flex-end',
      animation: 'fadeIn 0.2s ease',
    }} onClick={onClose}>
      <div onClick={e => e.stopPropagation()} style={{
        width: '100%', background: t.paper, color: t.ink,
        borderRadius: '28px 28px 0 0', padding: '12px 20px 36px',
        animation: 'slideUp 0.3s cubic-bezier(.2,.7,.3,1)',
      }}>
        <div style={{ width: 40, height: 4, background: t.line, borderRadius: 2, margin: '0 auto 20px' }}/>

        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 28, fontWeight: 500, letterSpacing: -0.5,
        }}>Bring a friend.<br/>
        <span style={{ color: t.primary, fontStyle: 'italic' }}>Both win 500.</span></div>
        <div style={{ fontSize: 13, color: t.muted, marginTop: 8, lineHeight: 1.5 }}>
          They sign up and complete one quiz. 500 coins land in both your accounts — instantly.
        </div>

        <div onClick={copy} style={{
          marginTop: 20, padding: '18px 20px', borderRadius: 16,
          border: `1.5px dashed ${t.primary}`, background: t.card,
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
          cursor: 'pointer',
        }}>
          <div>
            <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }}>
              Your code
            </div>
            <div style={{
              fontFamily: "'JetBrains Mono', monospace", fontSize: 26, fontWeight: 700,
              color: t.primaryDeep, marginTop: 4, letterSpacing: 2,
            }}>AAKASH500</div>
          </div>
          <div style={{
            padding: '8px 14px', borderRadius: 10, background: t.primary, color: '#fff',
            fontSize: 13, fontWeight: 700,
          }}>{copied ? 'Copied ✓' : 'Copy'}</div>
        </div>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 10, marginTop: 14 }}>
          <button style={{ ...secondaryBtn(t), background: '#25D366', color: '#fff', borderColor: 'transparent' }}>
            Share via WhatsApp
          </button>
          <button style={{ ...secondaryBtn(t) }}>More options</button>
        </div>

        <div style={{
          marginTop: 20, padding: 14, background: t.soft, borderRadius: 14,
          display: 'flex', alignItems: 'center', gap: 12,
        }}>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 34, fontWeight: 600, color: t.primary,
            fontVariantNumeric: 'tabular-nums', letterSpacing: -1,
          }}>04 / 10</div>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 13, fontWeight: 600 }}>Referrals this month</div>
            <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>Max 10 to prevent abuse. Resets on 1st.</div>
          </div>
        </div>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Button styles
// ═══════════════════════════════════════════════════════════════
function primaryBtn(t) {
  return {
    padding: '14px 22px', borderRadius: 14, border: 'none',
    background: t.ink, color: t.paper,
    fontFamily: 'inherit', fontSize: 15, fontWeight: 600,
    cursor: 'pointer', letterSpacing: -0.2,
    boxShadow: `0 4px 12px ${t.ink}22`,
  };
}
function secondaryBtn(t) {
  return {
    padding: '14px 18px', borderRadius: 14, background: t.card,
    border: `1px solid ${t.line}`, color: t.ink,
    fontFamily: 'inherit', fontSize: 14, fontWeight: 600, cursor: 'pointer',
  };
}

Object.assign(window, {
  TOKENS, Onboarding, Home, Browse, Quiz, Results, Leaderboard, Profile, ReferralSheet,
  TopBar_ext: TopBar, TabBar_ext: TabBar,
});
