// features.jsx — Mock test, Shop, Streak, Notes, 1v1 Challenge.
// Uses window.Coin, TOKENS, TabBar, TopBar etc from screens.jsx

const { useState: useStateF, useEffect: useEffectF, useMemo: useMemoF, useRef: useRefF } = React;

// ═══════════════════════════════════════════════════════════════
// MOCK TEST — full-length exam
// ═══════════════════════════════════════════════════════════════
function MockTest({ t, onBack, onSubmit }) {
  const TOTAL = 100;
  const DURATION = 120 * 60; // seconds
  const [idx, setIdx] = useStateF(0);
  const [answers, setAnswers] = useStateF({});       // {idx: choice}
  const [marked, setMarked] = useStateF({});         // {idx: true}
  const [visited, setVisited] = useStateF({0:true});
  const [paletteOpen, setPaletteOpen] = useStateF(false);
  const [confirmSubmit, setConfirmSubmit] = useStateF(false);
  const [timeLeft, setTimeLeft] = useStateF(DURATION);

  useEffectF(() => {
    if (timeLeft <= 0) return;
    const id = setTimeout(() => setTimeLeft(v => v - 1), 1000);
    return () => clearTimeout(id);
  }, [timeLeft]);

  function go(i) {
    setIdx(i);
    setVisited(v => ({ ...v, [i]: true }));
    setPaletteOpen(false);
  }
  function answer(c) { setAnswers(a => ({ ...a, [idx]: c })); }
  function toggleMark() { setMarked(m => ({ ...m, [idx]: !m[idx] })); }

  const mm = String(Math.floor(timeLeft/60)).padStart(2,'0');
  const ss = String(timeLeft%60).padStart(2,'0');
  const hh = String(Math.floor(timeLeft/3600)).padStart(2,'0');
  const mmRem = String(Math.floor((timeLeft%3600)/60)).padStart(2,'0');

  const stats = useMemoF(() => {
    const ans = Object.keys(answers).length;
    const mk = Object.keys(marked).length;
    return { answered: ans, marked: mk, unanswered: TOTAL - ans, notVisited: TOTAL - Object.keys(visited).length };
  }, [answers, marked, visited]);

  // Mock question (varies by index for demo)
  const QUESTIONS = [
    { q: 'The Sabarmati river originates from which mountain range?', opts: ['Aravalli', 'Vindhya', 'Satpura', 'Western Ghats'], answer: 0, section: 'Geography' },
    { q: 'Who founded the city of Ahmedabad in 1411 CE?', opts: ['Mahmud Begada', 'Ahmad Shah I', 'Akbar', 'Karan Vaghela'], answer: 1, section: 'History' },
    { q: 'The 73rd Amendment Act deals with:', opts: ['Panchayati Raj', 'Municipalities', 'GST', 'Right to Education'], answer: 0, section: 'Polity' },
    { q: 'Which of the following ports is in Gujarat?', opts: ['Paradip', 'Kandla', 'Tuticorin', 'Vizag'], answer: 1, section: 'Geography' },
    { q: '"Kankaria Lake" is located in:', opts: ['Surat', 'Vadodara', 'Ahmedabad', 'Rajkot'], answer: 2, section: 'Gujarat GK' },
  ];
  const cur = QUESTIONS[idx % QUESTIONS.length];

  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 54, display: 'flex', flexDirection: 'column' }}>
      {/* Header */}
      <div style={{ padding: '6px 16px 10px', display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: 8 }}>
        <button onClick={onBack} style={iconBtnStyle(t)}>←</button>
        <div style={{ flex: 1, textAlign: 'center' }}>
          <div style={{ fontSize: 9, color: t.muted, letterSpacing: 2, textTransform: 'uppercase', fontWeight: 700 }}>
            GPSC Mock Test · Paper I
          </div>
          <div style={{
            display: 'inline-flex', alignItems: 'center', gap: 6, marginTop: 2,
            padding: '3px 10px', background: timeLeft < 600 ? t.bad : t.ink, color: '#fff',
            borderRadius: 999, fontFamily: "'JetBrains Mono', monospace",
            fontSize: 13, fontWeight: 700, fontVariantNumeric: 'tabular-nums',
          }}>
            ⏱ {hh}:{mmRem}:{ss}
          </div>
        </div>
        <button onClick={() => setPaletteOpen(true)} style={iconBtnStyle(t)}>▦</button>
      </div>

      {/* Section bar */}
      <div style={{ padding: '0 16px', display: 'flex', gap: 6 }}>
        {['General Studies','Aptitude','Gujarati'].map((s,i) => (
          <div key={s} style={{
            padding: '6px 10px', borderRadius: 8,
            background: i === 0 ? t.ink : t.card, color: i === 0 ? t.paper : t.muted,
            border: `1px solid ${t.line}`, fontSize: 11, fontWeight: 600,
          }}>{s} {i === 0 ? '· Q ' + (idx+1) : ''}</div>
        ))}
      </div>

      {/* Question */}
      <div style={{ padding: '18px 20px 0', flex: 1, overflowY: 'auto' }}>
        <div style={{ display: 'flex', alignItems: 'baseline', gap: 10, marginBottom: 10 }}>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 32, fontWeight: 600,
            color: t.primary, lineHeight: 1, letterSpacing: -1, fontVariantNumeric: 'tabular-nums',
          }}>Q{String(idx+1).padStart(2,'0')}</div>
          <div style={{ fontSize: 10, color: t.muted, letterSpacing: 1, textTransform: 'uppercase', fontWeight: 700 }}>
            {cur.section} · +2 / −0.66
          </div>
        </div>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 19, lineHeight: 1.35,
          fontWeight: 500, letterSpacing: -0.2,
        }}>{cur.q}</div>

        <div style={{ marginTop: 16, display: 'flex', flexDirection: 'column', gap: 8 }}>
          {cur.opts.map((opt, i) => {
            const sel = answers[idx] === i;
            return (
              <div key={i} onClick={() => answer(i)} style={{
                padding: '12px 14px', borderRadius: 12,
                background: sel ? t.ink : t.card, color: sel ? t.paper : t.ink,
                border: `1.5px solid ${sel ? t.ink : t.line}`,
                display: 'flex', alignItems: 'center', gap: 12, cursor: 'pointer',
                fontSize: 14, fontWeight: sel ? 600 : 500,
              }}>
                <div style={{
                  width: 24, height: 24, borderRadius: 12,
                  border: `1.5px solid ${sel ? t.paper : t.line}`,
                  background: sel ? t.paper : 'transparent',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontSize: 10, fontFamily: "'JetBrains Mono', monospace", fontWeight: 700,
                  color: sel ? t.ink : t.muted, flexShrink: 0,
                }}>{String.fromCharCode(65+i)}</div>
                <div style={{ flex: 1 }}>{opt}</div>
              </div>
            );
          })}
        </div>

        <div style={{
          marginTop: 14, padding: '10px 14px', borderRadius: 12,
          background: marked[idx] ? t.primary + '22' : t.soft,
          border: `1px solid ${marked[idx] ? t.primary : t.line}`,
          display: 'flex', alignItems: 'center', gap: 10, cursor: 'pointer',
        }} onClick={toggleMark}>
          <div style={{
            width: 18, height: 18, borderRadius: 4,
            border: `1.5px solid ${marked[idx] ? t.primary : t.muted}`,
            background: marked[idx] ? t.primary : 'transparent',
            display: 'flex', alignItems: 'center', justifyContent: 'center',
            color: '#fff', fontSize: 12, fontWeight: 700,
          }}>{marked[idx] ? '✓' : ''}</div>
          <div style={{ fontSize: 13, fontWeight: 600, color: t.ink }}>Mark for review</div>
        </div>
      </div>

      {/* Bottom nav */}
      <div style={{
        padding: '12px 16px 20px', display: 'flex', gap: 8, alignItems: 'center',
        borderTop: `1px solid ${t.line}`, background: t.card,
      }}>
        <button onClick={() => go(Math.max(0, idx-1))} style={{ ...iconBtnStyle(t), width: 44, height: 44 }}>‹</button>
        <button onClick={() => setConfirmSubmit(true)} style={{
          ...primaryBtnF(t), flex: 1, padding: '12px',
          background: t.bad, color: '#fff',
        }}>Submit test</button>
        <button onClick={() => go(Math.min(TOTAL-1, idx+1))} style={{
          ...primaryBtnF(t), flex: 1, padding: '12px',
        }}>Save & Next ›</button>
      </div>

      {/* Question palette overlay */}
      {paletteOpen && (
        <div style={{
          position: 'absolute', inset: 0, zIndex: 100,
          background: 'rgba(0,0,0,0.5)', backdropFilter: 'blur(4px)',
          display: 'flex', alignItems: 'flex-end',
        }} onClick={() => setPaletteOpen(false)}>
          <div onClick={e => e.stopPropagation()} style={{
            width: '100%', background: t.paper, color: t.ink,
            borderRadius: '24px 24px 0 0', padding: '12px 20px 28px',
            maxHeight: '70%', overflowY: 'auto',
          }}>
            <div style={{ width: 40, height: 4, background: t.line, borderRadius: 2, margin: '0 auto 16px' }}/>
            <div style={{ fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 600, marginBottom: 4 }}>
              Question Palette
            </div>
            <div style={{ fontSize: 12, color: t.muted, marginBottom: 14 }}>
              {stats.answered} answered · {stats.marked} marked · {stats.notVisited} not visited
            </div>
            <div style={{
              display: 'grid', gridTemplateColumns: 'repeat(8, 1fr)', gap: 6,
            }}>
              {Array.from({length: TOTAL}).map((_,i) => {
                const ans = answers[i] !== undefined, mk = marked[i], vis = visited[i];
                let bg = t.card, color = t.muted, border = t.line;
                if (!vis) { bg = t.card; color = t.muted; }
                else if (mk && ans) { bg = t.accent; color = '#fff'; border = t.accent; }
                else if (mk) { bg = t.primary; color = '#fff'; border = t.primary; }
                else if (ans) { bg = t.ok; color = '#fff'; border = t.ok; }
                else { bg = t.bad + '22'; color = t.bad; border = t.bad; }
                return (
                  <div key={i} onClick={() => go(i)} style={{
                    aspectRatio: '1', borderRadius: 8, background: bg, color, border: `1px solid ${border}`,
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                    fontFamily: "'JetBrains Mono', monospace", fontSize: 11, fontWeight: 700,
                    cursor: 'pointer', position: 'relative',
                    outline: i === idx ? `2px solid ${t.ink}` : 'none', outlineOffset: 1,
                  }}>{i+1}</div>
                );
              })}
            </div>
            <div style={{ marginTop: 16, display: 'grid', gridTemplateColumns: '1fr 1fr', gap: 8, fontSize: 11 }}>
              {[
                ['Answered', t.ok], ['Marked + Answered', t.accent],
                ['Marked', t.primary], ['Not answered', t.bad],
              ].map(([l,c]) => (
                <div key={l} style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                  <div style={{ width: 14, height: 14, borderRadius: 4, background: c }}/>
                  <span style={{ color: t.muted }}>{l}</span>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* Submit confirmation */}
      {confirmSubmit && (
        <div style={{
          position: 'absolute', inset: 0, zIndex: 110,
          background: 'rgba(0,0,0,0.5)', display: 'flex', alignItems: 'center', justifyContent: 'center',
          padding: 24,
        }}>
          <div style={{
            background: t.paper, color: t.ink, borderRadius: 20, padding: 24, width: '100%',
          }}>
            <div style={{ fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 600, letterSpacing: -0.3 }}>
              Submit this paper?
            </div>
            <div style={{ fontSize: 13, color: t.muted, marginTop: 6, lineHeight: 1.5 }}>
              You have <b style={{color: t.ink}}>{stats.unanswered}</b> unanswered and <b style={{color: t.ink}}>{stats.marked}</b> marked for review.
              You can't change answers after submitting.
            </div>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4,1fr)', gap: 8, marginTop: 16 }}>
              {[['Done', stats.answered, t.ok],['Unans', stats.unanswered, t.bad],
                ['Marked', stats.marked, t.primary],['Total', TOTAL, t.ink]].map(([l,v,c]) => (
                <div key={l} style={{
                  padding: 10, borderRadius: 12, background: c + '15', textAlign: 'center',
                }}>
                  <div style={{ fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 700, color: c, fontVariantNumeric: 'tabular-nums' }}>{v}</div>
                  <div style={{ fontSize: 10, color: t.muted, fontWeight: 600 }}>{l}</div>
                </div>
              ))}
            </div>
            <div style={{ display: 'flex', gap: 10, marginTop: 18 }}>
              <button onClick={() => setConfirmSubmit(false)} style={{ ...secondaryBtnF(t), flex: 1 }}>Resume</button>
              <button onClick={onSubmit} style={{ ...primaryBtnF(t), flex: 1, background: t.bad, color: '#fff' }}>Submit →</button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// COIN SHOP
// ═══════════════════════════════════════════════════════════════
function CoinShop({ t, coins, onBack, onPurchase, onNav, streak, onProfile }) {
  const packs = [
    { id: 'p1', coins: 500,    inr: 49,   usd: 0.59 },
    { id: 'p2', coins: 1200,   inr: 99,   usd: 1.19, badge: 'Popular', bonus: '+20%' },
    { id: 'p3', coins: 3000,   inr: 199,  usd: 2.39, bonus: '+50%' },
    { id: 'p4', coins: 8000,   inr: 449,  usd: 5.39, badge: 'Best value', bonus: '+78%' },
    { id: 'p5', coins: 20000,  inr: 999,  usd: 11.99, bonus: '×2' },
  ];
  const passes = [
    { id: 'pro',     title: 'Aspirant Pro',         sub: 'Ad-free · unlimited mocks · all 25 categories', price: '₹199 / mo', tag: 'Try free for 7d' },
    { id: 'lifetime',title: 'Pro Lifetime',         sub: 'One payment. Forever access.',                  price: '₹2,499',    tag: '−40% till May 31' },
  ];
  const bundles = [
    { id: 'hint5',  title: '5 Hints',   inr: 49,  desc: '50/50 + Eliminate' },
    { id: 'hint15', title: '15 Hints',  inr: 119, desc: 'Save ₹26' },
    { id: 'streak',title: 'Streak Freeze', inr: 79, desc: 'Protect 1 day of streak'},
  ];

  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBarF t={t} coins={coins} streak={streak} onProfile={onProfile} onBack={onBack}/>

      <div style={{ padding: '4px 20px 0' }}>
        <div style={{ fontSize: 11, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }}>
          Coin store
        </div>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 32, fontWeight: 500,
          letterSpacing: -0.7, lineHeight: 1.05, marginTop: 4,
        }}>Top up &<br/>play more.</div>
      </div>

      {/* Hero pack */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{
          position: 'relative', overflow: 'hidden', borderRadius: 22,
          background: `linear-gradient(135deg, ${t.primary}, ${t.primaryDeep})`,
          padding: 20, color: '#fff',
        }}>
          <div style={{
            position: 'absolute', right: -30, top: -10,
            animation: 'coin-float 3s ease-in-out infinite',
          }}>
            <window.Coin size={130} glow/>
          </div>
          <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', fontWeight: 700, opacity: 0.85 }}>
            Limited · May 31
          </div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 36, lineHeight: 1, fontWeight: 600,
            marginTop: 8, letterSpacing: -1.2,
          }}>+50% bonus</div>
          <div style={{ fontSize: 13, opacity: 0.9, marginTop: 6 }}>on every coin pack today</div>
        </div>
      </div>

      {/* Coin packs */}
      <SectionTitleF t={t}>Coin packs</SectionTitleF>
      <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {packs.map(p => (
          <div key={p.id} onClick={() => onPurchase('coins', p.coins)} style={{
            padding: '14px 16px', borderRadius: 16, background: t.card,
            border: `1.5px solid ${p.badge === 'Best value' ? t.primary : t.line}`,
            display: 'flex', alignItems: 'center', gap: 14, cursor: 'pointer',
            position: 'relative',
          }}>
            {p.badge && (
              <div style={{
                position: 'absolute', top: -8, right: 16,
                background: p.badge === 'Best value' ? t.primary : t.ink,
                color: '#fff', fontSize: 9, fontWeight: 700, letterSpacing: 1.5,
                textTransform: 'uppercase', padding: '3px 8px', borderRadius: 4,
              }}>{p.badge}</div>
            )}
            <div style={{ position: 'relative' }}>
              <window.Coin size={42}/>
            </div>
            <div style={{ flex: 1 }}>
              <div style={{ display: 'flex', alignItems: 'baseline', gap: 8 }}>
                <div style={{
                  fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 700,
                  fontVariantNumeric: 'tabular-nums', letterSpacing: -0.5,
                }}>{p.coins.toLocaleString('en-IN')}</div>
                {p.bonus && (
                  <div style={{
                    fontSize: 10, fontWeight: 700, color: t.ok, background: t.ok + '18',
                    padding: '2px 6px', borderRadius: 4,
                  }}>{p.bonus}</div>
                )}
              </div>
              <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>coins · ≈ {p.usd} USD</div>
            </div>
            <div style={{
              padding: '8px 14px', borderRadius: 999, background: t.ink, color: t.paper,
              fontSize: 13, fontWeight: 700, fontFamily: "'JetBrains Mono', monospace",
            }}>₹{p.inr}</div>
          </div>
        ))}
      </div>

      {/* Passes */}
      <SectionTitleF t={t}>Subscriptions</SectionTitleF>
      <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {passes.map((p, i) => (
          <div key={p.id} style={{
            padding: 16, borderRadius: 16,
            background: i === 1 ? t.ink : t.card,
            color: i === 1 ? t.paper : t.ink,
            border: i === 1 ? 'none' : `1px solid ${t.line}`,
            position: 'relative', overflow: 'hidden',
          }}>
            {p.tag && (
              <div style={{
                position: 'absolute', top: 14, right: 14,
                fontSize: 9, fontWeight: 700, letterSpacing: 1.5, textTransform: 'uppercase',
                padding: '4px 8px', borderRadius: 4,
                background: i === 1 ? t.primary : t.soft, color: i === 1 ? '#fff' : t.primaryDeep,
              }}>{p.tag}</div>
            )}
            <div style={{ fontFamily: "'Fraunces', serif", fontSize: 20, fontWeight: 600, letterSpacing: -0.3 }}>
              {p.title}
            </div>
            <div style={{ fontSize: 12, opacity: 0.7, marginTop: 4, lineHeight: 1.4 }}>{p.sub}</div>
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: 14 }}>
              <div style={{
                fontFamily: "'JetBrains Mono', monospace", fontSize: 18, fontWeight: 700,
              }}>{p.price}</div>
              <button style={{
                padding: '8px 16px', borderRadius: 999, border: 'none',
                background: i === 1 ? t.primary : t.ink, color: i === 1 ? '#fff' : t.paper,
                fontSize: 13, fontWeight: 700, cursor: 'pointer',
              }}>Subscribe →</button>
            </div>
          </div>
        ))}
      </div>

      {/* Bundles */}
      <SectionTitleF t={t}>Power-ups</SectionTitleF>
      <div style={{ padding: '0 20px 100px', display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 8 }}>
        {bundles.map(b => (
          <div key={b.id} style={{
            padding: 12, borderRadius: 14, background: t.card, border: `1px solid ${t.line}`,
          }}>
            <div style={{
              width: 36, height: 36, borderRadius: 10, background: t.soft,
              display: 'flex', alignItems: 'center', justifyContent: 'center',
              fontSize: 18, color: t.primaryDeep, marginBottom: 10,
            }}>{b.id.startsWith('hint') ? '💡' : '❄'}</div>
            <div style={{ fontSize: 13, fontWeight: 700, color: t.ink }}>{b.title}</div>
            <div style={{ fontSize: 10, color: t.muted, marginTop: 2, lineHeight: 1.3 }}>{b.desc}</div>
            <div style={{
              marginTop: 10, fontFamily: "'JetBrains Mono', monospace",
              fontSize: 13, fontWeight: 700, color: t.primaryDeep,
            }}>₹{b.inr}</div>
          </div>
        ))}
      </div>

      <TabBarF t={t} active="profile" onNav={onNav}/>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// STREAK CALENDAR + FREEZE POWER-UP
// ═══════════════════════════════════════════════════════════════
function StreakCalendar({ t, streak, coins, onBack, onNav, onProfile }) {
  // Hardcoded May 2026 mock — current day is 11
  const days = [];
  const startDay = 5; // Friday May 1 2026 = Friday (col 4 zero-indexed; we'll map M-S)
  const completed = new Set([1,2,3,4,5,6,7, 9,10,11]); // streak with one freeze on day 8
  const frozen = new Set([8]);
  const today = 11;

  // 6 weeks grid (Mon..Sun)
  for (let i = 0; i < 35; i++) {
    const dn = i - 4; // first row starts Fri
    days.push(dn >= 1 && dn <= 31 ? dn : null);
  }

  const longestStreak = 28;
  const currentStreak = streak;
  const totalFreezes = 2;

  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBarF t={t} coins={coins} streak={streak} onProfile={onProfile} onBack={onBack}/>

      {/* Hero */}
      <div style={{ padding: '4px 20px 0', textAlign: 'center' }}>
        <div style={{ fontSize: 11, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }}>
          Streak
        </div>
        <div style={{ position: 'relative', display: 'inline-block', marginTop: 12 }}>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 96, fontWeight: 600,
            letterSpacing: -4, lineHeight: 0.9, fontVariantNumeric: 'tabular-nums',
            background: `linear-gradient(180deg, ${t.primary}, ${t.primaryDeep})`,
            WebkitBackgroundClip: 'text', WebkitTextFillColor: 'transparent',
          }}>{currentStreak}</div>
          <div style={{ position: 'absolute', top: -10, right: -42, fontSize: 44 }}>🔥</div>
        </div>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 18, fontWeight: 500,
          fontStyle: 'italic', color: t.ink, marginTop: 4,
        }}>day streak — don't break it.</div>
      </div>

      {/* Stats row */}
      <div style={{ padding: '18px 20px 0', display: 'grid', gridTemplateColumns: '1fr 1fr 1fr', gap: 10 }}>
        <MiniStat t={t} v={longestStreak} l="Longest" />
        <MiniStat t={t} v={totalFreezes} l="Freezes" />
        <MiniStat t={t} v="92%" l="May rate" />
      </div>

      {/* Calendar */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 10 }}>
          <div style={{ fontFamily: "'Fraunces', serif", fontSize: 20, fontWeight: 600 }}>May 2026</div>
          <div style={{ display: 'flex', gap: 6 }}>
            <button style={iconBtnStyle(t)}>‹</button>
            <button style={iconBtnStyle(t)}>›</button>
          </div>
        </div>
        <div style={{
          padding: 14, borderRadius: 18, background: t.card, border: `1px solid ${t.line}`,
        }}>
          <div style={{
            display: 'grid', gridTemplateColumns: 'repeat(7,1fr)', gap: 0,
            fontSize: 10, color: t.muted, fontWeight: 700, letterSpacing: 1,
            textTransform: 'uppercase', textAlign: 'center', marginBottom: 8,
          }}>
            {['M','T','W','T','F','S','S'].map((d,i) => <div key={i}>{d}</div>)}
          </div>
          <div style={{ display: 'grid', gridTemplateColumns: 'repeat(7,1fr)', gap: 6 }}>
            {days.map((d, i) => {
              const done = d && completed.has(d);
              const fz = d && frozen.has(d);
              const isToday = d === today;
              return (
                <div key={i} style={{
                  aspectRatio: '1', borderRadius: 10,
                  background: done ? t.primary : fz ? '#88BFE8' : (d ? t.soft : 'transparent'),
                  color: done || fz ? '#fff' : t.muted,
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontFamily: "'JetBrains Mono', monospace", fontSize: 12, fontWeight: 700,
                  position: 'relative',
                  outline: isToday ? `2px solid ${t.ink}` : 'none', outlineOffset: 1,
                }}>
                  {d || ''}
                  {fz && <div style={{ position: 'absolute', top: 2, right: 3, fontSize: 8 }}>❄</div>}
                </div>
              );
            })}
          </div>
          <div style={{ display: 'flex', gap: 14, marginTop: 12, fontSize: 11 }}>
            <Legend dot={t.primary} t={t} label="Quizzed"/>
            <Legend dot="#88BFE8" t={t} label="Frozen"/>
            <Legend dot={t.soft} t={t} label="Missed"/>
          </div>
        </div>
      </div>

      {/* Freeze power-up card */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{
          padding: '16px 18px', borderRadius: 18, background: t.ink, color: t.paper,
          position: 'relative', overflow: 'hidden',
        }}>
          <div style={{ position: 'absolute', right: -8, top: -8, fontSize: 96, opacity: 0.12 }}>❄</div>
          <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', opacity: 0.7, fontWeight: 700 }}>
            Power-up
          </div>
          <div style={{ fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 600, marginTop: 6, letterSpacing: -0.3 }}>
            Streak Freeze
          </div>
          <div style={{ fontSize: 12, opacity: 0.7, marginTop: 4, lineHeight: 1.4, maxWidth: 240 }}>
            Skip a day without losing your streak. Each freeze costs 200 coins. Limit 2 per week.
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginTop: 14 }}>
            <button style={{
              padding: '9px 14px', borderRadius: 999, border: 'none',
              background: t.primary, color: '#fff', fontSize: 13, fontWeight: 700,
              cursor: 'pointer', display: 'inline-flex', alignItems: 'center', gap: 6,
            }}>
              <window.Coin size={14}/> 200 · Buy freeze
            </button>
            <div style={{ fontSize: 11, opacity: 0.6 }}>You own: <b>2</b></div>
          </div>
        </div>
      </div>

      {/* Milestones */}
      <div style={{ padding: '20px 20px 100px' }}>
        <div style={{ fontFamily: "'Fraunces', serif", fontSize: 18, fontWeight: 600, marginBottom: 10 }}>
          Milestones
        </div>
        {[
          { d: 7,  reward: 100,  unlocked: true,  label: 'A week' },
          { d: 14, reward: 300,  unlocked: true,  label: 'Fortnight' },
          { d: 30, reward: 1000, unlocked: false, label: 'A full month', pct: 11/30 },
          { d: 100,reward: 5000, unlocked: false, label: 'Century', pct: 11/100 },
        ].map((m, i) => (
          <div key={i} style={{
            display: 'flex', alignItems: 'center', gap: 12,
            padding: '12px 0', borderBottom: `1px solid ${t.line}`,
          }}>
            <div style={{
              width: 44, height: 44, borderRadius: 22, background: m.unlocked ? t.primary : t.soft,
              color: m.unlocked ? '#fff' : t.muted, display: 'flex', alignItems: 'center', justifyContent: 'center',
              fontFamily: "'Fraunces', serif", fontWeight: 700, fontSize: 14, flexShrink: 0,
            }}>{m.d}d</div>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 13, fontWeight: 600 }}>{m.label}</div>
              {m.pct !== undefined && (
                <div style={{ height: 4, background: t.soft, borderRadius: 2, marginTop: 6, overflow: 'hidden' }}>
                  <div style={{ height: '100%', width: `${m.pct*100}%`, background: t.primary }}/>
                </div>
              )}
              {m.unlocked && (
                <div style={{ fontSize: 10, color: t.ok, fontWeight: 700, letterSpacing: 1, textTransform: 'uppercase', marginTop: 4 }}>Claimed</div>
              )}
            </div>
            <div style={{
              display: 'inline-flex', alignItems: 'center', gap: 4,
              fontFamily: "'JetBrains Mono', monospace", fontSize: 13, fontWeight: 700,
              color: m.unlocked ? t.muted : t.primaryDeep,
              opacity: m.unlocked ? 0.5 : 1,
            }}>
              <window.Coin size={14}/> {m.reward.toLocaleString('en-IN')}
            </div>
          </div>
        ))}
      </div>

      <TabBarF t={t} active="profile" onNav={onNav}/>
    </div>
  );
}

function MiniStat({ t, v, l }) {
  return (
    <div style={{
      padding: '10px 12px', borderRadius: 14, background: t.card, border: `1px solid ${t.line}`,
      textAlign: 'center',
    }}>
      <div style={{
        fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 600,
        letterSpacing: -0.5, fontVariantNumeric: 'tabular-nums',
      }}>{v}</div>
      <div style={{ fontSize: 10, color: t.muted, fontWeight: 600, letterSpacing: 0.5, textTransform: 'uppercase', marginTop: 2 }}>{l}</div>
    </div>
  );
}
function Legend({ dot, t, label }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 5 }}>
      <div style={{ width: 10, height: 10, borderRadius: 3, background: dot }}/>
      <span style={{ color: t.muted }}>{label}</span>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// STUDY NOTES — capsule cards
// ═══════════════════════════════════════════════════════════════
function StudyNotes({ t, coins, streak, onBack, onNav, onProfile }) {
  const [active, setActive] = useStateF(0);
  const capsules = [
    { topic: 'Polity', title: 'Article 21A — Right to Education',
      gu: 'શિક્ષણનો અધિકાર',
      tldr: 'Free & compulsory education for kids aged 6–14.',
      points: [
        'Inserted by the 86th Constitutional Amendment, 2002.',
        'Operationalised through the Right to Education Act, 2009.',
        'Makes elementary education a fundamental right — earlier it was a Directive Principle under Art. 45.',
        'States must ensure no child is denied admission for want of documents.',
      ],
      mins: 3, qs: 12, color: '#4A48C4',
    },
    { topic: 'Gujarat History', title: 'Dandi Salt March, 1930',
      gu: 'દાંડી કૂચ',
      tldr: '24-day, 390km march that ignited mass civil disobedience.',
      points: [
        'Began 12 March 1930 from Sabarmati Ashram, Ahmedabad.',
        'Reached Dandi on 6 April 1930 — Gandhi broke the Salt Law by making salt from seawater.',
        '78 chosen satyagrahis marched alongside Gandhi.',
        'Triggered the wider Civil Disobedience Movement across India.',
      ],
      mins: 4, qs: 18, color: '#D97A1C',
    },
    { topic: 'Geography', title: 'Saurashtra Peninsula',
      gu: 'સૌરાષ્ટ્ર',
      tldr: 'Semi-arid peninsula in western Gujarat. Coastline ~600 km.',
      points: [
        'Bounded by Gulf of Kutch (N), Arabian Sea (W,S), Gulf of Khambhat (E).',
        'Major rivers: Bhadar, Shetrunji, Aji — all short, west-flowing.',
        'Famous for groundnut, cotton, and the Asiatic Lion (Gir).',
        'Highest point: Gorakhnath peak on Girnar hill (~1,117 m).',
      ],
      mins: 3, qs: 14, color: '#2F7D4F',
    },
  ];
  const cap = capsules[active];

  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
      <TopBarF t={t} coins={coins} streak={streak} onProfile={onProfile} onBack={onBack}/>

      <div style={{ padding: '4px 20px 0' }}>
        <div style={{ fontSize: 11, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }}>
          Capsules · 3-min reads
        </div>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 30, fontWeight: 500,
          letterSpacing: -0.7, lineHeight: 1.05, marginTop: 4,
        }}>Learn it.<br/><span style={{ fontStyle: 'italic', color: t.primary }}>Then quiz it.</span></div>
      </div>

      {/* Capsule tabs */}
      <div style={{ padding: '18px 20px 0', display: 'flex', gap: 8, overflowX: 'auto', scrollbarWidth: 'none' }}>
        {capsules.map((c, i) => (
          <div key={i} onClick={() => setActive(i)} style={{
            padding: '7px 14px', borderRadius: 999, whiteSpace: 'nowrap',
            background: i === active ? t.ink : t.card,
            color: i === active ? t.paper : t.ink,
            fontSize: 12, fontWeight: 600, cursor: 'pointer',
            border: `1px solid ${i === active ? t.ink : t.line}`,
          }}>{c.topic}</div>
        ))}
      </div>

      {/* Capsule card */}
      <div style={{ padding: '20px 20px 0' }}>
        <div style={{
          padding: '24px 22px', borderRadius: 22, background: t.card, border: `1px solid ${t.line}`,
          position: 'relative', overflow: 'hidden',
        }}>
          {/* Accent ribbon */}
          <div style={{
            position: 'absolute', left: 0, top: 0, bottom: 0, width: 4, background: cap.color,
          }}/>
          <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', fontWeight: 700, color: cap.color }}>
            {cap.topic} · {cap.mins}-min read
          </div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 24, fontWeight: 600,
            lineHeight: 1.15, letterSpacing: -0.4, marginTop: 6,
          }}>{cap.title}</div>
          <div style={{ fontFamily: "'Fraunces', serif", fontStyle: 'italic', fontSize: 14, color: t.muted, marginTop: 2 }}>
            {cap.gu}
          </div>

          {/* TLDR */}
          <div style={{
            marginTop: 14, padding: '10px 14px', borderRadius: 12,
            background: cap.color + '14', borderLeft: `3px solid ${cap.color}`,
          }}>
            <div style={{ fontSize: 9, fontWeight: 700, letterSpacing: 2, textTransform: 'uppercase', color: cap.color }}>TL;DR</div>
            <div style={{ fontSize: 14, color: t.ink, marginTop: 4, lineHeight: 1.4 }}>{cap.tldr}</div>
          </div>

          {/* Points */}
          <div style={{ marginTop: 18 }}>
            {cap.points.map((p, i) => (
              <div key={i} style={{ display: 'flex', gap: 12, marginBottom: 12 }}>
                <div style={{
                  width: 22, height: 22, borderRadius: 11, flexShrink: 0,
                  background: cap.color, color: '#fff',
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontSize: 11, fontWeight: 700, fontFamily: "'JetBrains Mono', monospace",
                }}>{i+1}</div>
                <div style={{ fontSize: 14, lineHeight: 1.5, color: t.ink, paddingTop: 2 }}>{p}</div>
              </div>
            ))}
          </div>

          {/* Footer */}
          <div style={{
            marginTop: 8, display: 'flex', gap: 8, alignItems: 'center',
            paddingTop: 14, borderTop: `1px solid ${t.line}`,
          }}>
            <button style={{ ...secondaryBtnF(t), padding: '8px 12px', fontSize: 12 }}>
              ⊕ Bookmark
            </button>
            <button style={{ ...secondaryBtnF(t), padding: '8px 12px', fontSize: 12 }}>
              ↗ Share
            </button>
            <button style={{
              ...primaryBtnF(t), padding: '8px 14px', fontSize: 12, marginLeft: 'auto',
              background: cap.color, color: '#fff', boxShadow: 'none',
            }}>Quiz me · {cap.qs} Qs →</button>
          </div>
        </div>
      </div>

      {/* More capsules teaser */}
      <SectionTitleF t={t} action="See all 142 →">More for you</SectionTitleF>
      <div style={{ padding: '0 20px 100px', display: 'flex', flexDirection: 'column', gap: 8 }}>
        {[
          { topic: 'Polity', title: 'Fundamental Rights (Articles 12–35)', mins: 5, qs: 22 },
          { topic: 'Economy', title: 'GST in plain Gujarati', mins: 4, qs: 16 },
          { topic: 'Science', title: 'ISRO milestones since 2019', mins: 3, qs: 12 },
        ].map((c, i) => (
          <div key={i} style={{
            padding: '14px', borderRadius: 14, background: t.card, border: `1px solid ${t.line}`,
            display: 'flex', alignItems: 'center', gap: 12,
          }}>
            <div style={{
              width: 4, height: 36, background: i === 0 ? '#4A48C4' : i === 1 ? '#D97A1C' : '#2F7D4F',
              borderRadius: 2,
            }}/>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 10, letterSpacing: 1, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }}>
                {c.topic} · {c.mins}-min
              </div>
              <div style={{ fontSize: 14, fontWeight: 600, color: t.ink, marginTop: 2, fontFamily: "'Fraunces', serif" }}>
                {c.title}
              </div>
            </div>
            <div style={{
              padding: '4px 10px', background: t.soft, borderRadius: 999,
              fontSize: 11, fontWeight: 700, color: t.primaryDeep, fontFamily: "'JetBrains Mono', monospace",
            }}>{c.qs}Q</div>
          </div>
        ))}
      </div>

      <TabBarF t={t} active="browse" onNav={onNav}/>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════
// GROUP 1V1 CHALLENGE
// ═══════════════════════════════════════════════════════════════
function Challenge({ t, coins, streak, onBack, onNav, onProfile }) {
  const [phase, setPhase] = useStateF('invite'); // invite -> waiting -> match
  const [pollPos, setPollPos] = useStateF(0);
  const friends = [
    { name: 'Darshan', initials: 'DR', online: true,  city: 'Surat' },
    { name: 'Mira',    initials: 'MR', online: true,  city: 'Bhavnagar' },
    { name: 'Priyank', initials: 'PR', online: false, city: 'Surat' },
    { name: 'Yash',    initials: 'YT', online: true,  city: 'Gandhinagar' },
    { name: 'Kaushal', initials: 'KM', online: false, city: 'Ahmedabad' },
  ];

  useEffectF(() => {
    if (phase !== 'waiting') return;
    const id = setTimeout(() => setPhase('match'), 2400);
    return () => clearTimeout(id);
  }, [phase]);

  if (phase === 'invite') {
    return (
      <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 48, overflowY: 'auto' }}>
        <TopBarF t={t} coins={coins} streak={streak} onProfile={onProfile} onBack={onBack}/>
        <div style={{ padding: '4px 20px 0' }}>
          <div style={{ fontSize: 11, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700 }}>
            1 vs 1
          </div>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 32, fontWeight: 500,
            letterSpacing: -0.7, lineHeight: 1.05, marginTop: 4,
          }}>Bring a friend.<br/><span style={{ fontStyle: 'italic', color: t.primary }}>Settle it.</span></div>
        </div>

        {/* Match settings */}
        <div style={{ padding: '20px 20px 0' }}>
          <div style={{
            padding: 16, borderRadius: 18, background: t.card, border: `1px solid ${t.line}`,
          }}>
            <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', color: t.muted, fontWeight: 700, marginBottom: 12 }}>
              Match settings
            </div>
            <Setting t={t} label="Category" value="GPSC GS · Mixed"/>
            <Setting t={t} label="Questions" value="10 Qs · 20s each"/>
            <Setting t={t} label="Stakes" value={<span style={{ display: 'inline-flex', alignItems: 'center', gap: 4 }}><window.Coin size={14}/> 100 each · 200 winner</span>}/>
            <Setting t={t} label="Tiebreaker" value="Sudden-death" last/>
          </div>
        </div>

        {/* Friend list */}
        <SectionTitleF t={t}>Challenge a friend</SectionTitleF>
        <div style={{ padding: '0 20px', display: 'flex', flexDirection: 'column', gap: 8 }}>
          {friends.map((f, i) => (
            <div key={i} style={{
              padding: '12px 14px', borderRadius: 14, background: t.card, border: `1px solid ${t.line}`,
              display: 'flex', alignItems: 'center', gap: 12,
            }}>
              <div style={{ position: 'relative' }}>
                <div style={{
                  width: 40, height: 40, borderRadius: 20,
                  background: `linear-gradient(135deg, ${t.primary}, ${t.primaryDeep})`,
                  color: '#fff', fontWeight: 700, fontFamily: "'Fraunces', serif",
                  display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 14,
                }}>{f.initials}</div>
                {f.online && (
                  <div style={{
                    position: 'absolute', bottom: 0, right: 0, width: 12, height: 12, borderRadius: 6,
                    background: t.ok, border: `2px solid ${t.card}`,
                  }}/>
                )}
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 14, fontWeight: 600 }}>{f.name}</div>
                <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>
                  {f.online ? 'Online now' : 'Last seen 2h ago'} · {f.city}
                </div>
              </div>
              <button onClick={() => setPhase('waiting')} disabled={!f.online} style={{
                padding: '7px 12px', borderRadius: 999, border: 'none',
                background: f.online ? t.ink : t.soft,
                color: f.online ? t.paper : t.muted,
                fontSize: 12, fontWeight: 700, cursor: f.online ? 'pointer' : 'not-allowed',
              }}>Challenge</button>
            </div>
          ))}
        </div>

        {/* Quick code */}
        <div style={{ padding: '20px 20px 100px' }}>
          <div style={{
            padding: 14, borderRadius: 14, background: t.soft,
            display: 'flex', alignItems: 'center', gap: 12,
          }}>
            <div style={{ fontSize: 24 }}>🔗</div>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 13, fontWeight: 600 }}>Or share a room code</div>
              <div style={{ fontSize: 11, color: t.muted, marginTop: 2 }}>Works without contacts</div>
            </div>
            <div style={{
              fontFamily: "'JetBrains Mono', monospace", fontSize: 16, fontWeight: 700,
              padding: '6px 12px', background: t.card, borderRadius: 8,
              border: `1px dashed ${t.muted}`,
            }}>3F7K-9X</div>
          </div>
        </div>
        <TabBarF t={t} active="leader" onNav={onNav}/>
      </div>
    );
  }

  if (phase === 'waiting') {
    return (
      <div style={{ height: '100%', background: t.ink, color: t.paper, paddingTop: 80,
                    display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center',
                    position: 'relative', overflow: 'hidden',
      }}>
        <svg style={{ position: 'absolute', inset: 0, opacity: 0.05 }} width="100%" height="100%">
          <pattern id="ch-dots" width="20" height="20" patternUnits="userSpaceOnUse">
            <circle cx="10" cy="10" r="1" fill="#fff"/>
          </pattern>
          <rect width="100%" height="100%" fill="url(#ch-dots)"/>
        </svg>
        <div style={{ fontSize: 10, letterSpacing: 3, textTransform: 'uppercase', opacity: 0.6, fontWeight: 700, marginBottom: 14 }}>
          Waiting for opponent
        </div>
        <div style={{ display: 'flex', alignItems: 'center', gap: 24, position: 'relative', zIndex: 1 }}>
          <Avatar name="AP" size={84} t={t} primary/>
          <div style={{
            fontFamily: "'Fraunces', serif", fontSize: 32, fontStyle: 'italic',
            color: t.primary, fontWeight: 600,
          }}>vs</div>
          <Avatar name="?" size={84} t={t} pulsing/>
        </div>
        <div style={{ marginTop: 32, fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 500 }}>
          Darshan is joining…
        </div>
        <div style={{ marginTop: 8, fontSize: 13, opacity: 0.6 }}>10 Qs · 20s · 100 coins each</div>
        <button onClick={() => setPhase('invite')} style={{
          marginTop: 40, padding: '10px 18px', borderRadius: 999,
          background: 'rgba(255,255,255,0.1)', color: t.paper, border: '1px solid rgba(255,255,255,0.2)',
          fontSize: 13, fontWeight: 600, cursor: 'pointer',
        }}>Cancel match</button>
      </div>
    );
  }

  // Live match
  const myScore = 6, oppScore = 4, idx = 7;
  return (
    <div style={{ height: '100%', background: t.paper, color: t.ink, paddingTop: 54, display: 'flex', flexDirection: 'column' }}>
      {/* Top bar */}
      <div style={{ padding: '6px 16px 12px' }}>
        <div style={{
          display: 'flex', alignItems: 'center', justifyContent: 'space-between',
          padding: '8px 12px', borderRadius: 16, background: t.ink, color: t.paper,
        }}>
          <Player t={t} name="You" initials="AP" score={myScore} primary/>
          <div style={{ textAlign: 'center', padding: '0 14px' }}>
            <div style={{ fontFamily: "'JetBrains Mono', monospace", fontSize: 11, opacity: 0.6, letterSpacing: 1 }}>
              Q {idx}/10
            </div>
            <div style={{
              fontFamily: "'Fraunces', serif", fontSize: 22, fontWeight: 600, marginTop: 1,
            }}>{myScore}–{oppScore}</div>
          </div>
          <Player t={t} name="Darshan" initials="DR" score={oppScore} right/>
        </div>
        {/* H2H bar */}
        <div style={{ marginTop: 8, height: 6, borderRadius: 3, background: t.bad, overflow: 'hidden', position: 'relative' }}>
          <div style={{
            position: 'absolute', left: 0, top: 0, bottom: 0,
            width: `${(myScore / (myScore + oppScore)) * 100}%`, background: t.primary,
          }}/>
        </div>
      </div>

      {/* Timer */}
      <div style={{ padding: '6px 20px 0', textAlign: 'center' }}>
        <div style={{
          display: 'inline-flex', alignItems: 'center', gap: 6,
          padding: '4px 12px', borderRadius: 999,
          background: t.bad, color: '#fff',
          fontFamily: "'JetBrains Mono', monospace", fontSize: 14, fontWeight: 700,
        }}>⏱ 0:08</div>
      </div>

      {/* Question */}
      <div style={{ padding: '20px 24px 0', flex: 1 }}>
        <div style={{ fontSize: 10, letterSpacing: 2, textTransform: 'uppercase', fontWeight: 700, color: t.muted }}>
          Polity
        </div>
        <div style={{
          fontFamily: "'Fraunces', serif", fontSize: 22, lineHeight: 1.3,
          fontWeight: 500, marginTop: 8, letterSpacing: -0.3,
        }}>The Rajya Sabha is presided over by the:</div>

        <div style={{ marginTop: 18, display: 'flex', flexDirection: 'column', gap: 10 }}>
          {['Prime Minister','Vice President of India','President of India','Speaker'].map((opt, i) => {
            const me = i === 1, opp = i === 2;
            return (
              <div key={i} style={{
                padding: '13px 16px', borderRadius: 14,
                background: me ? t.primary + '22' : opp ? t.bad + '14' : t.card,
                border: `1.5px solid ${me ? t.primary : opp ? t.bad : t.line}`,
                display: 'flex', alignItems: 'center', gap: 12,
                fontSize: 14, fontWeight: 500, color: t.ink,
              }}>
                <div style={{
                  width: 26, height: 26, borderRadius: 8, background: t.soft,
                  display: 'flex', alignItems: 'center', justifyContent: 'center',
                  fontFamily: "'JetBrains Mono', monospace", fontSize: 12, fontWeight: 700,
                  color: t.muted, flexShrink: 0,
                }}>{String.fromCharCode(65+i)}</div>
                <div style={{ flex: 1 }}>{opt}</div>
                {me && <Chip t={t} label="You" color={t.primary}/>}
                {opp && <Chip t={t} label="DR" color={t.bad}/>}
              </div>
            );
          })}
        </div>
      </div>

      {/* Footer status */}
      <div style={{ padding: '12px 20px 24px', display: 'flex', alignItems: 'center', gap: 10 }}>
        <div style={{ fontSize: 12, color: t.muted }}>You & Darshan have both locked answers.</div>
        <button onClick={() => onBack()} style={{ ...primaryBtnF(t), marginLeft: 'auto', padding: '8px 14px', fontSize: 12 }}>
          Reveal →
        </button>
      </div>
    </div>
  );
}

function Setting({ t, label, value, last }) {
  return (
    <div style={{
      display: 'flex', alignItems: 'center', justifyContent: 'space-between',
      padding: '10px 0', borderBottom: last ? 'none' : `1px solid ${t.line}`,
    }}>
      <div style={{ fontSize: 13, color: t.muted }}>{label}</div>
      <div style={{ fontSize: 13, fontWeight: 600, color: t.ink }}>{value}</div>
    </div>
  );
}
function Avatar({ name, size, t, primary, pulsing }) {
  return (
    <div style={{
      width: size, height: size, borderRadius: size/2,
      background: primary
        ? `linear-gradient(135deg, ${t.primary}, ${t.primaryDeep})`
        : 'rgba(255,255,255,0.12)',
      color: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center',
      fontFamily: "'Fraunces', serif", fontWeight: 700, fontSize: size * 0.35,
      animation: pulsing ? 'coin-pop 1.2s ease-in-out infinite' : 'none',
      border: pulsing ? '2px dashed rgba(255,255,255,0.4)' : 'none',
    }}>{name}</div>
  );
}
function Player({ t, name, initials, score, primary, right }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexDirection: right ? 'row-reverse' : 'row' }}>
      <div style={{
        width: 32, height: 32, borderRadius: 16,
        background: primary ? `linear-gradient(135deg, ${t.primary}, ${t.primaryDeep})` : 'rgba(255,255,255,0.18)',
        color: '#fff', fontWeight: 700, fontFamily: "'Fraunces', serif",
        display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 12,
      }}>{initials}</div>
      <div style={{ textAlign: right ? 'right' : 'left' }}>
        <div style={{ fontSize: 12, fontWeight: 600, color: t.paper }}>{name}</div>
        <div style={{ fontSize: 10, color: 'rgba(255,255,255,0.6)' }}>{primary ? '1,420 ELO' : '1,380 ELO'}</div>
      </div>
    </div>
  );
}
function Chip({ t, label, color }) {
  return (
    <div style={{
      fontSize: 10, fontWeight: 700, color: '#fff', background: color,
      padding: '3px 7px', borderRadius: 999, fontFamily: "'JetBrains Mono', monospace",
    }}>{label}</div>
  );
}

// ═══════════════════════════════════════════════════════════════
// Shared style helpers (local copies to avoid scope leak)
// ═══════════════════════════════════════════════════════════════
function primaryBtnF(t) {
  return {
    padding: '14px 22px', borderRadius: 14, border: 'none',
    background: t.ink, color: t.paper,
    fontFamily: 'inherit', fontSize: 15, fontWeight: 600,
    cursor: 'pointer', letterSpacing: -0.2,
    boxShadow: `0 4px 12px ${t.ink}22`,
  };
}
function secondaryBtnF(t) {
  return {
    padding: '14px 18px', borderRadius: 14, background: t.card,
    border: `1px solid ${t.line}`, color: t.ink,
    fontFamily: 'inherit', fontSize: 14, fontWeight: 600, cursor: 'pointer',
  };
}
function iconBtnStyle(t) {
  return {
    width: 36, height: 36, borderRadius: 12,
    background: t.card, border: `1px solid ${t.line}`,
    display: 'flex', alignItems: 'center', justifyContent: 'center',
    cursor: 'pointer', color: t.ink, fontSize: 14, fontFamily: 'inherit',
  };
}
function SectionTitleF({ t, children, action }) {
  return (
    <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between', padding: '20px 20px 10px' }}>
      <div style={{ fontFamily: "'Fraunces', serif", fontWeight: 600, fontSize: 20, color: t.ink, letterSpacing: -0.3 }}>{children}</div>
      {action && <div style={{ fontSize: 13, color: t.primary, fontWeight: 600 }}>{action}</div>}
    </div>
  );
}

// TopBarF and TabBarF — minimal copies that defer to global TopBar/TabBar from screens.jsx if present
function TopBarF(props) { return <window.TopBar_ext {...props}/>; }
function TabBarF(props) { return <window.TabBar_ext {...props}/>; }

Object.assign(window, {
  MockTest, CoinShop, StreakCalendar, StudyNotes, Challenge,
});
