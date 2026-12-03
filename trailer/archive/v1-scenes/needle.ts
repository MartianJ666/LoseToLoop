// 36–45 s. Macro: the stylus lowers into the groove, the record turns, a waveform scrolls
// along the bottom — then the melody stops at its fixed place: the waveform flatlines, the
// record keeps turning in silence. Inner voice: "这个地方……以前也停过。"
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass, Layer2D, W, H } from '../engine/gl';
import { rgba } from '../engine/palette';
import { clamp, ease, hash, keys, noise1, prog, window01 } from '../engine/util';
import { GLSL_VINYL, glf, brackets, innerVoice, label, zh } from './_kit';

const DROP = 1.2; // stylus touches down
const STOP = 4.4; // the melody stops
const R = 900;

/** Melody amplitude envelope at song time s (seconds since DROP): 4 phrases, gap at the 4th beat of bar 2. */
function amp(s: number) {
  if (s < 0) return 0;
  const beat = s / 0.75;
  const ph = beat % 1;
  return 0.35 + 0.5 * Math.exp(-ph * 3) + 0.15 * noise1(s * 9, 3);
}

export default class Needle extends Scene {
  bg = new FSPass(/* glsl */ `
    uniform float t, ang, arm, glow;
    ${GLSL_VINYL}
    void main() {
      vec2 p = FRAG_PX; p.y = ${H}.0 - p.y;
      vec2 C = vec2(${glf(W * 0.36)}, ${glf(H * 1.05)});
      vec2 q = rot2(ang) * (p - C);
      vec4 v = vinyl(q, ${R}.0, ang, t);
      vec3 col = mix(vec3(0.012, 0.012, 0.016), v.rgb, v.a);
      // warm lamp falloff from top right
      col *= 0.7 + 0.6 * smoothstep(1400.0, 200.0, length(p - vec2(1500.0, 120.0)));
      col += C_AMBER * 0.025 * smoothstep(900.0, 0.0, length(p - vec2(1500.0, 120.0)));
      // groove highlight where the stylus rides
      float rr = length(p - C);
      float ride = exp(-pow((rr - ${glf(R * 0.78)}) / 2.0, 2.0)) * smoothstep(500.0, 0.0, abs(p.x - 1180.0));
      col += C_CYAN * ride * 0.25 * glow;
      fragColor = vec4(col, 1.0);
    }`, { t: { value: 0 }, ang: { value: 0 }, arm: { value: 0 }, glow: { value: 0 } });
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    // the record spins up before the drop and keeps going after the stop
    const spin = (33.333 / 60) * Math.PI * 2;
    const ang = -(t * spin * prog(t, 0, 0.8, ease.outCubic));
    const playing = t >= DROP && t < STOP;
    this.bg.u.t!.value = t;
    this.bg.u.ang!.value = ang;
    this.bg.u.glow!.value = playing ? 1 : t >= STOP ? Math.exp(-(t - STOP) * 3) : 0;
    this.bg.render(renderer, out);

    const c = this.L.ctx;
    this.L.clear();
    // tonearm + headshell (flat vector, crisp): comes down from the top right
    const lower = keys(t, [[0, 0], [DROP, 1, ease.inOutCubic]]);
    const hx = 1180, hy = 420 + 18 * lower;
    c.save();
    c.translate(hx, hy);
    c.rotate(-0.12);
    c.fillStyle = 'rgba(0,0,0,0.5)';
    c.fillRect(-80 + 30 * (1 - lower), 40 + 80 * (1 - lower), 220, 50); // shadow lifts off as it lands
    c.fillStyle = '#B7BCC4';
    c.fillRect(40, -18, 900, 22); // arm
    c.fillStyle = '#D9DDE2';
    c.fillRect(-80, -40, 160, 64); // headshell
    c.fillStyle = '#2A2E35';
    c.fillRect(-60, 24, 120, 26); // cartridge
    c.fillStyle = rgba('red');
    c.fillRect(-60, 24, 10, 26);
    c.fillStyle = '#D9DDE2';
    c.fillRect(-3, 50, 6, 30 - 10 * lower); // cantilever
    c.restore();
    label(c, 'STYLUS · TYPE-B', hx - 70, hy - 70, { size: 12, col: rgba('bone', 0.6) });

    // waveform readout panel (bottom)
    const pa = prog(t, 0.6, 1.2, ease.outCubic);
    c.globalAlpha = pa;
    const px0 = 140, py0 = 780, pw = W - 280, ph = 160;
    c.fillStyle = 'rgba(10,12,16,0.78)';
    c.fillRect(px0, py0, pw, ph);
    brackets(c, px0, py0, pw, ph, 16, rgba('bone', 0.5), 2);
    label(c, 'R01 · CH-A · MELODY', px0 + 20, py0 - 14, { size: 13, col: rgba('bone', 0.65) });
    const s = t - DROP;
    const ts = `${String(Math.floor(Math.max(0, s) / 60)).padStart(2, '0')}:${Math.max(0, s % 60).toFixed(2).padStart(5, '0')}`;
    label(c, ts, px0 + pw - 20, py0 - 14, { size: 13, col: rgba('bone', 0.65), align: 'right' });
    // bars, newest on the right; each bar is a 1/30 s slice
    const N = 180, mid = py0 + ph / 2;
    for (let i = 0; i < N; i++) {
      const st = s - (N - 1 - i) / 30;
      const live = st >= 0 && st + DROP < STOP;
      const a = live ? amp(st) * (0.6 + 0.4 * hash(Math.floor(st * 30), 5)) : 0.02;
      const x = px0 + 20 + (i * (pw - 40)) / N;
      const hh = a * (ph * 0.42);
      c.fillStyle = st + DROP >= STOP ? rgba('red', 0.8) : rgba('cyan', 0.85);
      c.fillRect(x, mid - hh, 4, hh * 2 + 1);
    }
    c.globalAlpha = 1;

    // the stop: red marker, flat line, and a frozen tag
    if (t >= STOP) {
      const k = prog(t, STOP, STOP + 0.25);
      const x = px0 + 20 + (pw - 40) * clamp(1 - (t - STOP) * 30 / N);
      c.fillStyle = rgba('red', k);
      c.fillRect(x, py0 - 6, 3, ph + 12);
      label(c, '— SIGNAL LOST —', x - 14, py0 + ph + 34, { size: 14, col: rgba('red', k), align: 'right', wt: 600 });
      // large "停顿" stamp, offset
      const sa = window01(t, STOP, STOP + 2.8, 0.06, 0.5);
      c.save();
      c.globalAlpha = sa;
      c.translate(1500, 330);
      c.rotate(-0.08);
      c.strokeStyle = rgba('red'); c.lineWidth = 6;
      c.strokeRect(-150, -80, 300, 140);
      zh(c, '停顿', 0, 30, { size: 96, wt: 900, align: 'center', col: rgba('red'), track: 10 });
      c.restore();
      c.globalAlpha = 1;
    }
    // inner voice after the stop
    const iv = window01(t, STOP + 1.2, f.dur, 0.3, 0.4);
    if (iv > 0) innerVoice(c, '这个地方……以前也停过。', prog(t, STOP + 1.2, STOP + 2.4), { y: 720, alpha: iv });

    // top-left meta
    zh(c, '第一张  ·  熟悉的停顿', 140, 200, { size: 30, wt: 700, col: rgba('bone', 0.9 * prog(t, 0.3, 0.9)) });
    label(c, '33⅓ RPM  ·  STYLUS OK  ·  READ STABLE', 140, 236, { size: 13, col: rgba('bone', 0.5 * prog(t, 0.5, 1.1)) });

    comp.draw(renderer, this.L.upload(), out);
    // a tiny jolt when the stylus lands, and a cold flash when the sound stops
    const jolt = t > DROP && t < DROP + 0.2 ? Math.sin((t - DROP) * 120) * 3 * (DROP + 0.2 - t) * 5 : 0;
    const flash = t >= STOP ? Math.exp(-(t - STOP) * 10) * 0.25 : 0;
    return { hud: 1, bloom: 0.6, hudTag: 'RECORD 01', hudNote: '熟悉的停顿', shake: [0, jolt] as [number, number], flash };
  }
}
