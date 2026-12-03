// 69–78 s. Same melody, two times. Split screen: left the child's piano score (young,
// warm), right the studio session years later (cold). A shared waveform runs under both.
// The same word lands in red on each side: "重来。" Then everything cuts to black and the
// question from the synopsis: "你记得它，却想不起自己为什么害怕。"
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass, Layer2D, W, H } from '../engine/gl';
import { rgba } from '../engine/palette';
import { ease, hash, noise1, prog, pulse, window01 } from '../engine/util';
import { label, slab, stripes, typed, zh } from './_kit';

const HIT1 = 2.2, HIT2 = 3.7, CUT = 5.4;

export default class Redo extends Scene {
  bg = new FSPass(/* glsl */ `
    uniform float t, split, cut;
    void main() {
      vec2 p = FRAG_PX;
      float x = vUv.x;
      // left: warm paper; right: cold studio blue; diagonal seam
      float seam = x + (vUv.y - 0.5) * 0.12;
      vec3 L = mix(vec3(0.82, 0.70, 0.52), vec3(0.95, 0.88, 0.74), vUv.y);
      vec3 R = mix(vec3(0.010, 0.018, 0.030), vec3(0.03, 0.05, 0.08), vUv.y);
      R += C_CYAN * 0.02 * (0.5 + 0.5 * sin(p.y * 0.5));
      vec3 col = mix(L, R, smoothstep(split - 0.001, split + 0.001, seam));
      col = mix(col, vec3(0.004), cut);
      fragColor = vec4(col, 1.0);
    }`, { t: { value: 0 }, split: { value: 0.5 }, cut: { value: 0 } });
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    const split = 0.5 + 0.5 * (1 - prog(t, 0, 0.6, ease.outExpo));
    const cut = t >= CUT ? 1 : 0;
    this.bg.u.t!.value = t;
    this.bg.u.split!.value = split;
    this.bg.u.cut!.value = cut;
    this.bg.render(renderer, out);
    const c = this.L.ctx;
    this.L.clear();

    if (!cut) {
      // left: staff paper with notes, a red pencil cross on the wrong one
      label(c, 'PRACTICE ROOM · AGE 9', 140, 180, { size: 14, col: rgba('ink', 0.6) });
      for (let st = 0; st < 2; st++) {
        const y0 = 330 + st * 200;
        for (let i = 0; i < 5; i++) { c.fillStyle = rgba('ink', 0.45); c.fillRect(140, y0 + i * 18, 700, 2); }
        for (let n = 0; n < 9; n++) {
          const nx = 190 + n * 72, ny = y0 + 18 * 4 - Math.floor(hash(n, st) * 7) * 9;
          c.fillStyle = rgba('ink', 0.85);
          c.beginPath(); c.ellipse(nx, ny, 11, 8, -0.4, 0, Math.PI * 2); c.fill();
          c.fillRect(nx + 9, ny - 58, 3, 58);
        }
      }
      // the mistake
      const mk = prog(t, HIT1 - 0.2, HIT1, ease.outCubic);
      c.strokeStyle = rgba('red', 0.9); c.lineWidth = 6;
      c.beginPath(); c.moveTo(520, 360); c.lineTo(520 + 60 * mk, 360 + 60 * mk); c.stroke();
      c.beginPath(); c.moveTo(580, 360); c.lineTo(580 - 60 * mk, 360 + 60 * mk); c.stroke();
      zh(c, typed('“等你弹对了，再继续。”', prog(t, 0.6, 2.0)), 140, 870, { size: 34, wt: 500, serif: true, col: rgba('ink', 0.8) });

      // right: studio session, take counter and a level meter
      label(c, 'STUDIO B · SESSION LOG', 1180, 180, { size: 14, col: rgba('bone', 0.6) });
      const take = 1 + Math.floor(Math.min(t, HIT2) * 3.2);
      c.font = '900 220px Archivo62';
      c.fillStyle = rgba('bone', 0.9);
      c.textAlign = 'right';
      c.fillText(`TAKE ${String(take).padStart(2, '0')}`, W - 140, 460);
      c.textAlign = 'left';
      for (let i = 0; i < 24; i++) {
        const v = 0.5 + 0.5 * noise1(t * 6 + i * 0.4, 9);
        c.fillStyle = i > 18 ? rgba('red', 0.9) : rgba('cyan', 0.8);
        c.fillRect(1180 + i * 26, 560 - v * 80, 18, v * 80);
      }
      stripes(c, 1180, 580, 600, 10, rgba('bone', 0.3), 14, 5, t * 60);
      zh(c, typed('“再来一遍。”', prog(t, 2.4, 3.4)), 1180, 870, { size: 34, wt: 500, serif: true, col: rgba('bone', 0.85) });

      // shared waveform across the seam
      const y = 980;
      for (let i = 0; i < 200; i++) {
        const x = 140 + i * 8.2;
        const a = (0.3 + 0.7 * Math.abs(noise1(i * 0.21 + t * 4, 2))) * 30;
        c.fillStyle = x < W * split ? rgba('ink', 0.6) : rgba('cyan', 0.7);
        c.fillRect(x, y - a, 4, a * 2);
      }
      label(c, 'SAME MELODY · 同一段旋律', W / 2, 930, { size: 13, col: rgba('red', 0.9), align: 'center' });

      // "重来。" stamps, one per side
      for (const [hit, x, y] of [[HIT1, 480, 720], [HIT2, 1480, 720]] as const) {
        const k = prog(t, hit, hit + 0.14, ease.outBack);
        if (t < hit) continue;
        c.save();
        c.translate(x, y);
        c.scale(1.6 - 0.6 * k, 1.6 - 0.6 * k);
        c.rotate(-0.06);
        slab(c, -230, -110, 460, 150, -20, rgba('red'));
        zh(c, '重来。', 0, 10, { size: 120, wt: 900, align: 'center', col: rgba('bone'), track: 8 });
        c.restore();
      }
    } else {
      // the question
      const k = prog(t, CUT + 0.3, CUT + 2.2);
      c.textAlign = 'center';
      zh(c, typed('你记得它，', k * 1.8), W / 2, H / 2 - 20, { size: 64, wt: 300, align: 'center', track: 10 });
      zh(c, typed('却想不起自己为什么害怕。', (k - 0.4) * 1.7), W / 2, H / 2 + 80, { size: 64, wt: 300, align: 'center', track: 10 });
    }
    comp.draw(renderer, this.L.upload(), out);
    const hit = Math.max(pulse(t, HIT1, 0.08), pulse(t, HIT2, 0.08));
    return {
      hud: cut ? 0.4 : 1, bloom: 0.4, paper: 0, hudTag: cut ? '' : 'RECORD 03', hudNote: cut ? '' : '相同的旋律',
      shake: [hit * 10 * Math.sin(t * 97), hit * 6] as [number, number], flash: hit * 0.15 + pulse(t, CUT, 0.05) * 0.4,
      vignette: cut ? 0.6 : 0.3, fade: 1 - window01(t, 0, f.dur, 0.01, 0.4),
    };
  }
}
