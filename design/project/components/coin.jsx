// Coin.jsx — the signature coin mark used across the prototype.
// A hand-built layered coin — rim, face, embossed "G" glyph.

function Coin({ size = 24, spinning = false, glow = false }) {
  const s = size;
  return (
    <div style={{
      width: s, height: s, position: 'relative',
      display: 'inline-flex', flexShrink: 0,
      animation: spinning ? 'coin-spin 1.6s linear infinite' : 'none',
      filter: glow ? 'drop-shadow(0 0 12px rgba(231,158,31,0.55))' : 'none',
    }}>
      <svg viewBox="0 0 40 40" width={s} height={s}>
        <defs>
          <radialGradient id={`cg-${s}`} cx="35%" cy="30%">
            <stop offset="0%" stopColor="#FFE8A8"/>
            <stop offset="45%" stopColor="#F4C13A"/>
            <stop offset="100%" stopColor="#B4791A"/>
          </radialGradient>
          <linearGradient id={`cg2-${s}`} x1="0" y1="0" x2="1" y2="1">
            <stop offset="0%" stopColor="#FFD76A"/>
            <stop offset="100%" stopColor="#C48718"/>
          </linearGradient>
        </defs>
        {/* rim */}
        <circle cx="20" cy="20" r="19" fill={`url(#cg2-${s})`} />
        {/* face */}
        <circle cx="20" cy="20" r="15.5" fill={`url(#cg-${s})`} stroke="#8B5A0F" strokeWidth="0.6"/>
        {/* inner groove */}
        <circle cx="20" cy="20" r="14" fill="none" stroke="#8B5A0F" strokeOpacity="0.35" strokeWidth="0.4" strokeDasharray="1 1.5"/>
        {/* glyph G */}
        <text x="20" y="26" textAnchor="middle"
              fontFamily="'Fraunces', 'Georgia', serif"
              fontSize="16" fontWeight="700" fill="#6B3E05"
              style={{ letterSpacing: '-0.5px' }}>G</text>
        {/* highlight */}
        <ellipse cx="14" cy="13" rx="5" ry="3" fill="rgba(255,255,255,0.45)"/>
      </svg>
    </div>
  );
}

function CoinBurst({ count = 8 }) {
  // Radial burst of coins — used on big wins
  return (
    <div style={{ position: 'absolute', inset: 0, pointerEvents: 'none', overflow: 'visible' }}>
      {Array.from({ length: count }).map((_, i) => {
        const angle = (i / count) * Math.PI * 2;
        const dx = Math.cos(angle) * 140;
        const dy = Math.sin(angle) * 140;
        return (
          <div key={i} style={{
            position: 'absolute', left: '50%', top: '50%',
            transform: `translate(-50%, -50%)`,
            animation: `coin-fly 1.4s cubic-bezier(.2,.7,.3,1) ${i * 0.05}s forwards`,
            '--dx': `${dx}px`, '--dy': `${dy}px`,
          }}>
            <Coin size={28} />
          </div>
        );
      })}
    </div>
  );
}

window.Coin = Coin;
window.CoinBurst = CoinBurst;
