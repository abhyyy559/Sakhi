import {execFileSync} from 'node:child_process';
import {existsSync} from 'node:fs';
import {genSfx} from './sfxgen.mjs';

const video = process.argv[2];
const out = process.argv[3];
const TMP = process.env.TEMP || '/tmp';
const SFX = `${TMP}/sakhi_sfx`;

// generate custom professional SFX
genSfx(SFX);

const D = Number(execFileSync('ffprobe', ['-v','error','-show_entries','format=duration','-of','csv=p=0', video]).toString().trim()) || 52.7;
const pad = D + 1.0;

// ---- scene boundary times (s) for this 12-scene timeline ----
// problem 0 | stats 4.53 | solution 10.4 | proposed 14.6 | project 18.8 |
// log 23.67 | calendar 27.53 | insights 31.4 | echo 35.27 | privacy 40.3 |
// partner 44.67 | end 48.03 | total 52.7
const BOUNDARIES = [4.53, 10.4, 14.6, 18.8, 23.67, 27.53, 31.4, 35.27, 40.3, 44.67, 48.03];

const EVENTS = [];
// whoosh on every scene cut
for (const t of BOUNDARIES) EVENTS.push({t, f: 'whoosh', g: 0.5});
// riser into the big reveals
EVENTS.push({t: 14.1, f: 'riser', g: 0.55});
EVENTS.push({t: 34.7, f: 'riser', g: 0.5});
// stat reveals on the "by the numbers" scene (start 4.53)
for (const off of [0.47, 0.73, 1.0, 1.33, 1.6, 1.87, 2.4, 2.8, 3.2]) EVENTS.push({t: 4.53 + off, f: 'pop', g: 0.4});
// impact on the headline number
EVENTS.push({t: 4.53 + 1.0, f: 'impact', g: 0.7});
// project intro
EVENTS.push({t: 18.8, f: 'impact', g: 0.45});
// Cycle Echo
EVENTS.push({t: 35.27 + 0.9, f: 'sparkle', g: 0.7});
// privacy lock
EVENTS.push({t: 40.3 + 0.55, f: 'lock', g: 0.7});
// end chime
EVENTS.push({t: 48.03 + 0.1, f: 'chime', g: 0.9});
// clicks on kinetic beats
EVENTS.push({t: 23.67 + 0.5, f: 'click', g: 0.4});
EVENTS.push({t: 31.4 + 0.4, f: 'click', g: 0.4});

// ---- ambient bed (richer): sub + chord pad + slow movement + light pulse ----
const bed = [
  '0.085*sin(2*PI*55*t)*(0.55+0.45*sin(2*PI*0.07*t))',
  '0.045*sin(2*PI*55*t)*(0.5+0.5*sin(2*PI*0.5*t-1.5708))*(0.5+0.5*sin(2*PI*0.5*t-1.5708))',
  '0.05*sin(2*PI*110*t+0.3)',
  '0.04*sin(2*PI*164.81*t+0.9)',
  '0.03*sin(2*PI*196*t+1.1)',
  '0.024*sin(2*PI*246.94*t)',
  '0.02*sin(2*PI*329.63*t)',
  '0.014*sin(2*PI*493.88*t+0.5)',
  // soft rhythmic pulse on a beat (~72bpm)
  '0.05*sin(2*PI*55*t)*(0.5+0.5*sin(2*PI*1.2*t-1.5708))*(0.5+0.5*sin(2*PI*1.2*t-1.5708))*(0.5+0.5*sin(2*PI*1.2*t-1.5708))',
].join('+');

const inputs = ['-i', video];
const filters = [];

// bed as generated wav
const bedPath = `${TMP}/sakhi_bed.wav`;
execFileSync('ffmpeg', ['-y','-v','error','-f','lavfi','-t',String(pad),'-i',`aevalsrc=exprs=${bed}:sample_rate=48000`,'-ac','2',bedPath], {stdio:'inherit'});
inputs.push('-i', bedPath);

let idx = 2;
const mixIn = ['[bed]'];
filters.push(`[1:a]aformat=channel_layouts=stereo,volume=0.5,lowpass=f=5500,apad,atrim=0:${pad},asetpts=N/SR/TB[bed]`);

for (const ev of EVENTS) {
  const p = `${SFX}/${ev.f}.wav`;
  if (!existsSync(p)) { console.error('missing sfx', p); continue; }
  inputs.push('-i', p);
  const d = Math.round(ev.t * 1000);
  const tag = `s${idx}`;
  filters.push(`[${idx}:a]aformat=channel_layouts=stereo:sample_rates=48000,volume=${ev.g},adelay=${d}|${d},apad,atrim=0:${pad},asetpts=N/SR/TB[${tag}]`);
  mixIn.push(`[${tag}]`);
  idx++;
}

filters.push(`${mixIn.join('')}amix=inputs=${mixIn.length}:normalize=0:dropout_transition=0,alimiter=limit=0.95,atrim=0:${D},asetpts=N/SR/TB[aout]`);

const args = ['-y','-v','error',...inputs,'-filter_complex',filters.join(';'),'-map','0:v','-map','[aout]','-c:v','copy','-c:a','aac','-b:a','192k','-shortest',out];
execFileSync('ffmpeg', args, {stdio:'inherit'});
console.log('wrote', out, 'dur≈', D.toFixed(2), 'events', EVENTS.length);
