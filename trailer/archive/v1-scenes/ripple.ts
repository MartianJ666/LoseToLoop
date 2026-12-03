// 0–9 s. Black. White rain ripples appear, more and faster, then the rings lock onto one
// centre and settle into the grooves of a record (the team's opening image).
// Text: the team's opening line, typed in the terminal voice.
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass, Layer2D, W, H } from '../engine/gl';
import { rgba } from '../engine/palette';
import { clamp, ease, hash, prog, window01 } from '../engine/util';
import { GLSL_RIPPLE, GLSL_VINYL, label, typed, zh } from './_kit';

const N = 64;

export default class Ripple extends Scene {
  drops: THREE.Vector3[] = [];
  bg = new FSPass(/* glsl */ `
    uniform vec3 drops[${N}];
    uniform float t, lock, rec, spin;
    ${GLSL_RIPPLE}
    ${GLSL_VINYL}
    void main() {
      vec2 p = FRAG_PX;
      p.y = ${H}.0 - p.y; // y down like the canvas
      vec2 C = vec2(${W / 2}.0, ${H / 2}.0);
      float s = 0.0;
      for (int i = 0; i < ${N}; i++) {
        vec3 d = drops[i];
        vec2 c = mix(d.xy, C, lock);
        s += ripple(p, c, t - d.z, 260.0, 2.6);
      }
      vec3 col = vec3(0.006, 0.007, 0.009) + vec3(0.85, 0.92, 1.0) * s * 0.55 * (1.0 - rec * 0.85);
      // the record surfaces under the locked rings
      vec4 v = vinyl(rot2(spin) * (p - C), 300.0, spin, t);
      col = mix(col, v.rgb + vec3(0.85, 0.92, 1.0) * s * 0.18, v.a * rec);
      fragColor = vec4(col, 1.0);
    }`, { drops: { value: [] as THREE.Vector3[] }, t: { value: 0 }, lock: { value: 0 }, rec: { value: 0 }, spin: { value: 0 } });
  text = new Layer2D();

  init() {
    // drop times: rate accelerates from ~0.7/s to ~14/s; last drops at the centre
    let t = 0.6;
    for (let i = 0; i < N; i++) {
      const x = 260 + hash(i, 1) * (W - 520), y = 160 + hash(i, 2) * (H - 320);
      this.drops.push(new THREE.Vector3(x, y, t));
      t += Math.max(0.055, 0.95 * Math.pow(0.85, i));
    }
    this.bg.u.drops!.value = this.drops;
  }

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    this.bg.u.t!.value = t;
    this.bg.u.lock!.value = prog(t, 5.6, 7.2, ease.inOutCubic) ;
    this.bg.u.rec!.value = prog(t, 6.2, 8.4, ease.inOutCubic);
    this.bg.u.spin!.value = -t * 3.49 * prog(t, 6.2, 9, ease.inCubic); // 33⅓ rpm ≈ 3.49 rad/s
    this.bg.render(renderer, out);

    const L = this.text, c = L.ctx;
    L.clear();
    const a = window01(t, 1.2, 6.4, 0.4, 0.6);
    if (a > 0) {
      c.globalAlpha = a;
      label(c, 'LTL // SIGNAL CHECK', 140, 150, { col: rgba('bone', 0.45), size: 13 });
      label(c, `NOISE FLOOR  -${(62 - clamp(t / 6) * 30).toFixed(1)} dB`, 140, 174, { col: rgba('bone', 0.3), size: 12 });
      const line = '针尖划过沟壑留下的频率，';
      const line2 = '是否真实存在？';
      const k1 = prog(t, 1.6, 3.4), k2 = prog(t, 3.6, 4.8);
      zh(c, typed(line, k1), 140, H - 210, { size: 42, wt: 300, track: 6 });
      zh(c, typed(line2, k2), 140, H - 150, { size: 42, wt: 300, track: 6 });
      // caret
      if (Math.floor(t * 2.5) % 2 === 0 && t < 6) {
        c.fillStyle = rgba('cyan', 0.9);
        const k = k2 > 0 ? 1 : 0;
        c.font = '300 42px NotoSans';
        c.letterSpacing = '6px';
        const w = c.measureText(typed(k ? line2 : line, k ? k2 : k1)).width;
        c.fillRect(140 + w + 4, H - (k ? 150 : 210) - 36, 3, 42);
        c.letterSpacing = '0px';
      }
      c.globalAlpha = 1;
    }
    comp.draw(renderer, L.upload(), out);
    return { hud: prog(t, 6.5, 8.5) * 0.9, bloom: 0.8, fade: 1 - prog(t, 0, 0.6) };
  }
}
