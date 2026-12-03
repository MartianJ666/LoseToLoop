// 9–15 s. Flat graphic card on paper: a black slab wipes in with the intake record.
// "暴雨过后" / "五张无名旧唱片，寄到了店里。" and a parcel with a smeared postmark.
import type * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { Layer2D, W, H, clearRT } from '../engine/gl';
import { LIN, rgba } from '../engine/palette';
import { ease, prog, window01, hash } from '../engine/util';
import { barcode, brackets, dotGrid, label, slab, stripes, typed, zh } from './_kit';

export default class Parcel extends Scene {
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    clearRT(renderer, out, LIN.bone);
    const t = f.lt, c = this.L.ctx;
    this.L.clear();
    dotGrid(c, rgba('ink', 0.08), 48, 1.2);

    // left: black slab sweeping in (skewed)
    const sw = prog(t, 0.0, 0.55, ease.outExpo);
    const sx = -1000 + sw * 1000;
    slab(c, sx - 200, 0, 1240, H, -160, rgba('ink'));
    // red accent strip along its edge
    const rs = prog(t, 0.25, 0.8, ease.outExpo);
    slab(c, sx + 1040, 0, 26 * rs, H, -160, rgba('red'));

    // headline inside the slab
    const hk = prog(t, 0.45, 1.1, ease.outCubic);
    c.save();
    c.globalAlpha = hk;
    label(c, 'INTAKE LOG  //  NO.0417', 150, 230, { col: rgba('bone', 0.55), size: 14 });
    zh(c, '暴雨过后', 140 - (1 - hk) * 60, 400, { size: 140, wt: 900, track: 6 });
    c.restore();
    const k2 = prog(t, 1.2, 2.4);
    zh(c, typed('五张无名旧唱片，', k2), 150, 500, { size: 44, wt: 400, track: 4, col: rgba('bone', 0.9) });
    const k3 = prog(t, 2.3, 3.2);
    zh(c, typed('寄到了店里。', k3), 150, 566, { size: 44, wt: 400, track: 4, col: rgba('bone', 0.9) });

    // spec rows
    const rows: [string, string][] = [['SENDER', '— 不明 —'], ['CONTENTS', 'LP ×5 / 无标签'], ['CONDITION', '受潮 · 划痕 · 底噪'], ['STATUS', '待修复']];
    rows.forEach(([k, v], i) => {
      const a = prog(t, 1.6 + i * 0.18, 2.0 + i * 0.18);
      if (a <= 0) return;
      c.globalAlpha = a;
      const y = 680 + i * 46;
      c.fillStyle = rgba('bone', 0.15);
      c.fillRect(150, y + 14, 520, 1);
      label(c, k, 150, y, { col: rgba('bone', 0.45), size: 13 });
      zh(c, v, 340, y + 2, { size: 22, wt: 500, col: i === 3 ? rgba('amber') : rgba('bone', 0.9) });
      c.globalAlpha = 1;
    });
    barcode(c, 150, 900, 300, 38, 417, rgba('bone', 0.5));
    label(c, '0417-RAIN-05', 150, 960, { col: rgba('bone', 0.4), size: 12 });

    // right: parcel, flat isometric-ish box with tape and postmark
    const pk = prog(t, 0.6, 1.4, ease.outBack);
    const bob = Math.sin(t * 1.4) * 4;
    const bx = 1180 + (1 - pk) * 400, by = 360 + bob;
    c.save();
    c.translate(bx, by);
    c.rotate(-0.06);
    // shadow
    c.fillStyle = rgba('ink', 0.12);
    c.fillRect(24, 34, 560, 380);
    // box
    c.fillStyle = '#C9B08A';
    c.fillRect(0, 0, 560, 380);
    // wet patches (darker, deterministic)
    for (let i = 0; i < 14; i++) {
      c.fillStyle = `rgba(90,62,36,${0.08 + hash(i, 4) * 0.12})`;
      const r = 20 + hash(i, 5) * 60;
      c.beginPath(); c.ellipse(hash(i, 6) * 560, 260 + hash(i, 7) * 120, r * 1.6, r * 0.6, 0, 0, Math.PI * 2); c.fill();
    }
    // tape
    c.fillStyle = 'rgba(236,228,200,0.85)';
    c.fillRect(250, 0, 60, 380);
    // label sticker
    c.fillStyle = rgba('bone');
    c.fillRect(40, 40, 180, 120);
    stripes(c, 40, 40, 180, 18, rgba('ink', 0.9), 12, 5);
    label(c, 'FRAGILE', 54, 86, { col: rgba('ink'), size: 14, wt: 600 });
    label(c, '易碎 · 唱片', 54, 112, { col: rgba('ink', 0.7), size: 12 });
    barcode(c, 54, 124, 150, 22, 9, rgba('ink', 0.8));
    // postmark: smeared double circle
    c.strokeStyle = rgba('red', 0.7);
    c.lineWidth = 4;
    c.beginPath(); c.arc(430, 110, 62, 0, Math.PI * 2); c.stroke();
    c.lineWidth = 2;
    c.beginPath(); c.arc(430, 110, 48, 0, Math.PI * 2); c.stroke();
    c.save(); c.translate(430, 110); c.rotate(0.3);
    label(c, '??.10.04', 0, 6, { col: rgba('red', 0.75), size: 15, align: 'center', wt: 600 });
    c.restore();
    for (let i = 0; i < 4; i++) { c.fillStyle = rgba('red', 0.5); c.fillRect(300 + i * 4, 90 + i * 12, 70, 3); }
    c.restore();

    // a note slip slides out of the box
    const nk = prog(t, 2.8, 3.8, ease.outCubic);
    if (nk > 0) {
      c.save();
      c.translate(1300, 760 - nk * 40 + bob);
      c.rotate(0.05);
      c.fillStyle = 'rgba(10,12,16,0.12)'; c.fillRect(10, 14, 420, 150);
      c.fillStyle = '#F4F1E8'; c.fillRect(0, 0, 420, 150);
      c.fillStyle = rgba('ink', 0.08);
      for (let i = 0; i < 4; i++) c.fillRect(24, 48 + i * 28, 372, 1);
      zh(c, typed('请听到最后。', prog(t, 3.3, 4.6)), 36, 92, { size: 38, wt: 500, serif: true, col: rgba('ink', 0.85) });
      c.restore();
    }

    // framing brackets + caption
    const fa = window01(t, 0.8, f.dur, 0.4, 0.01);
    c.globalAlpha = fa;
    brackets(c, 1140, 300, 680, 640, 28, rgba('ink', 0.6), 2);
    label(c, 'ITEM 01 / PARCEL', 1140, 290, { col: rgba('ink', 0.6), size: 13 });
    label(c, 'RCV 23:47', 1820, 290, { col: rgba('ink', 0.6), size: 13, align: 'right' });
    c.globalAlpha = 1;

    comp.draw(renderer, this.L.upload(), out);
    return { paper: 1, hud: 1, grain: 0.04, vignette: 0.12, bloom: 0.2, hudTag: 'PROLOGUE', hudNote: '雨夜 · 包裹' };
  }
}
