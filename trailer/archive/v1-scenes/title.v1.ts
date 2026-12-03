// 78–93 s. Rain ripples return over black and close into the game icon: a record with
// three glowing arcs on different radii (cyan outer, amber middle, red inner, not quite
// symmetric). A slab wipe brings in the title lockup 《失谐周期》 with the English name,
// genre line, and the synopsis' last line. Ends on the competition tag and a cut to black.
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass, Layer2D, W, H } from '../engine/gl';
import { rgba } from '../engine/palette';
import { ease, hash, prog, window01 } from '../engine/util';
import { EN_TITLE, GLSL_RIPPLE, GLSL_VINYL, barcode, glf, label, slab, typed, zh } from './_kit';

const N = 24;
const ICON = { x: 600, y: 540, R: 300 };

export default class Title extends Scene {
  drops: THREE.Vector3[] = [];
  bg = new FSPass(/* glsl */ `
    uniform vec3 drops[${N}];
    uniform float t, rec, arcs, spin, dim;
    uniform vec2 C;
    ${GLSL_RIPPLE}
    ${GLSL_VINYL}
    // glowing arc on radius r, centre angle a0, half-span w
    float arc(vec2 p, float r, float a0, float w, float th) {
      float a = atan(p.y, p.x);
      float da = abs(mod(a - a0 + PI, TAU) - PI);
      float m = smoothstep(w, w - 0.08, da);
      float d = abs(length(p) - r);
      return m * exp(-d * d / (th * th));
    }
    void main() {
      vec2 p = FRAG_PX; p.y = ${glf(H)} - p.y;
      float s = 0.0;
      for (int i = 0; i < ${N}; i++) s += ripple(p, drops[i].xy, t - drops[i].z, 300.0, 2.4);
      vec3 col = vec3(0.006, 0.007, 0.010) + vec3(0.85, 0.92, 1.0) * s * 0.4 * (1.0 - rec);
      vec2 q = p - C;
      vec4 v = vinyl(rot2(spin) * q, ${glf(ICON.R)}, spin, t);
      col = mix(col, v.rgb, v.a * rec);
      // the three arcs (rotate slowly with the record)
      vec2 r = rot2(spin * 0.25) * q;
      float A = arcs;
      col += C_CYAN * 2.2 * arc(r, ${glf(ICON.R * 0.93)}, 0.6, 1.05 * A, 2.6);
      col += C_AMBER * 2.0 * arc(r, ${glf(ICON.R * 0.72)}, 2.75, 0.85 * A, 2.4);
      col += C_RED * 2.2 * arc(r, ${glf(ICON.R * 0.55)}, -1.7, 0.75 * A, 2.4);
      // a soft halo for the icon
      col += vec3(0.02, 0.03, 0.04) * rec * exp(-pow(length(q) / ${glf(ICON.R * 1.6)}, 2.0));
      col *= 1.0 - dim;
      fragColor = vec4(col, 1.0);
    }`, { drops: { value: [] as THREE.Vector3[] }, t: { value: 0 }, rec: { value: 0 }, arcs: { value: 0 }, spin: { value: 0 }, dim: { value: 0 }, C: { value: new THREE.Vector2(ICON.x, ICON.y) } });
  L = new Layer2D();

  init() {
    // drops converge on the icon centre, faster and faster
    let t = 0.1;
    for (let i = 0; i < N; i++) {
      const k = i / N;
      const x = ICON.x + (hash(i, 7) - 0.5) * 1400 * (1 - k), y = ICON.y + (hash(i, 8) - 0.5) * 800 * (1 - k);
      this.drops.push(new THREE.Vector3(x, y, t));
      t += 0.28 * Math.pow(0.9, i);
    }
    this.bg.u.drops!.value = this.drops;
  }

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    const END = f.dur;
    this.bg.u.t!.value = t;
    this.bg.u.rec!.value = prog(t, 1.6, 3.0, ease.inOutCubic);
    this.bg.u.arcs!.value = prog(t, 2.8, 4.2, ease.outCubic);
    this.bg.u.spin!.value = -t * 1.2;
    this.bg.u.dim!.value = prog(t, END - 1.2, END - 0.2);
    this.bg.render(renderer, out);

    const c = this.L.ctx;
    this.L.clear();
    const wipe = prog(t, 4.2, 5.0, ease.outExpo);
    if (wipe > 0) {
      // right panel: slab + title
      const x0 = 1040;
      slab(c, x0 + (1 - wipe) * 900, 300, 780, 6, 0, rgba('bone', 0.9));
      slab(c, x0 + (1 - wipe) * 900, 306, 120, 26, 0, rgba('bone', 0.9));
      label(c, 'NEW TITLE · 2D PIXEL NARRATIVE PUZZLE', x0 + 140 + (1 - wipe) * 900, 326, { size: 13, col: rgba('bone', 0.7) });
      const ta = prog(t, 4.6, 5.4, ease.outCubic);
      c.save();
      c.globalAlpha = ta;
      // the title: tight, heavy, a red slash through the 谐 (detuned)
      zh(c, '失谐周期', x0 - (1 - ta) * 40, 520, { size: 190, wt: 900, track: 4 });
      c.fillStyle = rgba('red');
      c.save(); c.translate(x0 + 290, 470); c.rotate(-0.5); c.fillRect(-120, -5, 240, 10); c.restore();
      c.font = '700 54px Archivo75';
      c.letterSpacing = '22px';
      c.fillStyle = rgba('bone', 0.9);
      c.textAlign = 'left';
      c.fillText(EN_TITLE, x0 + 6, 610);
      c.letterSpacing = '0px';
      c.restore();
      // meta rows
      const ma = prog(t, 5.6, 6.4);
      c.globalAlpha = ma;
      c.fillStyle = rgba('bone', 0.2); c.fillRect(x0, 660, 780, 1);
      zh(c, '以音乐与记忆为线索的 2D 像素叙事解谜', x0, 706, { size: 26, wt: 500, col: rgba('bone', 0.85), track: 2 });
      label(c, 'TAPTAP SPOTLIGHT GAME JAM 2026', x0, 754, { size: 13, col: rgba('bone', 0.5) });
      label(c, 'THEME · 涌现 EMERGENCE', x0 + 780, 754, { size: 13, col: rgba('cyan', 0.85), align: 'right' });
      barcode(c, x0, 780, 220, 26, 2026, rgba('bone', 0.4));
      c.globalAlpha = 1;
      // last line of the synopsis
      const k = prog(t, 7.0, 9.4);
      const la = 1 - prog(t, END - 1.4, END - 0.6);
      c.globalAlpha = la;
      zh(c, typed('直到你终于听懂，', k * 1.7), x0, 900, { size: 32, wt: 300, track: 6, col: rgba('bone', 0.9) });
      zh(c, typed('那段旋律为何始终没有结束。', (k - 0.4) * 1.7), x0, 950, { size: 32, wt: 300, track: 6, col: rgba('bone', 0.9) });
      c.globalAlpha = 1;
    }
    // final card: TapTap tag (after the line)
    const fa = window01(t, 10.4, END - 0.3, 0.4, 0.3);
    if (fa > 0) {
      c.globalAlpha = fa;
      c.fillStyle = rgba('bone'); c.fillRect(W - 520, 150, 400, 64);
      zh(c, 'TapTap 敬请关注', W - 500, 194, { size: 26, wt: 800, col: rgba('ink') });
      label(c, 'COMING SOON', W - 140, 194, { size: 13, col: rgba('ink', 0.6), align: 'right' });
      c.globalAlpha = 1;
    }
    comp.draw(renderer, this.L.upload(), out);
    return { hud: 1 - prog(t, END - 1.4, END - 0.6), bloom: 0.9, bloomThreshold: 0.8, hudTag: '', fade: prog(t, END - 0.6, END) };
  }
}
