// 57–69 s. Present desk and remembered desk line up. The pixel shop holds still; a ripple
// wipe opens from the knock marks on the desk and inside it the same desk, years ago,
// in warm daylight: a child at the piano, someone tapping the desk. The knocks pulse
// (short short long) in amber. Text: "原先像干扰的声音，" / "是有人在等你找回节奏。"
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass, Layer2D, W, H } from '../engine/gl';
import { rgba } from '../engine/palette';
import { clamp, ease, keys, prog, pulse, window01 } from '../engine/util';
import { PixelLayer, glf, innerVoice, label, zh } from './_kit';
import { drawPast, drawShop, PW_, PH_ } from './_shop';
import { BEAT } from '../engine/beat';

const S = W / PW_;
const KX = 76, KY = 197; // knock marks (canvas px)

/** Knock envelope: short short long, repeating every bar from local time t0. */
function knocks(t: number, t0: number) {
  if (t < t0) return 0;
  const u = (t - t0) % (BEAT * 4);
  return Math.max(pulse(u, 0, 0.09), pulse(u, BEAT * 0.5, 0.09), pulse(u, BEAT, 0.25));
}

export default class Memory extends Scene {
  now = new PixelLayer(PW_, PH_);
  past = new PixelLayer(PW_, PH_);
  A = (() => { const r = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType }); return r; })();
  B = (() => { const r = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType }); return r; })();
  mix = new FSPass(/* glsl */ `
    uniform sampler2D a, b; uniform vec2 c; uniform float r, t;
    void main() {
      vec2 p = FRAG_PX; p.y = ${glf(H)} - p.y;
      float d = length(p - c);
      // ripple-edged reveal: the edge wobbles like a water ring
      float edge = r + 14.0 * sin(d * 0.05 - t * 6.0) + 10.0 * snoise(vec2(atan(p.y - c.y, p.x - c.x) * 3.0, t * 0.6));
      float k = 1.0 - smoothstep(edge - 3.0, edge + 3.0, d);
      vec3 A = texture(a, vUv).rgb, B = texture(b, vUv).rgb;
      vec3 col = mix(A, B, k);
      // bright ring at the edge + faint echo rings outside
      float ring = exp(-pow((d - edge) / 3.0, 2.0));
      float echo = exp(-pow((d - edge - 60.0) / 2.0, 2.0)) * 0.4 + exp(-pow((d - edge - 130.0) / 2.0, 2.0)) * 0.2;
      col += vec3(1.0, 0.85, 0.6) * (ring * 1.4 + echo * step(1.0, r));
      fragColor = vec4(col, 1.0);
    }`, { a: { value: null }, b: { value: null }, c: { value: new THREE.Vector2() }, r: { value: 0 }, t: { value: 0 } });
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    const kn = knocks(t, 0.6);
    drawShop(this.now.ctx, { t: t + 30, lamp: 1, parcel: false, note: true, arm: 1, spin: t * 3.49, knock: kn });
    drawPast(this.past.ctx, { t, knock: kn, two: prog(t, 3.2, 5) });
    const zoom = keys(t, [[0, 1.6], [3, 1.25, ease.inOutCubic], [11, 1.05, ease.inOutCubic]]);
    const cx = keys(t, [[0, 110], [3, 150, ease.inOutCubic], [11, PW_ / 2, ease.inOutCubic]]);
    const cy = keys(t, [[0, 175], [3, 150, ease.inOutCubic], [11, PH_ / 2, ease.inOutCubic]]);
    const o = { zoom, cx, cy, mode: 'replace' as const };
    this.now.show(renderer, comp, this.A, o);
    this.past.show(renderer, comp, this.B, o);
    // knock mark position on screen; the reveal grows from there
    const sx = (KX - cx) * S * zoom + W / 2, sy = (KY - cy) * S * zoom + H / 2;
    const rad = keys(t, [[2.2, 0], [4.2, 520, ease.inOutCubic], [7.0, 760, ease.inOutCubic], [9.0, 2600, ease.inOutCubic], [10.4, 2600], [11.6, 0, ease.inOutCubic]]);
    this.mix.u.a!.value = this.A.texture;
    this.mix.u.b!.value = this.B.texture;
    (this.mix.u.c!.value as THREE.Vector2).set(sx, sy);
    this.mix.u.r!.value = rad;
    this.mix.u.t!.value = t;
    this.mix.render(renderer, out);

    const c = this.L.ctx;
    this.L.clear();
    // knock readout: three bars that pulse on the knocks
    const ra = window01(t, 0.6, 8.6, 0.4, 0.5);
    if (ra > 0) {
      c.globalAlpha = ra;
      label(c, 'KNOCK · 短 短 长', sx + 40, sy - 70, { size: 14, col: rgba('amber') });
      const u = (t - 0.6) % (BEAT * 4);
      [[0, 30], [BEAT * 0.5, 30], [BEAT, 80]].forEach(([at, w], i) => {
        const p = t > 0.6 ? pulse(u, at!, i === 2 ? 0.25 : 0.09) : 0;
        c.fillStyle = rgba('amber', 0.3 + 0.7 * p);
        c.fillRect(sx + 40 + [0, 44, 88][i]!, sy - 52, w!, 10 + p * 10);
      });
      c.globalAlpha = 1;
    }
    // lines
    const l1 = window01(t, 4.4, 11.4, 0.4, 0.5);
    if (l1 > 0) {
      const g = c.createLinearGradient(0, H - 330, 0, H - 90);
      g.addColorStop(0, 'rgba(10,12,16,0)'); g.addColorStop(0.35, `rgba(10,12,16,${0.7 * l1})`);
      g.addColorStop(0.75, `rgba(10,12,16,${0.7 * l1})`); g.addColorStop(1, 'rgba(10,12,16,0)');
      c.fillStyle = g; c.fillRect(0, H - 330, W, 240);
      innerVoice(c, '原先像干扰的声音，', prog(t, 4.4, 5.6), { y: H - 230, alpha: l1, size: 44 });
      innerVoice(c, '是有人在陪你找回节奏。', prog(t, 6.0, 7.4), { y: H - 160, alpha: l1, size: 44 });
    }
    // memory tag in the corner while the past is open
    const pa = clamp(rad / 600) * (1 - prog(t, 10.4, 11.4));
    if (pa > 0) {
      c.globalAlpha = pa;
      c.fillStyle = rgba('ink', 0.85); c.fillRect(W - 520, 150, 400, 86);
      c.fillStyle = rgba('amber'); c.fillRect(W - 520, 150, 6, 86);
      label(c, 'MEMORY · ????.??.??', W - 494, 182, { size: 13, col: rgba('bone', 0.6) });
      zh(c, '旧练习室 · 下午', W - 494, 220, { size: 26, wt: 700 });
      c.globalAlpha = 1;
    }
    comp.draw(renderer, this.L.upload(), out);
    return { hud: 1, bloom: 0.55, halation: 0.4, hudTag: 'MEMORY', hudNote: '现实与记忆重叠', paper: 0, zoom: 1 + kn * 0.004 };
  }
}
