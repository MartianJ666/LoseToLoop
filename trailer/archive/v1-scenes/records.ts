// 27–36 s. The five records as archive files: a strip of five cards on a dark grid, each
// with its internal chapter tag, a spinning disc, condition bars and a stamp. The camera
// slides along; the active card lifts and lights. Ends on the line "五张唱片，五把钥匙。"
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass, Layer2D, W, H } from '../engine/gl';
import { rgba } from '../engine/palette';
import { clamp, ease, keys, prog, window01 } from '../engine/util';
import { barcode, label, slab, stripes, typed, zh } from './_kit';

const RECS = [
  { no: '01', name: '熟悉的停顿', en: 'THE FAMILIAR PAUSE', col: 'cyan', rpm: '33', cond: [0.7, 0.4, 0.8] },
  { no: '02', name: '雨中的敲击', en: 'KNOCKS IN THE RAIN', col: 'amber', rpm: '45', cond: [0.5, 0.75, 0.3] },
  { no: '03', name: '相同的旋律', en: 'THE SAME MELODY', col: 'bone', rpm: '33', cond: [0.6, 0.6, 0.6] },
  { no: '04', name: '未删掉的声音', en: 'THE UNDELETED', col: 'red', rpm: '33', cond: [0.3, 0.9, 0.2] },
  { no: '05', name: '无名的回应', en: 'NAMELESS REPLY', col: 'ash', rpm: '??', cond: [0.1, 0.1, 0.1] },
] as const;

export default class Records extends Scene {
  bg = new FSPass(/* glsl */ `
    uniform float t;
    void main() {
      vec2 p = FRAG_PX;
      vec3 col = mix(C_INK, C_INK2, vUv.y * 0.6);
      // fine grid + a slow scanline sweep
      vec2 g = abs(fract(p / 60.0) - 0.5);
      float line = pxLine(min(g.x, g.y) * 60.0, 0.0, 1.0);
      col += vec3(0.012, 0.016, 0.02) * line;
      float sweep = exp(-pow((vUv.y - fract(t * 0.18)) * 30.0, 2.0));
      col += C_CYAN * 0.015 * sweep;
      fragColor = vec4(col, 1.0);
    }`, { t: { value: 0 } });
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    this.bg.u.t!.value = t;
    this.bg.render(renderer, out);
    const c = this.L.ctx;
    this.L.clear();

    // focus moves record by record: 0 → 4 over ~6.4 s
    const focus = keys(t, [[0.4, 0], [1.6, 1, ease.inOutCubic], [2.8, 2, ease.inOutCubic], [4.0, 3, ease.inOutCubic], [5.4, 4, ease.inOutCubic]]);
    const CW = 360, GAP = 40;
    const camX = W / 2 - (focus * (CW + GAP) + CW / 2) - 40;
    const outro = prog(t, 6.4, 7.4, ease.inOutCubic);

    RECS.forEach((r, i) => {
      const d = Math.abs(i - focus);
      const act = clamp(1 - d);
      const appear = prog(t, i * 0.12, 0.5 + i * 0.12, ease.outCubic);
      const x = camX + i * (CW + GAP) + 40;
      const y = 250 - act * 30 + (1 - appear) * 80 + outro * (i - 2) * 0;
      const h = 600;
      c.save();
      c.globalAlpha = appear * (0.45 + 0.55 * act) * (1 - outro * 0.75);
      // card
      c.fillStyle = act > 0.5 ? '#ECEAE4' : '#1A2029';
      c.fillRect(x, y, CW, h);
      const ink = act > 0.5 ? 'ink' : 'bone';
      // header bar
      c.fillStyle = rgba(r.col);
      c.fillRect(x, y, CW, 8);
      label(c, `RECORD`, x + 24, y + 48, { size: 13, col: rgba(ink, 0.55) });
      c.font = '900 120px Archivo62';
      c.fillStyle = rgba(ink, 0.95);
      c.textAlign = 'right';
      c.fillText(r.no, x + CW - 20, y + 120);
      c.textAlign = 'left';
      // disc
      const dcx = x + CW / 2, dcy = y + 260, R = 110;
      c.fillStyle = '#0A0B0D';
      c.beginPath(); c.arc(dcx, dcy, R, 0, Math.PI * 2); c.fill();
      c.strokeStyle = 'rgba(255,255,255,0.06)'; c.lineWidth = 1;
      for (let k = 40; k < R - 4; k += 5) { c.beginPath(); c.arc(dcx, dcy, k, 0, Math.PI * 2); c.stroke(); }
      const sp = t * (1 + act * 2.5) + i;
      c.fillStyle = 'rgba(255,255,255,0.10)';
      c.beginPath(); c.moveTo(dcx, dcy); c.arc(dcx, dcy, R - 3, -2.4, -2.05); c.closePath(); c.fill();
      c.beginPath(); c.moveTo(dcx, dcy); c.arc(dcx, dcy, R - 3, 0.74, 1.09); c.closePath(); c.fill();
      c.fillStyle = rgba(r.col === 'bone' ? 'paper' : r.col, 0.9);
      c.beginPath(); c.arc(dcx, dcy, 34, 0, Math.PI * 2); c.fill();
      c.fillStyle = 'rgba(0,0,0,0.6)';
      c.fillRect(dcx + Math.cos(sp) * 18 - 3, dcy + Math.sin(sp) * 18 - 3, 6, 6);
      c.beginPath(); c.arc(dcx, dcy, 3, 0, Math.PI * 2); c.fill();
      // name
      zh(c, r.name, x + 24, y + 432, { size: 38, wt: 800, col: rgba(ink) });
      label(c, r.en, x + 24, y + 462, { size: 12, col: rgba(ink, 0.5) });
      // condition bars
      ['NOISE', 'WEAR', 'SIGNAL'].forEach((k, j) => {
        const yy = y + 498 + j * 22;
        label(c, k, x + 24, yy + 8, { size: 10, col: rgba(ink, 0.5) });
        c.fillStyle = rgba(ink, 0.12); c.fillRect(x + 110, yy, 200, 8);
        c.fillStyle = rgba(r.col === 'bone' || r.col === 'ash' ? ink : r.col, 0.85);
        c.fillRect(x + 110, yy, 200 * r.cond[j]! * prog(t, 0.3 + i * 0.12, 1.2 + i * 0.12, ease.outCubic), 8);
      });
      label(c, `${r.rpm} RPM`, x + CW - 24, y + 48, { size: 13, col: rgba(ink, 0.55), align: 'right' });
      barcode(c, x + 24, y + h - 30, 120, 14, i * 7 + 3, rgba(ink, 0.4));
      // record 05 is sealed: hazard band and lock
      if (i === 4) {
        stripes(c, x, y + 330, CW, 34, rgba('red', 0.85), 18, 8, t * 30);
        zh(c, '未解锁', x + CW / 2, y + 356, { size: 22, wt: 800, align: 'center', col: rgba('bone'), track: 6 });
      }
      c.restore();
    });

    // left column title
    const ta = window01(t, 0.2, 6.6, 0.5, 0.4);
    c.globalAlpha = ta;
    label(c, 'ARCHIVE // UNLABELED LP ×5', 140, 160, { size: 14, col: rgba('bone', 0.6) });
    c.fillStyle = rgba('bone', 0.25); c.fillRect(140, 176, 640, 1);
    c.globalAlpha = 1;
    // bottom tagline under the cards
    const k = prog(t, 1.0, 3.0);
    zh(c, typed('调整转速、替换唱针、组合音轨，', k), 140, 960, { size: 28, wt: 400, track: 4, col: rgba('bone', 0.8 * (1 - outro)) });
    zh(c, typed('让隐藏在底噪中的声音浮现。', prog(t, 3.0, 4.8)), 140, 1004, { size: 28, wt: 400, track: 4, col: rgba('bone', 0.8 * (1 - outro)) });

    // outro statement: slabs + big type
    if (outro > 0) {
      const sx = -W + outro * W;
      slab(c, sx, 420, W + 200, 240, -60, rgba('bone', 0.96));
      slab(c, sx + 40, 660, 600, 14, -4, rgba('red'));
      zh(c, '五张唱片，', 220 + (1 - outro) * -200, 580, { size: 120, wt: 900, col: rgba('ink'), track: 6 });
      zh(c, '五把钥匙。', 900 + (1 - outro) * -400, 580, { size: 120, wt: 900, col: rgba('red'), track: 6 });
      label(c, 'FIVE RECORDS · FIVE KEYS', 1700, 460, { size: 13, col: rgba('ink', 0.6), align: 'right' });
    }

    comp.draw(renderer, this.L.upload(), out);
    return { hud: 1, bloom: 0.45, hudTag: 'ARCHIVE', hudNote: '五张无名唱片', shake: t > 6.4 && t < 6.7 ? [Math.sin(t * 90) * 4 * (6.7 - t) * 3, 0] as [number, number] : [0, 0] as [number, number] };
  }
}
