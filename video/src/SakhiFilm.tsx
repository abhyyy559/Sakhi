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

// ---- palette (app; true-black; rose/sage/lavender/gold) ----
const C = {
  black: '#000000', ink: '#F5F2EE', muted: '#9A948C', line: '#2A2622',
  card: '#151311', rose: '#E89A8E', roseDeep: '#C56A5C', sage: '#8FC4B0',
  gold: '#E6C07A', lavender: '#B7A6E0',
};

const SANS = '"Bahnschrift","Segoe UI Variable Display","Segoe UI",system-ui,sans-serif';
const SERIF = 'Georgia,"Iowan Old Style","Times New Roman",serif';
const MONO = '"Cascadia Code",Consolas,"SF Mono",ui-monospace,monospace';

// ---- scene lengths (frames @30fps) ----
const S = {
  problem: 150,
  stats: 190,
  solution: 140,
  proposed: 140,
  project: 160,
  log: 130,
  calendar: 130,
  insights: 130,
  echo: 165,
  privacy: 145,
  partner: 115,
  end: 140,
} as const;

const XF = 14;

const sceneList = Object.values(S);
export const DURATION_IN_FRAMES = sceneList.reduce((a, b) => a + b, 0) - (sceneList.length - 1) * XF;

// ---------- motion ----------
const clamp = {extrapolateLeft: 'clamp' as const, extrapolateRight: 'clamp' as const};
const outCubic = Easing.out(Easing.cubic);
const outExpo = Easing.out(Easing.exp);
const inOutCubic = Easing.inOut(Easing.cubic);

function sp(frame: number, fps: number, delay: number, damping = 14, stiffness = 120, mass = 1) {
  return spring({frame: frame - delay, fps, config: {damping, stiffness, mass}});
}

// ---------- persistent background ----------
const Grid: React.FC<{color?: string; opacity?: number; size?: number}> = ({color = C.line, opacity = 0.35, size = 64}) => (
  <AbsoluteFill style={{
    backgroundImage: `linear-gradient(${color} 1px, transparent 1px), linear-gradient(90deg, ${color} 1px, transparent 1px)`,
    backgroundSize: `${size}px ${size}px`, opacity,
    maskImage: 'radial-gradient(ellipse 80% 80% at 50% 45%, #000 30%, transparent 100%)',
    WebkitMaskImage: 'radial-gradient(ellipse 80% 80% at 50% 45%, #000 30%, transparent 100%)',
  }} />
);

const Glow: React.FC<{color: string; x: string; y: string; size?: number; opacity?: number}> = ({color, x, y, size = 900, opacity = 0.5}) => (
  <div style={{position: 'absolute', left: x, top: y, width: size, height: size, transform: 'translate(-50%,-50%)', borderRadius: '50%', background: `radial-gradient(circle, ${color} 0%, transparent 62%)`, filter: 'blur(46px)', opacity, pointerEvents: 'none'}} />
);

const Particles: React.FC<{count?: number; color?: string}> = ({count = 30, color = C.rose}) => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  return (
    <AbsoluteFill style={{pointerEvents: 'none'}}>
      {Array.from({length: count}, (_, i) => {
        const seedX = (i * 97) % 100; const seedY = (i * 53) % 100;
        const drift = Math.sin((frame / fps + i * 1.7) * 0.5) * 30;
        const driftY = Math.cos((frame / fps + i * 2.3) * 0.4) * 24;
        const tw = 0.22 + 0.5 * (0.5 + 0.5 * Math.sin((frame / fps) * 1.1 + i));
        return <div key={i} style={{position: 'absolute', left: `${seedX}%`, top: `${seedY}%`, width: i % 3 === 0 ? 3 : 2, height: i % 3 === 0 ? 3 : 2, borderRadius: '50%', background: color, opacity: tw, transform: `translate(${drift}px, ${driftY}px)`}} />;
      })}
    </AbsoluteFill>
  );
};

// film grain + vignette = professional texture
const GRAIN_URI = "data:image/svg+xml;utf8," + encodeURIComponent(
  `<svg xmlns='http://www.w3.org/2000/svg' width='200' height='200'><filter id='n'><feTurbulence type='fractalNoise' baseFrequency='0.9' numOctaves='2' stitchTiles='stitch'/><feColorMatrix type='saturate' values='0'/></filter><rect width='100%' height='100%' filter='url(#n)' opacity='0.5'/></svg>`
);

const Texture: React.FC = () => (
  <>
    <AbsoluteFill style={{pointerEvents: 'none', mixBlendMode: 'overlay', opacity: 0.05, backgroundImage: `url("${GRAIN_URI}")`, backgroundSize: '200px 200px'}} />
    <AbsoluteFill style={{pointerEvents: 'none', background: 'radial-gradient(ellipse 90% 80% at 50% 50%, transparent 55%, rgba(0,0,0,0.55) 100%)'}} />
  </>
);

const BG: React.FC<{children: React.ReactNode; grid?: number; glows?: React.ReactNode; particles?: React.ReactNode; size?: number}> =
  ({children, grid = 0.2, glows, particles, size = 64}) => (
    <AbsoluteFill style={{background: C.black, fontFamily: SANS, overflow: 'hidden'}}>
      <Grid opacity={grid} size={size} />
      {glows}{particles}
      {children}
      <Texture />
    </AbsoluteFill>
  );

// ---------- kinetic typography ----------
const Kinetic: React.FC<{text: string; delay?: number; stagger?: number; style?: React.CSSProperties; accent?: string[]; accentColor?: string}> =
  ({text, delay = 0, stagger = 3, style, accent = [], accentColor = C.rose}) => {
    const frame = useCurrentFrame(); const {fps} = useVideoConfig();
    return (
      <span style={{display: 'inline-block', ...style}}>
        {text.split(' ').map((tok, i) => {
          const p = sp(frame, fps, delay + i * stagger, 16, 150);
          const clean = tok.replace(/[.,!?]/g, '').toLowerCase();
          const isAccent = accent.map((a) => a.toLowerCase()).includes(clean);
          return (
            <span key={i} style={{display: 'inline-block', opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [48, 0], clamp)}px)`, filter: `blur(${interpolate(p, [0, 1], [14, 0], clamp)}px)`, color: isAccent ? accentColor : undefined, marginRight: '0.28em'}}>{tok}</span>
          );
        })}
      </span>
    );
  };

const RevealLine: React.FC<{children: React.ReactNode; delay?: number; style?: React.CSSProperties}> = ({children, delay = 0, style}) => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const p = sp(frame, fps, delay, 18, 120);
  return <div style={{overflow: 'hidden', ...style}}><div style={{transform: `translateY(${interpolate(p, [0, 1], [110, 0], clamp)}%)`, opacity: interpolate(p, [0, 0.4], [0, 1], clamp)}}>{children}</div></div>;
};

const Eyebrow: React.FC<{children: React.ReactNode; color?: string}> = ({children, color = C.rose}) => (
  <div style={{fontFamily: MONO, fontSize: 20, letterSpacing: '0.32em', textTransform: 'uppercase', color, fontWeight: 600}}>{children}</div>
);

// ---------- REAL 3D PHONE ----------
const Phone3D: React.FC<{
  src: string; width?: number; yaw?: number; pitch?: number; scale?: number; bob?: boolean; ripple?: boolean;
}> = ({src, width = 420, yaw = -12, pitch = 5, scale = 1, bob = true, ripple = true}) => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const t = frame / fps;
  const height = Math.round(width * 2.12);
  const depth = Math.max(6, width * 0.035);

  const orbitY = yaw + Math.sin(t * 0.5) * 5.5;
  const orbitX = pitch + Math.cos(t * 0.42) * 2.5;
  const floatY = bob ? Math.sin(t * 1.05) * 9 : 0;
  const breathe = scale + Math.sin(t * 0.55) * 0.012;
  const shadowScale = 1 - Math.sin(t * 1.05) * 0.05;

  const sweep = (t * 0.5) % 1;
  const sheenPos = interpolate(sweep, [0, 0.5, 1], [-40, 140, -40], clamp);
  const scanY = interpolate((t * 0.35) % 1, [0, 1], [-10, 110], clamp);

  const rippleT = (t * 1.4) % 2;
  const rippleScale = interpolate(rippleT, [0, 0.6], [0, 1], clamp);
  const rippleOpacity = interpolate(rippleT, [0, 0.1, 0.6], [0, 0.5, 0], clamp);

  const sideW = depth;
  const radius = width * 0.11;

  return (
    <div style={{position: 'relative', width, height, perspective: 2400, perspectiveOrigin: '50% 42%'}}>
      {/* contact shadow */}
      <div style={{
        position: 'absolute', left: '50%', bottom: -depth * 2, width: width * 0.9, height: depth * 3,
        transform: `translateX(-50%) scale(${shadowScale})`, borderRadius: '50%',
        background: 'radial-gradient(ellipse, rgba(0,0,0,0.55) 0%, transparent 70%)', filter: 'blur(8px)',
      }} />
      {/* 3D body */}
      <div style={{
        position: 'absolute', inset: 0, transformStyle: 'preserve-3d',
        transform: `translateY(${floatY}px) rotateX(${orbitX}deg) rotateY(${orbitY}deg) scale(${breathe})`,
      }}>
        {/* back */}
        <div style={{position: 'absolute', inset: 0, borderRadius: radius, background: '#0c0b0a', transform: `translateZ(${-depth}px)`, boxShadow: 'inset 0 0 0 1px rgba(255,255,255,0.05)'}} />
        {/* right side */}
        <div style={{position: 'absolute', top: 0, bottom: 0, right: -sideW, width: sideW, background: 'linear-gradient(180deg,#1c1a18,#0c0b0a)', transformOrigin: 'left center', transform: `rotateY(90deg)`, borderRadius: 2}} />
        {/* left side */}
        <div style={{position: 'absolute', top: 0, bottom: 0, left: -sideW, width: sideW, background: 'linear-gradient(180deg,#151311,#0a0908)', transformOrigin: 'right center', transform: `rotateY(-90deg)`, borderRadius: 2}} />
        {/* bottom edge */}
        <div style={{position: 'absolute', left: 0, right: 0, bottom: -sideW, height: sideW, background: '#0c0b0a', transformOrigin: 'top center', transform: `rotateX(-90deg)`, borderRadius: 2}} />
        {/* front frame */}
        <div style={{
          position: 'absolute', inset: 0, borderRadius: radius, transform: `translateZ(${depth}px)`, padding: width * 0.022,
          background: 'linear-gradient(150deg,#2a2724,#0e0d0c 60%,#1c1a18)',
          boxShadow: '0 70px 130px rgba(0,0,0,0.62), inset 0 0 0 1px rgba(255,255,255,0.07), inset 0 2px 0 rgba(255,255,255,0.09)',
        }}>
          {/* notch */}
          <div style={{position: 'absolute', top: width * 0.02, left: '50%', transform: 'translateX(-50%)', width: width * 0.32, height: width * 0.052, background: '#000', borderRadius: 999, zIndex: 4}} />
          {/* screen */}
          <div style={{position: 'relative', width: '100%', height: '100%', borderRadius: width * 0.09, overflow: 'hidden', background: '#000'}}>
            <Img src={staticFile(src)} style={{width: '100%', height: 'auto', display: 'block'}} />
            {/* moving sheen */}
            <div style={{position: 'absolute', inset: 0, background: `linear-gradient(105deg, transparent ${sheenPos - 18}%, rgba(255,255,255,0.10) ${sheenPos}%, transparent ${sheenPos + 18}%)`, pointerEvents: 'none'}} />
            {/* scan line */}
            <div style={{position: 'absolute', left: 0, right: 0, top: `${scanY}%`, height: 40, background: 'linear-gradient(180deg, transparent, rgba(232,154,142,0.10), transparent)', pointerEvents: 'none'}} />
            {/* top scan bar */}
            <div style={{position: 'absolute', top: 0, left: 0, right: 0, height: 2, background: `linear-gradient(90deg, transparent, ${C.rose}, transparent)`, opacity: 0.5, pointerEvents: 'none'}} />
            {/* tap ripple */}
            {ripple && (
              <div style={{position: 'absolute', left: '50%', top: '62%', width: 90, height: 90, marginLeft: -45, marginTop: -45, borderRadius: '50%', border: `2px solid ${C.rose}`, opacity: rippleOpacity, transform: `scale(${rippleScale})`, pointerEvents: 'none'}} />
            )}
          </div>
        </div>
      </div>
    </div>
  );
};

// ---------- stat card ----------
const StatCard: React.FC<{label: string; value: string; num?: number; numPrefix?: string; numSuffix?: string; sub?: string; color?: string; delay?: number}> =
  ({label, value, num, numPrefix = '', numSuffix = '', sub, color = C.ink, delay = 0}) => {
    const frame = useCurrentFrame(); const {fps} = useVideoConfig();
    const p = sp(frame, fps, delay, 18, 110);
    const numFrame = Math.max(0, frame - delay);
    const shown = num === undefined ? null : Math.round(interpolate(numFrame, [0, 36], [0, num], {...clamp, easing: outCubic}));
    const pop = interpolate(sp(frame, fps, delay, 12, 170), [0, 1], [0.7, 1], clamp);
    return (
      <div style={{flex: 1, background: C.card, border: `1px solid ${C.line}`, borderRadius: 18, padding: '26px 26px', opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [34, 0], clamp)}px) scale(${interpolate(pop, [0.7, 1], [0.97, 1], clamp)})`}}>
        <div style={{fontFamily: MONO, fontSize: 15, letterSpacing: '0.14em', textTransform: 'uppercase', color: C.muted}}>{label}</div>
        <div style={{fontFamily: SANS, fontSize: 64, fontWeight: 700, color, marginTop: 12, lineHeight: 1, letterSpacing: '-0.02em'}}>
          {num === undefined ? value : `${numPrefix}${formatNum(shown ?? 0)}${numSuffix}`}
        </div>
        {sub && <div style={{fontFamily: SANS, fontSize: 20, color: C.muted, marginTop: 10}}>{sub}</div>}
      </div>
    );
  };

function formatNum(n: number): string {
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(n % 1_000_000 === 0 ? 0 : 1)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(n % 1000 === 0 ? 0 : 1)}K`;
  return `${n}`;
}

// ================= SCENE 1: PROBLEM STATEMENT =================
const ProblemStatement: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const a = sp(frame, fps, 6, 18, 120); const b = sp(frame, fps, 22, 18, 120); const c = sp(frame, fps, 44, 18, 120);
  return (
    <BG grid={0.2} glows={<Glow color="rgba(232,154,142,0.18)" x="50%" y="50%" size={1100} opacity={0.45} />} particles={<Particles color={C.roseDeep} count={20} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 160px'}}>
        <div style={{textAlign: 'center', maxWidth: 1500}}>
          <div style={{opacity: interpolate(a, [0, 1], [0, 1], clamp), marginBottom: 22}}><Eyebrow color={C.rose}>The problem</Eyebrow></div>
          <h1 style={{fontFamily: SERIF, fontSize: 96, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.04}}>
            <Kinetic text="Women's health is tracked too little, understood too late." delay={10} stagger={3} accent={['late.']} accentColor={C.rose} />
          </h1>
          <p style={{fontFamily: SANS, fontSize: 30, color: C.muted, marginTop: 30, lineHeight: 1.45, opacity: interpolate(b, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(b, [0, 1], [26, 0], clamp)}px)`}}>
            Basic cycle data isn't collected. Pain is dismissed. Access is uneven. And the people it affects are rarely the ones holding the records.
          </p>
          <div style={{marginTop: 34, fontFamily: MONO, fontSize: 22, color: C.rose, letterSpacing: '0.04em', opacity: interpolate(c, [0, 1], [0, 1], clamp)}}>
            What we're looking for: a way to <span style={{color: C.ink}}>track, understand, and own your own health data</span> — privately.
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 2: REAL NUMBERS =================
const ProblemStats: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 6, 18, 120);
  return (
    <BG grid={0.16} glows={<Glow color="rgba(232,154,142,0.2)" x="50%" y="50%" size={1200} opacity={0.4} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 120px'}}>
        <div style={{width: '100%', maxWidth: 1500}}>
          <RevealLine delay={4} style={{marginBottom: 14}}><Eyebrow color={C.rose}>By the numbers · real, sourced</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 60, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.06, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>
            The scale of women's health — and who's <span style={{color: C.rose}}>not</span> counted.
          </h2>

          {/* row 1 */}
          <div style={{display: 'flex', gap: 22, marginTop: 30}}>
            <StatCard label="Period pain (dysmenorrhea)" num={7} numSuffix=" in 10" value="" sub="women; widely unrecognized & untreated" color={C.rose} delay={14} />
            <StatCard label="Breast cancer · new cases 2022" num={2300000} numPrefix="~" value="" sub="most common cancer in women" color={C.ink} delay={22} />
            <StatCard label="Breast-cancer casualties · 2022" num={666000} numPrefix="~" value="" sub="leading cause of cancer death in women" color={C.rose} delay={30} />
          </div>

          {/* row 2 */}
          <div style={{display: 'flex', gap: 22, marginTop: 22}}>
            <StatCard label="Women diagnosed in a lifetime" num={1} numSuffix=" in 20" value="" sub="breast cancer, worldwide" color={C.ink} delay={40} />
            <StatCard label="Lower-income countries" value="33.8% of deaths" sub="but only 20.2% of cases — gaps in access to info & care" color={C.rose} delay={48} />
            <StatCard label="Period poverty" value="~500M of ~800M" sub="people who menstruate; 1 in 3 miss work / school" color={C.sage} delay={56} />
          </div>

          <div style={{marginTop: 26, fontFamily: MONO, fontSize: 16, color: C.muted, letterSpacing: '0.03em'}}>
            Sources: IARC GLOBOCAN 2022 · WHO · IARC 2025 · NICE · worldwide meta-analyses (dysmenorrhea) · period-poverty research.{' '}
            <span style={{color: C.ink}}>Stats on women's health generally — not a claim about any app.</span>
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 3: SOLUTION =================
const Solution: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 6, 18, 120);
  const steps = [
    'Track what actually changes.',
    'Understand your own pattern — not a population average.',
    'Keep it private, on your device.',
    'Give you — and your clinician — honest data.',
  ];
  return (
    <BG grid={0.18} glows={<Glow color="rgba(143,196,176,0.18)" x="50%" y="52%" size={1100} opacity={0.45} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 160px'}}>
        <div style={{maxWidth: 1400, textAlign: 'center'}}>
          <RevealLine delay={4} style={{marginBottom: 18}}><Eyebrow color={C.sage}>The solution</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 88, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.04}}>
            <Kinetic text="Better tracking. Better understanding. You in control." delay={8} stagger={3} accent={['control.']} accentColor={C.sage} />
          </h2>
          <p style={{fontFamily: SANS, fontSize: 27, color: C.muted, marginTop: 22, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>
            A tracker can't replace a clinic or prevent disease. But it can close the data gap — with no account, no cloud, no one else reading it.
          </p>
          <div style={{display: 'flex', gap: 18, justifyContent: 'center', marginTop: 36, flexWrap: 'wrap'}}>
            {steps.map((s, i) => {
              const p = sp(frame, fps, 28 + i * 8, 18, 110);
              return (
                <div key={s} style={{display: 'flex', alignItems: 'center', gap: 14, background: C.card, border: `1px solid ${C.line}`, borderRadius: 14, padding: '16px 22px', fontFamily: SANS, fontSize: 24, color: C.ink, opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [26, 0], clamp)}px)`}}>
                  <span style={{fontFamily: MONO, color: C.sage, fontWeight: 700}}>0{i + 1}</span>{s}
                </div>
              );
            })}
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 4: PROPOSED SOLUTION =================
const Proposed: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const ring = interpolate(frame, [8, 50], [0, 1], {...clamp, easing: outExpo});
  const a = sp(frame, fps, 14, 18, 110); const b = sp(frame, fps, 30, 18, 110);
  return (
    <BG grid={0.18} glows={<Glow color="rgba(232,154,142,0.22)" x="50%" y="50%" size={1000} opacity={0.5} />} particles={<Particles color={C.rose} count={18} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center'}}>
        <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', maxWidth: 1200}}>
          <div style={{position: 'relative', width: 150, height: 150, marginBottom: 26}}>
            <svg style={{position: 'absolute', inset: -26, overflow: 'visible'}} width={202} height={202}>
              <circle cx={101} cy={101} r={95 * ring + 4} fill="none" stroke={C.rose} strokeWidth={2} opacity={interpolate(ring, [0, 0.5, 1], [0, 0.5, 0], clamp)} />
            </svg>
            <Img src={staticFile('app-icon.png')} style={{width: 150, height: 150, borderRadius: 34, transform: `scale(${interpolate(a, [0, 1], [0.7, 1], clamp)})`, boxShadow: '0 30px 70px rgba(0,0,0,0.55)'}} />
          </div>
          <div style={{opacity: interpolate(a, [0, 1], [0, 1], clamp), marginBottom: 16}}><Eyebrow color={C.rose}>Our proposed solution</Eyebrow></div>
          <h2 style={{fontFamily: SERIF, fontSize: 92, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.02}}>
            <Kinetic text="We propose Sakhi." delay={18} stagger={5} accent={['Sakhi.']} accentColor={C.rose} />
          </h2>
          <p style={{fontFamily: SANS, fontSize: 30, color: C.muted, marginTop: 22, lineHeight: 1.45, maxWidth: 1000, opacity: interpolate(b, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(b, [0, 1], [22, 0], clamp)}px)`}}>
            A calm, private, <span style={{color: C.ink}}>on-device period tracker</span> — public beta. It shows your pattern, explains it honestly, and never sends your health anywhere. <span style={{color: C.ink}}>Not medical advice. Not a diagnostic tool.</span>
          </p>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 5: OUR PROJECT (3D) =================
const Project: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 6, 18, 120); const phoneP = sp(frame, fps, 10, 16, 90);
  return (
    <BG grid={0.2} glows={<>
      <Glow color="rgba(232,154,142,0.22)" x="74%" y="52%" size={1000} opacity={0.5} />
      <Glow color="rgba(143,196,176,0.14)" x="28%" y="60%" size={900} opacity={0.4} />
    </>} particles={<Particles color={C.sage} count={16} />}>
      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 80, padding: '0 110px'}}>
        <div style={{maxWidth: 600}}>
          <RevealLine delay={4} style={{marginBottom: 18}}><Eyebrow>Our project</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 92, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.02}}><Kinetic text="Sakhi" delay={8} stagger={5} accent={['Sakhi']} accentColor={C.rose} /></h2>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, lineHeight: 1.45, marginTop: 22, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>
            A full redesign. A private encrypted database. Honest, on-device insights. And <span style={{color: C.ink}}>Cycle Echo.</span>
          </p>
          <div style={{display: 'flex', gap: 12, marginTop: 28, opacity: interpolate(phoneP, [0, 1], [0, 1], clamp)}}>
            {['On-device', 'No account', 'Encrypted'].map((t) => (
              <span key={t} style={{fontFamily: MONO, fontSize: 16, letterSpacing: '0.06em', color: C.ink, border: `1px solid ${C.line}`, background: C.card, padding: '9px 14px', borderRadius: 999}}>{t}</span>
            ))}
          </div>
        </div>
        <div style={{opacity: interpolate(phoneP, [0, 1], [0, 1], clamp)}}><Phone3D src="home_seeded.png" width={430} yaw={-14} pitch={5} scale={1.02} /></div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 6: LOG =================
const CHIPS = ['Flow', 'Mood', 'Energy', 'Sleep', 'Symptoms', 'Notes'];
const LogScreen: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 12, 18, 120);
  return (
    <BG grid={0.18} glows={<Glow color="rgba(232,154,142,0.18)" x="24%" y="52%" size={900} opacity={0.45} />}>
      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 90, padding: '0 120px'}}>
        <Phone3D src="log_seeded.png" width={370} yaw={8} pitch={4} />
        <div style={{maxWidth: 700}}>
          <RevealLine delay={10} style={{marginBottom: 18}}><Eyebrow color={C.sage}>Daily log</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 88, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03}}><Kinetic text="Log in seconds." delay={14} stagger={4} accent={['seconds.']} accentColor={C.sage} /></h2>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, marginTop: 18, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>One tap for flow. Tap what's true. Skip what isn't.</p>
          <div style={{display: 'flex', flexWrap: 'wrap', gap: 14, marginTop: 30, maxWidth: 560}}>
            {CHIPS.map((chip, i) => {
              const p = sp(frame, fps, 28 + i * 5, 16, 140);
              return (
                <div key={chip} style={{display: 'flex', alignItems: 'center', gap: 10, fontFamily: SANS, fontSize: 24, color: C.ink, background: C.card, border: `1px solid ${C.line}`, borderRadius: 999, padding: '12px 20px', opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [26, 0], clamp)}px) scale(${interpolate(p, [0, 1], [0.9, 1], clamp)})`}}>
                  <span style={{width: 8, height: 8, borderRadius: '50%', background: C.rose, opacity: interpolate(p, [0.55, 1], [0, 1], clamp)}} />{chip}
                </div>
              );
            })}
          </div>
          <div style={{marginTop: 28, fontFamily: MONO, fontSize: 17, color: C.sage, letterSpacing: '0.04em', opacity: interpolate(sp(frame, fps, 60, 18, 120), [0, 1], [0, 1], clamp)}}>+ optional notes · no required fields</div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 7: CALENDAR =================
const PHASES = [
  {name: 'Menstrual', color: C.rose}, {name: 'Follicular', color: C.sage}, {name: 'Ovulatory', color: C.gold}, {name: 'Luteal', color: C.lavender},
];
const CalendarScene: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 12, 18, 120);
  const wash = interpolate(frame, [24, 84], [0, 1], {...clamp, easing: inOutCubic});
  const cells = Array.from({length: 35}, (_, i) => i);
  return (
    <BG grid={0.18} glows={<Glow color="rgba(183,166,224,0.16)" x="74%" y="52%" size={950} opacity={0.45} />}>
      <AbsoluteFill style={{flexDirection: 'row', alignItems: 'center', justifyContent: 'center', gap: 80, padding: '0 120px'}}>
        <div style={{maxWidth: 640}}>
          <RevealLine delay={8} style={{marginBottom: 18}}><Eyebrow color={C.lavender}>Calendar</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 88, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03}}><Kinetic text="Phases, not just a period dot." delay={12} stagger={3} accent={['phases,']} accentColor={C.lavender} /></h2>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, marginTop: 18, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>See the whole month. Know which phase you're in. Spot what repeats.</p>
          <div style={{display: 'flex', gap: 18, marginTop: 28, flexWrap: 'wrap'}}>
            {PHASES.map((ph, i) => (
              <div key={ph.name} style={{display: 'flex', alignItems: 'center', gap: 9, fontFamily: SANS, fontSize: 22, color: C.ink, opacity: interpolate(sp(frame, fps, 38 + i * 5, 18, 120), [0, 1], [0, 1], clamp)}}><span style={{width: 14, height: 14, borderRadius: 4, background: ph.color}} />{ph.name}</div>
            ))}
          </div>
        </div>
        <div style={{display: 'flex', alignItems: 'center', gap: 30}}>
          <Phone3D src="calendar_seeded.png" width={300} yaw={10} pitch={4} />
          <div style={{display: 'grid', gridTemplateColumns: 'repeat(7, 44px)', gridAutoRows: '44px', gap: 8}}>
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

// ================= SCENE 8: INSIGHTS =================
const SPARK = [28, 27, 29, 28, 28, 30, 28, 28];
const InsightsScene: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 8, 18, 120);
  const pts = SPARK.map((v, i) => { const x = (i / (SPARK.length - 1)) * 640; const y = 110 - ((v - 27) / 3) * 80; return `${x},${y}`; });
  const sparkDraw = interpolate(frame, [40, 100], [1400, 0], {...clamp, easing: outCubic});
  return (
    <BG grid={0.18} glows={<Glow color="rgba(143,196,176,0.18)" x="50%" y="58%" size={1000} opacity={0.45} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 130px'}}>
        <div style={{width: '100%', maxWidth: 1400}}>
          <RevealLine delay={4} style={{marginBottom: 16}}><Eyebrow color={C.sage}>Insights</Eyebrow></RevealLine>
          <h2 style={{fontFamily: SERIF, fontSize: 84, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03}}><Kinetic text="Your numbers, made readable." delay={8} stagger={3} accent={['readable.']} accentColor={C.sage} /></h2>
          <p style={{fontFamily: SANS, fontSize: 26, color: C.muted, marginTop: 16, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>Computed on your device.</p>
          <div style={{display: 'flex', gap: 24, marginTop: 40}}>
            <StatCard label="Average cycle" num={28} numSuffix=" days" value="" color={C.ink} delay={26} />
            <StatCard label="Average period" num={4} numSuffix=" days" value="" color={C.rose} delay={34} />
            <StatCard label="Regularity" value="Very regular" color={C.sage} delay={42} />
          </div>
          <svg width={640} height={140} style={{marginTop: 32, overflow: 'visible'}} viewBox="0 0 640 140">
            <polyline points={pts.join(' ')} fill="none" stroke={C.sage} strokeWidth={4} strokeLinecap="round" strokeLinejoin="round" strokeDasharray={1400} strokeDashoffset={sparkDraw} />
          </svg>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 9: CYCLE ECHO =================
const ECHO_LINES = [
  'How today compares with your own past days.',
  'Not a guess. Not a population average.',
  'Every insight shows the evidence behind it.',
];
const CycleEchoScene: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const wordP = sp(frame, fps, 14, 20, 90); const subP = sp(frame, fps, 30, 18, 110);
  const rings = Array.from({length: 5}, (_, k) => { const phase = ((frame / fps) * 0.4 + k * 0.5) % 1; return {r: 60 + phase * 360, o: (1 - phase) * 0.4, k}; });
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
          <h2 style={{fontFamily: SANS, fontSize: 132, fontWeight: 700, letterSpacing: '0.01em', color: C.ink, margin: 0, lineHeight: 0.98, opacity: interpolate(wordP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(wordP, [0, 1], [50, 0], clamp)}px) scale(${interpolate(wordP, [0, 1], [0.94, 1], clamp)})`}}>CYCLE<span style={{color: C.rose}}>ECHO</span></h2>
          <p style={{fontFamily: SERIF, fontSize: 40, fontStyle: 'italic', color: C.muted, marginTop: 14}}>See how today echoes your own history.</p>
          <div style={{marginTop: 28, display: 'flex', flexDirection: 'column', gap: 14, alignItems: 'flex-end'}}>
            {ECHO_LINES.map((line, i) => { const p = sp(frame, fps, 50 + i * 9, 18, 110); return (
              <div key={line} style={{fontFamily: SANS, fontSize: 25, color: C.ink, background: C.card, border: `1px solid ${C.line}`, borderRight: `3px solid ${i === 0 ? C.rose : C.lavender}`, borderRadius: 12, padding: '13px 20px', maxWidth: 620, opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateX(${interpolate(p, [0, 1], [40, 0], clamp)}px)`}}>{line}</div>
            ); })}
          </div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 10: PRIVACY =================
const PRIV = ['Encrypted on-device database', 'No account · no cloud sync · no ads', 'Optional PIN lock + biometrics', 'No analytics on your health data'];
const PrivacyScene: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 8, 20, 100); const shieldDraw = interpolate(frame, [10, 46], [300, 0], {...clamp, easing: outCubic}); const lockP = sp(frame, fps, 40, 16, 120);
  return (
    <BG grid={0.14} size={80} glows={<Glow color="rgba(143,196,176,0.14)" x="50%" y="48%" size={1100} opacity={0.4} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', padding: '0 150px'}}>
        <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center', maxWidth: 1100}}>
          <svg width={150} height={170} viewBox="0 0 100 114" style={{marginBottom: 8}}>
            <path d="M50 4 L92 18 V52 C92 80 74 100 50 110 C26 100 8 80 8 52 V18 Z" fill="none" stroke={C.sage} strokeWidth={4} strokeLinejoin="round" strokeDasharray={300} strokeDashoffset={shieldDraw} />
            <path d="M32 56 L46 70 L70 42" fill="none" stroke={C.rose} strokeWidth={6} strokeLinecap="round" strokeLinejoin="round" strokeDasharray={120} strokeDashoffset={120 * (1 - interpolate(frame, [40, 60], [0, 1], clamp))} opacity={interpolate(lockP, [0, 1], [0, 1], clamp)} />
          </svg>
          <h2 style={{fontFamily: SERIF, fontSize: 104, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.02, opacity: interpolate(titleP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(titleP, [0, 1], [40, 0], clamp)}px)`}}>On your <span style={{color: C.sage}}>device.</span></h2>
          <p style={{fontFamily: SANS, fontSize: 30, color: C.muted, marginTop: 18, maxWidth: 820}}>No account. No cloud sync. No analytics. No ads. Sakhi has no server.</p>
          <div style={{display: 'flex', flexWrap: 'wrap', gap: 16, justifyContent: 'center', marginTop: 34}}>
            {PRIV.map((t, i) => { const p = sp(frame, fps, 34 + i * 7, 18, 110); return <div key={t} style={{fontFamily: SANS, fontSize: 23, color: C.ink, background: C.card, border: `1px solid ${C.line}`, borderRadius: 999, padding: '12px 22px', opacity: interpolate(p, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(p, [0, 1], [22, 0], clamp)}px)`}}>{t}</div>; })}
          </div>
          <div style={{marginTop: 26, fontFamily: MONO, fontSize: 16, color: C.muted, letterSpacing: '0.04em'}}>Not medical advice · not a diagnostic tool · public beta</div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 11: PARTNER =================
const PartnerScene: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const titleP = sp(frame, fps, 8, 18, 120); const a = sp(frame, fps, 16, 18, 100); const b = sp(frame, fps, 22, 18, 100); const link = interpolate(frame, [34, 58], [0, 1], {...clamp, easing: inOutCubic});
  return (
    <BG grid={0.18} glows={<Glow color="rgba(232,154,142,0.18)" x="50%" y="52%" size={1000} opacity={0.45} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center', gap: 32, flexDirection: 'column'}}>
        <RevealLine delay={4} style={{marginBottom: 4}}><Eyebrow color={C.rose}>Partner mode</Eyebrow></RevealLine>
        <h2 style={{fontFamily: SERIF, fontSize: 84, fontWeight: 400, color: C.ink, margin: 0, lineHeight: 1.03, textAlign: 'center'}}><Kinetic text="Share only what you choose." delay={8} stagger={3} accent={['only']} accentColor={C.rose} /></h2>
        <div style={{display: 'flex', alignItems: 'center', gap: 30, marginTop: 8}}>
          <div style={{opacity: interpolate(a, [0, 1], [0, 1], clamp)}}><Phone3D src="partner_fixed.png" width={250} yaw={12} pitch={4} bob={false} ripple={false} /></div>
          <svg width={200} height={40} style={{overflow: 'visible'}}><line x1={0} y1={20} x2={200} y2={20} stroke={C.line} strokeWidth={2} /><line x1={0} y1={20} x2={200 * link} y2={20} stroke={C.rose} strokeWidth={3} strokeLinecap="round" /><circle cx={200 * link} cy={20} r={5} fill={C.rose} opacity={link > 0.02 ? 1 : 0} /></svg>
          <div style={{opacity: interpolate(b, [0, 1], [0, 1], clamp)}}><Phone3D src="partner_mirror.png" width={250} yaw={-12} pitch={4} bob={false} ripple={false} /></div>
        </div>
        <p style={{fontFamily: SANS, fontSize: 25, color: C.muted, textAlign: 'center', maxWidth: 880, marginTop: 6, opacity: interpolate(titleP, [0, 1], [0, 1], clamp)}}>Pair with a one-time code. <span style={{color: C.ink}}>Only a derived summary, over your local network — no raw logs are ever sent.</span> Revoke any time.</p>
      </AbsoluteFill>
    </BG>
  );
};

// ================= SCENE 12: END =================
const EndCard: React.FC = () => {
  const frame = useCurrentFrame(); const {fps} = useVideoConfig();
  const logoP = sp(frame, fps, 6, 18, 90); const nameP = sp(frame, fps, 20, 20, 100); const subP = sp(frame, fps, 34, 18, 110); const ctaP = sp(frame, fps, 48, 18, 110); const ring = interpolate(frame, [6, 46], [0, 1], {...clamp, easing: outExpo});
  return (
    <BG grid={0.14} glows={<Glow color="rgba(232,154,142,0.2)" x="50%" y="44%" size={1000} opacity={0.5} />} particles={<Particles color={C.rose} count={20} />}>
      <AbsoluteFill style={{alignItems: 'center', justifyContent: 'center'}}>
        <div style={{display: 'flex', flexDirection: 'column', alignItems: 'center', textAlign: 'center'}}>
          <div style={{position: 'relative', width: 176, height: 176, marginBottom: 30}}>
            <svg style={{position: 'absolute', inset: -28, overflow: 'visible'}} width={232} height={232}><circle cx={116} cy={116} r={108 * ring + 4} fill="none" stroke={C.rose} strokeWidth={2} opacity={interpolate(ring, [0, 0.5, 1], [0, 0.5, 0], clamp)} /></svg>
            <Img src={staticFile('app-icon.png')} style={{width: 176, height: 176, borderRadius: 40, opacity: interpolate(logoP, [0, 1], [0, 1], clamp), transform: `scale(${interpolate(logoP, [0, 1], [0.7, 1], clamp)})`, boxShadow: '0 30px 70px rgba(0,0,0,0.55)'}} />
          </div>
          <h1 style={{fontFamily: SERIF, fontSize: 128, fontWeight: 400, letterSpacing: '0.01em', color: C.ink, margin: 0, lineHeight: 1, opacity: interpolate(nameP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(nameP, [0, 1], [30, 0], clamp)}px)`}}>Sakhi</h1>
          <div style={{marginTop: 18, opacity: interpolate(subP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(subP, [0, 1], [20, 0], clamp)}px)`}}><Eyebrow color={C.rose}>Public beta · Android</Eyebrow></div>
          <p style={{fontFamily: SANS, fontSize: 28, color: C.muted, marginTop: 22, maxWidth: 920, opacity: interpolate(ctaP, [0, 1], [0, 1], clamp), transform: `translateY(${interpolate(ctaP, [0, 1], [20, 0], clamp)}px)`}}>A calm, private period tracker. <span style={{color: C.ink}}>Sideload the beta APK. No account. No cloud.</span></p>
          <div style={{marginTop: 28, fontFamily: MONO, fontSize: 17, color: C.muted, letterSpacing: '0.05em', opacity: interpolate(ctaP, [0, 1], [0, 1], clamp)}}>Not medical advice · not a diagnostic tool · not a store release</div>
        </div>
      </AbsoluteFill>
    </BG>
  );
};

// ================= sequencing =================
type Scene = {key: string; dur: number; el: React.FC};
const SCENES: Scene[] = [
  {key: 'problem', dur: S.problem, el: ProblemStatement},
  {key: 'stats', dur: S.stats, el: ProblemStats},
  {key: 'solution', dur: S.solution, el: Solution},
  {key: 'proposed', dur: S.proposed, el: Proposed},
  {key: 'project', dur: S.project, el: Project},
  {key: 'log', dur: S.log, el: LogScreen},
  {key: 'calendar', dur: S.calendar, el: CalendarScene},
  {key: 'insights', dur: S.insights, el: InsightsScene},
  {key: 'echo', dur: S.echo, el: CycleEchoScene},
  {key: 'privacy', dur: S.privacy, el: PrivacyScene},
  {key: 'partner', dur: S.partner, el: PartnerScene},
  {key: 'end', dur: S.end, el: EndCard},
];

export const SakhiLaunch: React.FC = () => (
  <AbsoluteFill style={{background: C.black, fontFamily: SANS}}>
    <TransitionSeries>
      {SCENES.map((s, i) => {
        const El = s.el;
        return (
          <React.Fragment key={s.key}>
            <TransitionSeries.Sequence durationInFrames={s.dur} name={s.key}><El /></TransitionSeries.Sequence>
            {i < SCENES.length - 1 && <TransitionSeries.Transition presentation={fade()} timing={linearTiming({durationInFrames: XF})} />}
          </React.Fragment>
        );
      })}
    </TransitionSeries>
  </AbsoluteFill>
);
