import React from 'react';
import {
  AbsoluteFill,
  Easing,
  Img,
  interpolate,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from 'remotion';
import {TransitionSeries, linearTiming} from '@remotion/transitions';
import {fade} from '@remotion/transitions/fade';

export const FPS = 30;
export const WIDTH = 1920;
export const HEIGHT = 1080;

// ---- palette (matches the app; true-black dark UI, calm neutral + rose/sage/lavender accents) ----
const C = {
  black: '#000000',
  ink: '#F5F2EE',
  muted: '#9A948C',
  line: '#2A2622',
  card: '#151311',
  rose: '#E89A8E',
  roseDeep: '#C56A5C',
  sage: '#8FC4B0',
  gold: '#E6C07A',
  lavender: '#B7A6E0',
};

const SANS = '"Bahnschrift","Segoe UI Variable Display","Segoe UI",system-ui,sans-serif';
const SERIF = 'Georgia,"Iowan Old Style","Times New Roman",serif';
const MONO = '"Cascadia Code",Consolas,"SF Mono",ui-monospace,monospace';

// ---- scene lengths in frames @30fps ----
const S = {
  open: 132,
  problem: 108,
  reveal: 144,
  log: 126,
  calendar: 126,
  insights: 126,
  echo: 156,
  privacy: 138,
  partner: 108,
  end: 132,
} as const;

const XF = 12; // crossfade frames between scenes

// total = sum(durations) - (n-1)*XF
const sceneList = Object.values(S);
export const DURATION_IN_FRAMES =
  sceneList.reduce((a, b) => a + b, 0) - (sceneList.length - 1) * XF;

// ---------- motion helpers ----------
const clamp = {extrapolateLeft: 'clamp' as const, extrapolateRight: 'clamp' as const};
const outCubic = Easing.out(Easing.cubic);
const outExpo = Easing.out(Easing.exp);
const inOutCubic = Easing.inOut(Easing.cubic);

function sp(frame: number, fps: number, delay: number, damping = 14, stiffness = 120, mass = 1) {
  return spring({frame: frame - delay, fps, config: {damping, stiffness, mass}});
}

// ---------- persistent background ----------
const Grid: React.FC<{color?: string; opacity?: number; size?: number}> = ({
  color = C.line,
  opacity = 0.35,
  size = 64,
}) => (
  <AbsoluteFill
    style={{
      backgroundImage: `linear-gradient(${color} 1px, transparent 1px), linear-gradient(90deg, ${color} 1px, transparent 1px)`,
      backgroundSize: `${size}px ${size}px`,
      opacity,
      maskImage: 'radial-gradient(ellipse 78% 78% at 50% 45%, #000 30%, transparent 100%)',
      WebkitMaskImage: 'radial-gradient(ellipse 78% 78% at 50% 45%, #000 30%, transparent 100%)',
    }}
  />
);

const Glow: React.FC<{color: string; x: string; y: string; size?: number; opacity?: number}> = ({
  color, x, y, size = 900, opacity = 0.5,
}) => (
  <div
    style={{
      position: 'absolute', left: x, top: y, width: size, height: size,
      transform: 'translate(-50%,-50%)', borderRadius: '50%',
      background: `radial-gradient(circle, ${color} 0%, transparent 62%)`,
      filter: 'blur(46px)', opacity, pointerEvents: 'none',
    }}
  />
);

const Particles: React.FC<{count?: number; color?: string; size?: number}> = ({count = 30, color = C.rose, size = 2}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const pts = Array.from({length: count}, (_, i) => {
    const seedX = (i * 97) % 100;
    const seedY = (i * 53) % 100;
    const drift = Math.sin((frame / fps + i * 1.7) * 0.5) * 30;
    const driftY = Math.cos((frame / fps + i * 2.3) * 0.4) * 24;
    const tw = 0.22 + 0.5 * (0.5 + 0.5 * Math.sin((frame / fps) * 1.1 + i));
    return (
      <div key={i} style={{
        position: 'absolute', left: `${seedX}%`, top: `${seedY}%`,
        width: i % 3 === 0 ? size + 1 : size, height: i % 3 === 0 ? size + 1 : size,
        borderRadius: '50%', background: color, opacity: tw,
        transform: `translate(${drift}px, ${driftY}px)`,
      }} />
    );
  });
  return <AbsoluteFill style={{pointerEvents: 'none'}}>{pts}</AbsoluteFill>;
};

const BG: React.FC<{
  children: React.ReactNode; grid?: number; glows?: React.ReactNode; particles?: React.ReactNode; size?: number;
}> = ({children, grid = 0.2, glows, particles, size = 64}) => (
  <AbsoluteFill style={{background: C.black, fontFamily: SANS, overflow: 'hidden'}}>
    <Grid opacity={grid} size={size} />
    {glows}
    {particles}
    {children}
  </AbsoluteFill>
);

// ---------- kinetic typography ----------
const Kinetic: React.FC<{
  text: string; delay?: number; stagger?: number; style?: React.CSSProperties;
  accent?: string[]; accentColor?: string;
}> = ({text, delay = 0, stagger = 3, style, accent = [], accentColor = C.rose}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const tokens = text.split(' ');
  return (
    <span style={{display: 'inline-block', ...style}}>
      {tokens.map((tok, i) => {
        const p = sp(frame, fps, delay + i * stagger, 16, 150);
        const opacity = interpolate(p, [0, 1], [0, 1], clamp);
        const y = interpolate(p, [0, 1], [48, 0], clamp);
        const blur = interpolate(p, [0, 1], [14, 0], clamp);
        const clean = tok.replace(/[.,!?]/g, '').toLowerCase();
        const isAccent = accent.map((a) => a.toLowerCase()).includes(clean);
        return (
          <span key={i} style={{
            display: 'inline-block', opacity, transform: `translateY(${y}px)`,
            filter: `blur(${blur}px)`, color: isAccent ? accentColor : undefined, marginRight: '0.28em',
          }}>{tok}</span>
        );
      })}
    </span>
  );
};

const RevealLine: React.FC<{children: React.ReactNode; delay?: number; style?: React.CSSProperties}> = ({children, delay = 0, style}) => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const p = sp(frame, fps, delay, 18, 120);
  const y = interpolate(p, [0, 1], [110, 0], clamp);
  const opacity = interpolate(p, [0, 0.4], [0, 1], clamp);
  return <div style={{overflow: 'hidden', ...style}}><div style={{transform: `translateY(${y}%)`, opacity}}>{children}</div></div>;
};

const Eyebrow: React.FC<{children: React.ReactNode; color?: string}> = ({children, color = C.rose}) => (
  <div style={{fontFamily: MONO, fontSize: 20, letterSpacing: '0.32em', textTransform: 'uppercase', color, fontWeight: 600}}>{children}</div>
);

// ---------- phone frame ----------
const Phone: React.FC<{
  src: string; width?: number; tilt?: number; scale?: number; y?: number; x?: number; frameOpacity?: number;
}> = ({src, width = 430, tilt = 0, scale = 1, y = 0, x = 0, frameOpacity = 1}) => {
  const height = Math.round(width * 2.12);
  return (
    <div style={{
      width, height, borderRadius: width * 0.12, padding: width * 0.022,
      background: 'linear-gradient(150deg,#2a2724,#0e0d0c 60%,#1c1a18)',
      boxShadow: '0 60px 120px rgba(0,0,0,0.6), 0 0 0 1px rgba(255,255,255,0.06) inset, 0 2px 0 rgba(255,255,255,0.08) inset',
      transform: `translate(${x}px, ${y}px) scale(${scale}) rotateY(${tilt}deg)`, transformStyle: 'preserve-3d',
      opacity: frameOpacity, position: 'relative', flex: '0 0 auto',
    }}>
      <div style={{position: 'absolute', top: width * 0.02, left: '50%', transform: 'translateX(-50%)', width: width * 0.32, height: width * 0.055, background: '#000', borderRadius: 999, zIndex: 3}} />
      <div style={{width: '100%', height: '100%', borderRadius: width * 0.095, overflow: 'hidden', background: '#000', position: 'relative'}}>
        <Img src={staticFile(src)} style={{width: '100%', height: 'auto', display: 'block'}} />
      </div>
    </div>
  );
};

// ================= SCENE 1 =================
const ColdOpen: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const dur = S.open;

  const ringP = interpolate(frame, [8, 78], [0, 1], {...clamp, easing: outExpo});
  const corePulse = 0.5 + 0.5 * Math.sin((frame / fps) * 2.2);
  const slowSpin = (frame / fps) * 14;
  const headDelay = 24;
  const subP = sp(frame, fps, 52, 18, 110);
  const headIn = interpolate(frame, [0, dur], [0, 1], clamp);

  return (
    <BG grid={0.22} glows={<Glow color="rgba(232,154,142,0.22)" x="50%" y="46%" size={1000} opacity={0.5} />} particles={<Particles color={C.rose} />}>
      <svg style={{position: 'absolute', left: '50%', top: '44%', transform: `translate(-50%,-50%) rotate(${slowSpin}deg)`, overflow: 'visible'}} width={1000} height={1000}>
        {[0, 1, 2].map((k) => {
          const t = ringP - k * 0.12;
          const r = interpolate(t, [0, 1], [40, 430], clamp);
          const o = interpolate(t, [0, 0.15, 1], [0, 0.55 - k * 0.12, 0], clamp);
          return <circle key={k} cx={500} cy={500} r={Math.max(0, r)} fill="none" stroke={k === 0 ? C.rose : C.sage} strokeWidth={1.5} opacity={o} />;
        })}
        {/* orbiting dot */}
        <circle cx={500 + Math.cos((slowSpin * Math.PI) / 180) * 200} cy={500 + Math.sin((slowSpin * Math.PI) / 180) * 200} r={5} fill={C.sage} opacity={0.8 * interpolate(ringP, [0.6, 1], [0, 1], clamp)} />
        <circle cx={500} cy={500} r={7 + corePulse * 4} fill={C.rose} opacity={0.9} />
        <circle cx={500} cy={500} r={7 + corePulse * 4} fill={C.rose} opacity={0.25} style={{filter: 'blur(6px)'}} />
      </svg>

      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', paddingTop: 150}}>
        <div style={{maxWidth: 1550, textAlign: 'center'}}>
          <RevealLine delay={headDelay - 4} style={{marginBottom: 18}}><Eyebrow>Public beta · Android</Eyebrow></RevealLine>
          <h1 style={{fontFamily: SERIF, fontWeight: 400, fontSize: 132, lineHeight: 1.02, letterSpacing: '-0.02em', color: C.ink, margin: 0}}>
            <Kinetic text="Every cycle has a rhythm." delay={headDelay} stagger={4} accent={['rhythm.']} accentColor={C.rose} />
          </h1>
          <p style={{
            fontFamily: SANS, fontSize: 34, color: C.muted, marginTop: 30,
            opacity: interpolate(subP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(subP, [0, 1], [24, 0], clamp)}px)`,
          }}>
            <span style={{color: C.ink}}>Sakhi</span> reads <em style={{fontStyle: 'italic', color: C.ink}}>yours.</em>
          </p>
          {/* thin progress sweep along bottom for constant motion */}
          <div style={{margin: '34px auto 0', width: 260, height: 3, borderRadius: 2, background: C.line, overflow: 'hidden'}}>
            <div style={{height: '100%', width: `${interpolate(headIn, [0.35, 1], [0, 100], clamp)}%`, background: C.rose, borderRadius: 2}} />
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 2 =================
const Problem: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const dur = S.problem;
  const a = sp(frame, fps, 8, 18, 130);
  const b = sp(frame, fps, 30, 18, 130);
  const strike = interpolate(frame, [26, 46], [0, 1], {...clamp, easing: outCubic});
  const draw1 = interpolate(frame, [16, 52], [1200, 0], {...clamp, easing: outCubic});
  const draw2 = interpolate(frame, [50, 88], [1600, 0], {...clamp, easing: outCubic});

  return (
    <BG grid={0.18} glows={<Glow color="rgba(143,196,176,0.16)" x="50%" y="56%" size={1100} opacity={0.45} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center'}}>
        <div style={{textAlign: 'center', maxWidth: 1550}}>
          <h2 style={{fontFamily: SERIF, fontSize: 96, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.05, opacity: interpolate(a, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(a, [0, 1], [40, 0], clamp)}px)`}}>
            Most apps count <span style={{position: 'relative', color: C.muted}}>days
            <span style={{position: 'absolute', left: 0, top: '52%', height: 5, width: `${strike * 100}%`, background: C.roseDeep, borderRadius: 2}} /></span>.
          </h2>
          <h2 style={{fontFamily: SERIF, fontSize: 96, fontWeight: 400, color: C.rose, margin: '18px 0 0', lineHeight: 1.05, opacity: interpolate(b, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(b, [0, 1], [40, 0], clamp)}px)`}}>
            What changes is your pattern.
          </h2>
          <svg width={900} height={120} style={{marginTop: 46}} viewBox="0 0 900 120">
            <path d={'M0 70 ' + Array.from({length: 13}, (_, i) => `L${i * 75} ${i % 2 === 0 ? 70 : 78}`).join(' ')} fill="none" stroke={C.muted} strokeWidth={3} strokeDasharray={1200} strokeDashoffset={draw1} opacity={0.5} />
            <path d="M0 70 C 90 20, 150 20, 210 70 S 330 120, 420 70 S 540 20, 630 70 S 750 120, 900 70" fill="none" stroke={C.rose} strokeWidth={4} strokeDasharray={1600} strokeDashoffset={draw2} />
          </svg>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 3 =================
const Reveal: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const dur = S.reveal;
  const enter = sp(frame, fps, 6, 16, 90);
  const push = interpolate(frame, [0, dur], [0.9, 1.05], clamp);
  const tilt = interpolate(enter, [0, 1], [16, -4], clamp) + interpolate(frame, [0, dur], [0, 4], clamp);
  const nameP = sp(frame, fps, 34, 18, 120);
  const tagP = sp(frame, fps, 46, 18, 120);
  const shotPan = interpolate(frame, [0, dur], [14, -16], clamp);

  return (
    <BG grid={0.2} glows={<>
      <Glow color="rgba(232,154,142,0.22)" x="72%" y="52%" size={1000} opacity={0.5} />
      <Glow color="rgba(143,196,176,0.14)" x="30%" y="60%" size={900} opacity={0.4} />
    </>} particles={<Particles color={C.sage} count={18} />}>
      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 90, padding: '0 120px', perspective: 1800}}>
        <div style={{maxWidth: 620}}>
          <RevealLine delay={18} style={{marginBottom: 20}}><Eyebrow>Meet Sakhi</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 108, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.0, letterSpacing: '-0.02em'}}>
            <Kinetic text="Sakhi" delay={22} stagger={4} accent={['Sakhi']} accentColor={C.rose} />
          </h2>
          <p style={{fontFamily: SANS, fontSize: 30, color: C.muted, lineHeight: 1.4, marginTop: 24, opacity: interpolate(tagP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(tagP, [0, 1], [24, 0], clamp)}px)`}}>
            A calm, private period tracker. <span style={{color: C.ink}}>Your cycle. Your data. Your control.</span>
          </p>
          <div style={{display: 'flex', gap: 12, marginTop: 30, opacity: interpolate(nameP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(nameP, [0, 1], [24, 0], clamp)}px)`}}>
            {['On-device', 'No account', 'Encrypted'].map((t) => (
              <span key={t} style={{fontFamily: MONO, fontSize: 17, letterSpacing: '0.06em', color: C.ink, border: `1px solid ${C.line}`, background: C.card, padding: '9px 15px', borderRadius: 999}}>{t}</span>
            ))}
          </div>
        </div>
        <div style={{transform: `scale(${push})`, transformOrigin: 'center'}}>
          <Phone src="home_seeded.png" width={420} tilt={tilt} scale={interpolate(enter, [0, 1], [0.86, 1], clamp)} y={interpolate(enter, [0, 1], [120, 0], clamp) + shotPan} frameOpacity={interpolate(enter, [0, 1], [0, 1], clamp)} />
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 4 =================
const CHIPS = ['Flow', 'Mood', 'Energy', 'Sleep', 'Symptoms', 'Notes'];

const LogScreen: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const phoneP = sp(frame, fps, 4, 18, 100);
  const slide = interpolate(phoneP, [0, 1], [-70, 0], clamp);
  const titleP = sp(frame, fps, 14, 18, 120);

  return (
    <BG grid={0.18} glows={<Glow color="rgba(232,154,142,0.18)" x="26%" y="52%" size={900} opacity={0.45} />}>
      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 100, padding: '0 120px'}}>
        <div style={{transform: `translateX(${slide}px)`, opacity: interpolate(phoneP, [0, 1], [0, 1], clamp)}}>
          <Phone src="log_seeded.png" width={360} tilt={-5} />
        </div>
        <div style={{maxWidth: 700}}>
          <RevealLine delay={12} style={{marginBottom: 18}}><Eyebrow color={C.sage}>Daily log</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 88, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03}}>
            <Kinetic text="Log in seconds." delay={16} stagger={4} accent={['seconds.']} accentColor={C.sage} />
          </h2>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, marginTop: 18, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>One tap for flow. Tap what's true. Skip what isn't.</p>
          <div style={{display: 'flex', flexWrap: 'wrap', gap: 14, marginTop: 34, maxWidth: 560}}>
            {CHIPS.map((chip, i) => {
              const p = sp(frame, fps, 30 + i * 5, 16, 140);
              return (
                <div key={chip} style={{
                  display: 'flex', alignItems: 'center', gap: 10, fontFamily: SANS, fontSize: 24, color: C.ink,
                  background: C.card, border: `1px solid ${C.line}`, borderRadius: 999, padding: '12px 20px',
                  opacity: interpolate(p, [0, 1], [0, 1], clamp),
                  transform: `translateY(${interpolate(p, [0, 1], [26, 0], clamp)}px) scale(${interpolate(p, [0, 1], [0.9, 1], clamp)})`,
                }}>
                  <span style={{width: 8, height: 8, borderRadius: '50%', background: C.rose, opacity: interpolate(p, [0.55, 1], [0, 1], clamp)}} />
                  {chip}
                </div>
              );
            })}
          </div>
          <div style={{marginTop: 30, fontFamily: MONO, fontSize: 17, color: C.sage, letterSpacing: '0.04em', opacity: interpolate(sp(frame, fps, 62, 18, 120), [0, 1], [0, 1], clamp)}}>+ optional notes · no required fields</div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 5 =================
const PHASES = [
  {name: 'Menstrual', color: C.rose},
  {name: 'Follicular', color: C.sage},
  {name: 'Ovulatory', color: C.gold},
  {name: 'Luteal', color: C.lavender},
];

const CalendarScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const phoneP = sp(frame, fps, 4, 18, 100);
  const slide = interpolate(phoneP, [0, 1], [80, 0], clamp);
  const titleP = sp(frame, fps, 12, 18, 120);
  const wash = interpolate(frame, [24, 84], [0, 1], {...clamp, easing: inOutCubic});
  const cells = Array.from({length: 35}, (_, i) => i);

  return (
    <BG grid={0.18} glows={<Glow color="rgba(183,166,224,0.16)" x="74%" y="52%" size={950} opacity={0.45} />}>
      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 90, padding: '0 120px'}}>
        <div style={{maxWidth: 640}}>
          <RevealLine delay={10} style={{marginBottom: 18}}><Eyebrow color={C.lavender}>Calendar</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 88, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03}}>
            <Kinetic text="Phases, not just a period dot." delay={14} stagger={3} accent={['phases,']} accentColor={C.lavender} />
          </h2>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, marginTop: 18, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>See the whole month. Know which phase you're in. Spot what repeats.</p>
          <div style={{display: 'flex', gap: 18, marginTop: 30, flexWrap: 'wrap'}}>
            {PHASES.map((ph, i) => (
              <div key={ph.name} style={{display: 'flex', alignItems: 'center', gap: 9, fontFamily: SANS, fontSize: 22, color: C.ink, opacity: interpolate(sp(frame, fps, 40 + i * 5, 18, 120), [0, 1], [0, 1], clamp)}}>
                <span style={{width: 14, height: 14, borderRadius: 4, background: ph.color}} />{ph.name}
              </div>
            ))}
          </div>
        </div>

        <div style={{display: 'flex', alignItems: 'center', gap: 36, transform: `translateX(${slide}px)`, opacity: interpolate(phoneP, [0, 1], [0, 1], clamp)}}>
          <Phone src="calendar_seeded.png" width={300} tilt={5} />
          <div style={{display: 'grid', gridTemplateColumns: 'repeat(7, 46px)', gridAutoRows: '46px', gap: 8}}>
            {cells.map((i) => {
              const order = Math.floor(i / 7) + (i % 7);
              const appear = interpolate(sp(frame, fps, 18 + order * 1.5, 18, 120), [0, 1], [0, 1], clamp);
              let bg = C.card;
              if (i >= 1 && i <= 4) bg = `color-mix(in srgb, ${C.rose} 55%, ${C.card})`;
              else if (i >= 5 && i <= 12) bg = `color-mix(in srgb, ${C.sage} 45%, ${C.card})`;
              else if (i >= 13 && i <= 15) bg = `color-mix(in srgb, ${C.gold} 45%, ${C.card})`;
              else if (i >= 16) bg = `color-mix(in srgb, ${C.lavender} 32%, ${C.card})`;
              const swept = interpolate(wash, [i / 35 - 0.05, i / 35 + 0.05], [0, 1], clamp);
              return <div key={i} style={{borderRadius: 8, background: bg, border: `1px solid ${C.line}`, opacity: appear * (0.45 + 0.55 * swept), transform: `scale(${interpolate(appear, [0, 1], [0.7, 1], clamp)})`}} />;
            })}
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 6 =================
const STATS = [
  {label: 'Average cycle', value: 28 as number | null, suffix: 'days', color: C.ink},
  {label: 'Average period', value: 4 as number | null, suffix: 'days', color: C.rose},
  {label: 'Regularity', value: null as number | null, suffix: 'Very regular', color: C.sage},
];
const SPARK = [28, 27, 29, 28, 28, 30, 28, 28];

const InsightsScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 8, 18, 120);

  const pts = SPARK.map((v, i) => {
    const x = (i / (SPARK.length - 1)) * 640;
    const y = 110 - ((v - 27) / 3) * 80;
    return `${x},${y}`;
  });
  const sparkDraw = interpolate(frame, [40, 100], [1400, 0], {...clamp, easing: outCubic});

  return (
    <BG grid={0.18} glows={<Glow color="rgba(143,196,176,0.18)" x="50%" y="58%" size={1000} opacity={0.45} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 130px'}}>
        <div style={{width: '100%', maxWidth: 1400}}>
          <RevealLine delay={6} style={{marginBottom: 16}}><Eyebrow color={C.sage}>Insights</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 84, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03}}>
            <Kinetic text="Your numbers, made readable." delay={10} stagger={3} accent={['readable.']} accentColor={C.sage} />
          </h2>
          <p style={{fontFamily: SANS, fontSize: 26, color: C.muted, marginTop: 16, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>Computed on your device. Nothing leaves it.</p>

          <div style={{display: 'flex', gap: 26, marginTop: 44}}>
            {STATS.map((st, i) => {
              const p = sp(frame, fps, 30 + i * 8, 18, 110);
              const numFrame = Math.max(0, frame - (30 + i * 8));
              const val = st.value === null ? null : Math.round(interpolate(numFrame, [0, 34], [0, st.value], {...clamp, easing: outCubic}));
              return (
                <div key={st.label} style={{flex: 1, background: C.card, border: `1px solid ${C.line}`, borderRadius: 18, padding: '30px 30px', opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [34, 0], clamp)}px)`}}>
                  <div style={{fontFamily: MONO, fontSize: 16, letterSpacing: '0.14em', textTransform: 'uppercase', color: C.muted}}>{st.label}</div>
                  <div style={{fontFamily: SANS, fontSize: 72, fontWeight: 600, color: st.color, marginTop: 12, lineHeight: 1}}>
                    {st.value === null ? st.suffix : (<>{val}<span style={{fontSize: 30, color: C.muted, fontWeight: 500}}> {st.suffix}</span></>)}
                  </div>
                </div>
              );
            })}
          </div>

          <svg width={640} height={140} style={{marginTop: 34, overflow: 'visible'}} viewBox="0 0 640 140">
            <polyline points={pts.join(' ')} fill="none" stroke={C.sage} strokeWidth={4} strokeLinecap="round" strokeLinejoin="round" strokeDasharray={1400} strokeDashoffset={sparkDraw} />
          </svg>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 7: Cycle Echo =================
const ECHO_LINES = [
  'How today compares with your own past days.',
  'Not a guess. Not a population average.',
  'Every insight shows the evidence behind it.',
];

const CycleEchoScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const wordP = sp(frame, fps, 14, 20, 90);
  const subP = sp(frame, fps, 30, 18, 110);

  const rings = Array.from({length: 5}, (_, k) => {
    const phase = ((frame / fps) * 0.4 + k * 0.5) % 1;
    return {r: 60 + phase * 360, o: (1 - phase) * 0.4, k};
  });
  const scanAngle = (frame / fps) * 90;

  return (
    <BG grid={0.16} size={72} glows={<>
      <Glow color="rgba(232,154,142,0.24)" x="28%" y="52%" size={1000} opacity={0.5} />
      <Glow color="rgba(183,166,224,0.16)" x="72%" y="55%" size={900} opacity={0.4} />
    </>}>
      <svg style={{position: 'absolute', left: '28%', top: '50%', transform: 'translate(-50%,-50%)', overflow: 'visible'}} width={900} height={900}>
        {rings.map(({r, o, k}) => (<circle key={k} cx={450} cy={450} r={r} fill="none" stroke={k % 2 === 0 ? C.rose : C.lavender} strokeWidth={1.5} opacity={o} />))}
        <circle cx={450} cy={450} r={58} fill="none" stroke={C.rose} strokeWidth={3} opacity={0.9} />
        <line x1={450} y1={450} x2={450 + Math.cos((scanAngle * Math.PI) / 180) * 380} y2={450 + Math.sin((scanAngle * Math.PI) / 180) * 380} stroke={C.rose} strokeWidth={1.5} opacity={0.4} />
        <circle cx={450} cy={450} r={10} fill={C.rose} />
      </svg>

      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'flex-end', paddingRight: 120}}>
        <div style={{maxWidth: 820, textAlign: 'right'}}>
          <div style={{opacity: interpolate(subP, [0, 1], [0, 1], clamp), marginBottom: 18}}><Eyebrow color={C.rose}>The feature that sets Sakhi apart</Eyebrow></div>
          <h2 style={{fontFamily: SANS, fontSize: 132, fontWeight: 700, letterSpacing: '0.01em', color: C.ink, margin: 0, lineHeight: 0.98, opacity: interpolate(wordP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(wordP, [0, 1], [50, 0], clamp)}px) scale(${interpolate(wordP, [0, 1], [0.94, 1], clamp)})`}}>
            CYCLE<span style={{color: C.rose}}>ECHO</span>
          </h2>
          <p style={{fontFamily: SERIF, fontSize: 40, fontStyle: 'italic', color: C.muted, marginTop: 14}}>See how today echoes your own history.</p>
          <div style={{marginTop: 30, display: 'flex', flexDirection: 'column', gap: 14, alignItems: 'flex-end'}}>
            {ECHO_LINES.map((line, i) => {
              const p = sp(frame, fps, 50 + i * 9, 18, 110);
              return (
                <div key={line} style={{fontFamily: SANS, fontSize: 25, color: C.ink, background: C.card, border: `1px solid ${C.line}`, borderRight: `3px solid ${i === 0 ? C.rose : C.lavender}`, borderRadius: 12, padding: '13px 20px', maxWidth: 620, opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateX(${interpolate(p, [0, 1], [40, 0], clamp)}px)`}}>{line}</div>
              );
            })}
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 8 =================
const PRIV = [
  'Encrypted on-device database',
  'No account · no cloud sync · no ads',
  'Optional PIN lock + biometrics',
  'No analytics on your health data',
];

const PrivacyScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 8, 20, 100);
  const shieldDraw = interpolate(frame, [10, 46], [300, 0], {...clamp, easing: outCubic});
  const lockP = sp(frame, fps, 40, 16, 120);

  return (
    <BG grid={0.14} size={80} glows={<Glow color="rgba(143,196,176,0.14)" x="50%" y="48%" size={1100} opacity={0.4} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 150px'}}>
        <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', maxWidth: 1100}}>
          <svg width={150} height={170} viewBox="0 0 100 114" style={{marginBottom: 8}}>
            <path d="M50 4 L92 18 V52 C92 80 74 100 50 110 C26 100 8 80 8 52 V18 Z" fill="none" stroke={C.sage} strokeWidth={4} strokeLinejoin="round" strokeDasharray={300} strokeDashoffset={shieldDraw} />
            <path d="M32 56 L46 70 L70 42" fill="none" stroke={C.rose} strokeWidth={6} strokeLinecap="round" strokeLinejoin="round" strokeDasharray={120} strokeDashoffset={120 * (1 - interpolate(frame, [40, 60], [0, 1], clamp))} opacity={interpolate(lockP, [0, 1], [0, 1], clamp)} />
          </svg>
          <h2 style={{fontFamily: SERIF, fontSize: 104, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.02, opacity: interpolate(titleP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(titleP, [0, 1], [40, 0], clamp)}px)`}}>
            On your <span style={{color: C.sage}}>device.</span>
          </h2>
          <p style={{fontFamily: SANS, fontSize: 30, color: C.muted, marginTop: 18, maxWidth: 820}}>Sakhi has no server. There is nothing to send.</p>
          <div style={{display: 'flex', flexWrap: 'wrap', gap: 16, justifyContent: 'center', marginTop: 36}}>
            {PRIV.map((t, i) => {
              const p = sp(frame, fps, 34 + i * 7, 18, 110);
              return <div key={t} style={{fontFamily: SANS, fontSize: 23, color: C.ink, background: C.card, border: `1px solid ${C.line}`, borderRadius: 999, padding: '12px 22px', opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [22, 0], clamp)}px)`}}>{t}</div>;
            })}
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 9 =================
const PartnerScene: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 8, 18, 120);
  const a = sp(frame, fps, 16, 18, 100);
  const b = sp(frame, fps, 22, 18, 100);
  const link = interpolate(frame, [34, 58], [0, 1], {...clamp, easing: inOutCubic});

  return (
    <BG grid={0.18} glows={<Glow color="rgba(232,154,142,0.18)" x="50%" y="52%" size={1000} opacity={0.45} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', gap: 36, flexDirection: 'column'}}>
        <RevealLine delay={4} style={{marginBottom: 4}}><Eyebrow color={C.rose}>Partner mode</Eyebrow></RevealLine>
        <h2 style={{fontFamily: SERIF, fontSize: 84, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03, textAlign: 'center'}}>
          <Kinetic text="Share only what you choose." delay={8} stagger={3} accent={['only']} accentColor={C.rose} />
        </h2>
        <div style={{display: 'flex', alignItems: 'center', gap: 30, marginTop: 10}}>
          <div style={{transform: `translateX(${interpolate(a, [0, 1], [-60, 0], clamp)}px)`, opacity: interpolate(a, [0, 1], [0, 1], clamp)}}><Phone src="partner_fixed.png" width={250} tilt={7} /></div>
          <svg width={200} height={40} style={{overflow: 'visible'}}>
            <line x1={0} y1={20} x2={200} y2={20} stroke={C.line} strokeWidth={2} />
            <line x1={0} y1={20} x2={200 * link} y2={20} stroke={C.rose} strokeWidth={3} strokeLinecap="round" />
            <circle cx={200 * link} cy={20} r={5} fill={C.rose} opacity={link > 0.02 ? 1 : 0} />
          </svg>
          <div style={{transform: `translateX(${interpolate(b, [0, 1], [60, 0], clamp)}px)`, opacity: interpolate(b, [0, 1], [0, 1], clamp)}}><Phone src="partner_mirror.png" width={250} tilt={-7} /></div>
        </div>
        <p style={{fontFamily: SANS, fontSize: 25, color: C.muted, textAlign: 'center', maxWidth: 880, marginTop: 8, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>
          Pair with a one-time code. Share a derived summary only. Revoke any time. <span style={{color: C.ink}}>No health detail is ever sent.</span>
        </p>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 10 =================
const EndCard: React.FC = () => {
  const frame = useCurrentFrame();
  const {fps} = useVideoConfig();
  const logoP = sp(frame, fps, 6, 18, 90);
  const nameP = sp(frame, fps, 20, 20, 100);
  const subP = sp(frame, fps, 34, 18, 110);
  const ctaP = sp(frame, fps, 48, 18, 110);
  const ring = interpolate(frame, [6, 46], [0, 1], {...clamp, easing: outExpo});

  return (
    <BG grid={0.14} glows={<Glow color="rgba(232,154,142,0.2)" x="50%" y="44%" size={1000} opacity={0.5} />} particles={<Particles color={C.rose} count={20} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center'}}>
        <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center'}}>
          <div style={{position: 'relative', width: 176, height: 176, marginBottom: 30}}>
            <svg style={{position: 'absolute', inset: -28, overflow: 'visible'}} width={232} height={232}>
              <circle cx={116} cy={116} r={108 * ring + 4} fill="none" stroke={C.rose} strokeWidth={2} opacity={interpolate(ring, [0, 0.5, 1], [0, 0.5, 0], clamp)} />
            </svg>
            <Img src={staticFile('app-icon.png')} style={{width: 176, height: 176, borderRadius: 40, opacity: interpolate(logoP, [0, 1], [0, 1], clamp), transform: `scale(${interpolate(logoP, [0, 1], [0.7, 1], clamp)})`, boxShadow: '0 30px 70px rgba(0,0,0,0.55)'}} />
          </div>
          <h1 style={{fontFamily: SERIF, fontSize: 128, fontWeight: 400, letterSpacing: '0.01em', color: C.ink, margin: 0, lineHeight: 1, opacity: interpolate(nameP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(nameP, [0, 1], [30, 0], clamp)}px)`}}>Sakhi</h1>
          <div style={{marginTop: 18, opacity: interpolate(subP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(subP, [0, 1], [20, 0], clamp)}px)`}}><Eyebrow color={C.rose}>Public beta · Android</Eyebrow></div>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, marginTop: 22, maxWidth: 900, opacity: interpolate(ctaP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(ctaP, [0, 1], [20, 0], clamp)}px)`}}>
            A calm, private period tracker. <span style={{color: C.ink}}>Sideload the beta APK. No account. No cloud.</span>
          </p>
          <div style={{marginTop: 30, fontFamily: MONO, fontSize: 17, color: C.muted, letterSpacing: '0.05em', opacity: interpolate(ctaP, [0, 1], [0, 1], clamp)}}>Not medical advice · not a store release</div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= sequencing =================
type Scene = {key: string; dur: number; el: React.FC};

const SCENES: Scene[] = [
  {key: 'open', dur: S.open, el: ColdOpen},
  {key: 'problem', dur: S.problem, el: Problem},
  {key: 'reveal', dur: S.reveal, el: Reveal},
  {key: 'log', dur: S.log, el: LogScreen},
  {key: 'calendar', dur: S.calendar, el: CalendarScene},
  {key: 'insights', dur: S.insights, el: InsightsScene},
  {key: 'echo', dur: S.echo, el: CycleEchoScene},
  {key: 'privacy', dur: S.privacy, el: PrivacyScene},
  {key: 'partner', dur: S.partner, el: PartnerScene},
  {key: 'end', dur: S.end, el: EndCard},
];

export const SakhiLaunch: React.FC = () => {
  return (
    <AbsoluteFill style={{background: C.black, fontFamily: SANS}}>
      <TransitionSeries>
        {SCENES.map((s, i) => {
          const El = s.el;
          return (
            <React.Fragment key={s.key}>
              <TransitionSeries.Sequence durationInFrames={s.dur} name={s.key}>
                <El />
              </TransitionSeries.Sequence>
              {i < SCENES.length - 1 && (
                <TransitionSeries.Transition
                  presentation={fade()}
                  timing={linearTiming({durationInFrames: XF})}
                />
              )}
            </React.Fragment>
          );
        })}
      </TransitionSeries>
    </AbsoluteFill>
  );
};
