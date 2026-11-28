import {execFileSync} from 'node:child_process';
import {existsSync} from 'node:fs';

const ROOT = 'C:/Users/home/OneDrive/projects/saakhi';
const SFX_DIR = `${ROOT}/app/assets/sfx`;
// fallback if repo path differs
const sfxDir = existsSync(SFX_DIR) ? SFX_DIR : 'C:/Users/home/OneDrive/Documents/projects/saakhi/app/assets/sfx';

const video = process.argv[2];
const out = process.argv[3];
const D = Number(execFileSync('ffprobe', ['-v','error','-show_entries','format=duration','-of','csv=p=0', video]).toString().trim()) || 39.7;
const pad = D + 1.0;

// scene boundary times (s) -> SFX
const EVENTS = [
  {t: 4.0, f: 'sakhi-tick.wav', g: 0.7},
  {t: 7.2, f: 'sakhi-pop.wav', g: 0.9},
  {t: 11.6, f: 'sakhi-tap.wav', g: 0.7},
  {t: 15.4, f: 'sakhi-tick.wav', g: 0.6},
  {t: 19.2, f: 'sakhi-ding.wav', g: 0.8},
  {t: 23.0, f: 'sakhi-bloom.wav', g: 1.0},
  {t: 27.8, f: 'sakhi-lock-click.wav', g: 0.9},
  {t: 32.0, f: 'sakhi-pop.wav', g: 0.8},
  {t: 35.2, f: 'sakhi-chime.wav', g: 1.0},
];

// ambient tech bed (no spaces around + to keep the lavfi parser happy)
const bed = [
  '0.095*sin(2*PI*55*t)*(0.55+0.45*sin(2*PI*0.11*t))',
  '0.055*sin(2*PI*82.41*t)',
  '0.045*sin(2*PI*110*t+0.4)',
  '0.032*sin(2*PI*164.81*t+0.9)',
  '0.024*sin(2*PI*220*t)',
  '0.018*sin(2*PI*329.63*t)',
  '0.012*sin(2*PI*440*t+1.3)',
  '0.06*sin(2*PI*55*t)*(0.5+0.5*sin(2*PI*0.5*t-1.5708))*(0.5+0.5*sin(2*PI*0.5*t-1.5708))',
].join('+');

const inputs = [];
const filters = [];
// input 0 = video
inputs.push('-i', video);

// bed as a generated WAV input
const bedPath = `${process.env.TEMP || '/tmp'}/sakhi_bed.wav`;
execFileSync('ffmpeg', ['-y','-v','error','-f','lavfi','-t',String(pad),'-i',`aevalsrc=exprs=${bed}:sample_rate=48000`,'-ac','2',bedPath], {stdio:'inherit'});
inputs.push('-i', bedPath);

// SFX inputs
let idx = 2;
const mixIn = ['[bed]'];
// process bed
filters.push(`[1:a]aformat=channel_layouts=stereo,volume=0.55,lowpass=f=5200,apad,atrim=0:${pad},asetpts=N/SR/TB[bed]`);

for (const ev of EVENTS) {
  const p = `${sfxDir}/${ev.f}`;
  if (!existsSync(p)) { console.error('missing sfx', p); continue; }
  inputs.push('-i', p);
  const delayMs = Math.round(ev.t * 1000);
  const tag = `s${idx}`;
  filters.push(`[${idx}:a]aformat=channel_layouts=stereo:sample_rates=48000,volume=${ev.g},adelay=${delayMs}|${delayMs},apad,atrim=0:${pad},asetpts=N/SR/TB[${tag}]`);
  mixIn.push(`[${tag}]`);
  idx++;
}

filters.push(`${mixIn.join('')}amix=inputs=${mixIn.length}:normalize=0:dropout_transition=0,alimiter=limit=0.95,atrim=0:${D},asetpts=N/SR/TB[aout]`);

const args = [
  '-y', '-v', 'error',
  ...inputs,
  '-filter_complex', filters.join(';'),
  '-map', '0:v', '-map', '[aout]',
  '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-shortest',
  out,
];

execFileSync('ffmpeg', args, {stdio: 'inherit'});
console.log('wrote', out, 'duration≈', D.toFixed(2));
