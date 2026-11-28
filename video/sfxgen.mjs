// Synthesize professional SFX WAVs (16-bit PCM mono 48kHz). No dependencies.
import {writeFileSync, mkdirSync} from 'node:fs';

const SR = 48000;

function wav(samples, name, outDir) {
  const n = samples.length;
  const buf = Buffer.alloc(44 + n * 2);
  buf.write('RIFF', 0); buf.writeUInt32LE(36 + n * 2, 4); buf.write('WAVE', 8);
  buf.write('fmt ', 12); buf.writeUInt32LE(16, 16); buf.writeUInt16LE(1, 20); buf.writeUInt16LE(1, 22);
  buf.writeUInt32LE(SR, 24); buf.writeUInt32LE(SR * 2, 28); buf.writeUInt16LE(2, 32); buf.writeUInt16LE(16, 34);
  buf.write('data', 36); buf.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) {
    const v = Math.max(-1, Math.min(1, samples[i]));
    buf.writeInt16LE(Math.round(v * 32767), 44 + i * 2);
  }
  writeFileSync(`${outDir}/${name}.wav`, buf);
}

function noise(n) { const a = new Float32Array(n); for (let i = 0; i < n; i++) a[i] = Math.random() * 2 - 1; return a; }
function hann(t) { return Math.sin(Math.PI * Math.min(1, Math.max(0, t))) ** 2; }

// simple one-pole lowpass
function lowpass(arr, cutoff) {
  const rc = 1 / (2 * Math.PI * cutoff); const dt = 1 / SR; const alpha = dt / (rc + dt);
  const out = new Float32Array(arr.length); let y = 0;
  for (let i = 0; i < arr.length; i++) { y += alpha * (arr[i] - y); out[i] = y; }
  return out;
}

export function genSfx(outDir) {
  mkdirSync(outDir, {recursive: true});

  // CLICK — short crisp tick
  {
    const n = Math.floor(SR * 0.05); const s = new Float32Array(n); const nz = noise(n);
    for (let i = 0; i < n; i++) { const t = i / SR; const env = Math.exp(-t * 140); s[i] = (Math.sin(2 * Math.PI * 1900 * t) * 0.6 + nz[i] * 0.4) * env * 0.7; }
    wav(s, 'click', outDir);
  }

  // POP — blip
  {
    const n = Math.floor(SR * 0.09); const s = new Float32Array(n);
    for (let i = 0; i < n; i++) { const t = i / SR; const f = 700 + 900 * (t / 0.09); const env = Math.exp(-t * 60); s[i] = Math.sin(2 * Math.PI * f * t) * env * 0.7; }
    wav(s, 'pop', outDir);
  }

  // WHOOSH — filtered noise sweep
  {
    const n = Math.floor(SR * 0.28); const nz = noise(n); let y = 0; const s = new Float32Array(n);
    for (let i = 0; i < n; i++) {
      const t = i / n; const cutoff = 400 + 6000 * Math.sin(Math.PI * t); const rc = 1 / (2 * Math.PI * cutoff); const alpha = (1 / SR) / (rc + 1 / SR);
      y += alpha * (nz[i] - y); s[i] = y * hann(t) * 0.55;
    }
    wav(s, 'whoosh', outDir);
  }

  // RISER — noise + sine sweep up, builds
  {
    const n = Math.floor(SR * 0.55); const nz = lowpass(noise(n), 3000); const s = new Float32Array(n);
    for (let i = 0; i < n; i++) { const t = i / SR; const u = i / n; const f = 200 + 4200 * u * u; const env = u * u; s[i] = (Math.sin(2 * Math.PI * f * t) * 0.5 + nz[i] * 0.5) * env * 0.6; }
    wav(s, 'riser', outDir);
  }

  // IMPACT — sub drop + click + noise
  {
    const n = Math.floor(SR * 0.34); const nz = noise(n); const s = new Float32Array(n);
    for (let i = 0; i < n; i++) {
      const t = i / SR; const u = i / n; const f = 110 - 70 * u; const env = Math.exp(-t * 9);
      const click = i < 200 ? (nz[i] * 0.5 + 0.5) * Math.exp(-t * 200) : 0;
      s[i] = (Math.sin(2 * Math.PI * f * t) * 0.9 + nz[i] * 0.12 * Math.exp(-t * 25) + click) * env * 0.85;
    }
    wav(s, 'impact', outDir);
  }

  // SPARKLE — high arpeggio
  {
    const notes = [1568, 2093, 2637, 3136]; const n = Math.floor(SR * 0.5); const s = new Float32Array(n);
    for (let i = 0; i < n; i++) {
      const t = i / SR; let v = 0;
      notes.forEach((f, k) => { const start = k * 0.045; if (t >= start) { const tt = t - start; v += Math.sin(2 * Math.PI * f * tt) * Math.exp(-tt * 9); } });
      s[i] = v * 0.32;
    }
    wav(s, 'sparkle', outDir);
  }

  // CHIME — bell
  {
    const n = Math.floor(SR * 1.1); const s = new Float32Array(n); const f0 = 660;
    for (let i = 0; i < n; i++) {
      const t = i / SR; const env = Math.exp(-t * 3.2);
      s[i] = (Math.sin(2 * Math.PI * f0 * t) + 0.5 * Math.sin(2 * Math.PI * f0 * 1.5 * t) + 0.3 * Math.sin(2 * Math.PI * f0 * 2 * t) + 0.2 * Math.sin(2 * Math.PI * f0 * 2.76 * t)) * env * 0.4;
    }
    wav(s, 'chime', outDir);
  }

  // LOCK — click + soft thud
  {
    const n = Math.floor(SR * 0.18); const nz = noise(n); const s = new Float32Array(n);
    for (let i = 0; i < n; i++) { const t = i / SR; s[i] = (nz[i] * 0.5 * Math.exp(-t * 120) + Math.sin(2 * Math.PI * 180 * t) * Math.exp(-t * 40) * 0.5) * 0.8; }
    wav(s, 'lock', outDir);
  }

  return outDir;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  genSfx(process.argv[2] || './sfx');
  console.log('sfx generated');
}
