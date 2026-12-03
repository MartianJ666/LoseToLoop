// 15–27 s. The pixel shop at night. Slow push from the window to the workbench; the HUD
// draws hotspot callouts (first-person point-and-click), the parcel opens, the note reads
// "请听到最后。". Ends tight on the turntable.
import type * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { Layer2D, W, H, clearRT } from '../engine/gl';
import { rgba } from '../engine/palette';
import { ease, keys, prog, window01 } from '../engine/util';
import { PixelLayer, brackets, innerVoice, label, tri, typed, zh } from './_kit';
import { drawShop, PW_, PH_, TT } from './_shop';

const S = W / PW_; // 5: canvas px → screen px

export default class Shop extends Scene {
  P = new PixelLayer(PW_, PH_);
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    clearRT(renderer, out, [0, 0, 0]);
    drawShop(this.P.ctx, { t, lamp: 0.6 + 0.4 * prog(t, 0.5, 2.5), parcel: true, note: t > 7.2, arm: 0, spin: 0, hand: window01(t, 8.6, 12.2, 0.8, 0.6) * 0.8 });
    // camera: wide → bench, then a push in on the turntable
    const zoom = keys(t, [[0, 1.0], [4, 1.08, ease.inOutCubic], [7.5, 1.35, ease.inOutCubic], [12, 2.1, ease.inOutCubic]]);
    const cx = keys(t, [[0, PW_ / 2], [4, 150, ease.inOutCubic], [7.5, 120, ease.inOutCubic], [12, TT.x, ease.inOutCubic]]);
    const cy = keys(t, [[0, PH_ / 2], [4, 120, ease.inOutCubic], [7.5, 150, ease.inOutCubic], [12, TT.y - 4, ease.inOutCubic]]);
    this.P.show(renderer, comp, out, { zoom, cx, cy });

    // map canvas px → screen px under the current camera
    const toS = (x: number, y: number) => ({ x: (x - cx) * S * zoom + W / 2, y: (y - cy) * S * zoom + H / 2 });

    const c = this.L.ctx;
    this.L.clear();
    // hotspot callouts
    const spot = (x: number, y: number, w: number, h: number, name: string, tag: string, a: number, col = rgba('cyan')) => {
      if (a <= 0) return;
      const p = toS(x, y), q = toS(x + w, y + h);
      c.globalAlpha = a;
      brackets(c, p.x, p.y, q.x - p.x, q.y - p.y, 14, col, 2);
      c.fillStyle = col;
      c.fillRect(p.x, p.y - 34, 6, 24);
      zh(c, name, p.x + 14, p.y - 14, { size: 22, wt: 600, col: rgba('bone') });
      label(c, tag, p.x + 14, p.y - 40, { size: 11, col: rgba('bone', 0.6) });
      c.globalAlpha = 1;
    };
    spot(18, 16, 120, 92, '窗外', 'HOTSPOT 01 · WINDOW', window01(t, 0.8, 4.0, 0.3, 0.4));
    spot(262, 8, 116, 112, '唱片架', 'HOTSPOT 02 · SHELF', window01(t, 1.6, 4.0, 0.3, 0.4));
    spot(40, 124, 72, 50, '包裹', 'HOTSPOT 03 · PARCEL', window01(t, 4.0, 7.6, 0.3, 0.3), rgba('amber'));
    spot(120, 178, 40, 22, '纸条', 'ITEM · NOTE', window01(t, 7.2, 9.0, 0.2, 0.3), rgba('amber'));
    spot(TT.x - 46, TT.y - 38, 100, 72, '唱机', 'HOTSPOT 04 · TURNTABLE', window01(t, 9.4, f.dur, 0.3, 0.01));

    // click cursor: pixel arrow that travels to each hotspot and "clicks"
    const cur = (x: number, y: number) => {
      const p = toS(x, y);
      c.fillStyle = rgba('bone');
      c.beginPath(); c.moveTo(p.x, p.y); c.lineTo(p.x, p.y + 26); c.lineTo(p.x + 7, p.y + 20); c.lineTo(p.x + 12, p.y + 30); c.lineTo(p.x + 16, p.y + 28); c.lineTo(p.x + 11, p.y + 18); c.lineTo(p.x + 19, p.y + 18); c.closePath(); c.fill();
    };
    const cxp = keys(t, [[0, 200], [1, 80, ease.inOutCubic], [2, 300, ease.inOutCubic], [4.3, 76, ease.inOutCubic], [7.4, 140, ease.inOutCubic], [9.6, TT.x + 10, ease.inOutCubic]]);
    const cyp = keys(t, [[0, 200], [1, 60, ease.inOutCubic], [2, 70, ease.inOutCubic], [4.3, 150, ease.inOutCubic], [7.4, 190, ease.inOutCubic], [9.6, TT.y - 10, ease.inOutCubic]]);
    if (t < 10.5) cur(cxp, cyp);
    // click ripples at the parcel and the note
    for (const tc of [4.6, 7.6, 9.9]) {
      const k = prog(t, tc, tc + 0.6);
      if (k > 0 && k < 1) {
        const p = toS(tc === 4.6 ? 76 : tc === 7.6 ? 140 : TT.x + 10, tc === 4.6 ? 150 : tc === 7.6 ? 190 : TT.y - 10);
        c.strokeStyle = rgba('bone', 1 - k); c.lineWidth = 2;
        c.beginPath(); c.arc(p.x, p.y, 8 + k * 50, 0, Math.PI * 2); c.stroke();
      }
    }

    // the note, read in a clean overlay (paper card, top-right)
    const na = window01(t, 7.8, 10.6, 0.35, 0.5);
    if (na > 0) {
      c.globalAlpha = na;
      const x = 1180, y = 230 - (1 - na) * 20;
      c.fillStyle = 'rgba(0,0,0,0.35)'; c.fillRect(x + 12, y + 14, 560, 230);
      c.fillStyle = '#F4F1E8'; c.fillRect(x, y, 560, 230);
      c.fillStyle = rgba('red'); c.fillRect(x, y, 10, 230);
      label(c, 'NOTE · 包裹内附', x + 40, y + 46, { col: rgba('ink', 0.5), size: 13 });
      zh(c, typed('请听到最后。', prog(t, 8.1, 9.2)), x + 40, y + 150, { size: 64, wt: 600, serif: true, col: rgba('ink', 0.9) });
      c.globalAlpha = 1;
    }

    // opening caption bottom-left
    const ca = window01(t, 0.6, 4.2, 0.5, 0.5);
    if (ca > 0) {
      c.globalAlpha = ca;
      c.fillStyle = 'rgba(10,12,16,0.75)'; c.fillRect(120, H - 250, 560, 110);
      c.fillStyle = rgba('cyan'); c.fillRect(120, H - 250, 6, 110);
      label(c, 'DAY 01  ·  23:52  ·  RAIN', 150, H - 212, { size: 13, col: rgba('bone', 0.6) });
      zh(c, '一家唱片行，开在雨里。', 150, H - 166, { size: 34, wt: 500 });
      c.globalAlpha = 1;
    }
    // inner voice when the hand reaches the turntable
    const ia = window01(t, 10.2, f.dur, 0.2, 0.3);
    if (ia > 0) innerVoice(c, '……这首歌，我好像听过。', prog(t, 10.2, 11.4), { alpha: ia });
    // click prompt
    if (t > 10 && t < 11.6) {
      const p = toS(TT.x - 46, TT.y - 10);
      tri(c, p.x - 40, p.y, 10, rgba('cyan'), 2);
      label(c, '放下唱针', p.x - 60, p.y + 6, { size: 18, col: rgba('bone', 0.9), align: 'right' });
    }

    comp.draw(renderer, this.L.upload(), out);
    return { hud: 1, bloom: 0.5, hudTag: 'RECORD SHOP', hudNote: '唱片行 · 雨夜', fade: 1 - prog(t, 0, 0.25) };
  }
}
