// 45–57 s. The repair workbench UI (gameplay): left a tool rail (speed 33/45, stylus A/B,
// tracks melody / backing / ambience), centre two decks R01 and R02 with their event
// timelines. The player sets 45 RPM, swaps the stylus, then slides R02 by beats until the
// three knocks (short short long) drop into R01's gap: the lane lights and "MATCH" lands.
import type * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { Layer2D, W, H, clearRT } from '../engine/gl';
import { LIN, rgba } from '../engine/palette';
import { clamp, ease, hash, keys, prog, pulse, window01 } from '../engine/util';
import { brackets, dotGrid, label, slab, stripes, tri, typed, zh } from './_kit';
import { BEAT } from '../engine/beat';

// steps of the puzzle (local seconds)
const T_SPEED = 1.4, T_STYLUS = 2.6, T_TRACK = 3.8, T_SLIDE0 = 5.2, T_MATCH = 7.4;

export default class Bench extends Scene {
  L = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    clearRT(renderer, out, LIN.ink);
    const c = this.L.ctx;
    this.L.clear();
    dotGrid(c, rgba('bone', 0.05), 40, 1);
    const ui = prog(t, 0, 0.6, ease.outCubic);

    // ---------------- tool rail (left)
    const rx = 120 - (1 - ui) * 300, ry = 170;
    c.fillStyle = 'rgba(21,26,33,0.95)'; c.fillRect(rx, ry, 380, 760);
    c.fillStyle = rgba('bone'); c.fillRect(rx, ry, 380, 56);
    zh(c, '修复工作台', rx + 24, ry + 40, { size: 26, wt: 900, col: rgba('ink') });
    label(c, 'BENCH', rx + 356, ry + 36, { size: 13, col: rgba('ink', 0.6), align: 'right' });
    const group = (y: number, title: string, en: string) => {
      label(c, en, rx + 24, y, { size: 11, col: rgba('bone', 0.45) });
      zh(c, title, rx + 24, y + 30, { size: 20, wt: 700, col: rgba('bone', 0.9) });
    };
    const toggle = (x: number, y: number, w: number, text: string, on: boolean, col = 'cyan', press = 0) => {
      c.fillStyle = on ? rgba(col) : 'rgba(255,255,255,0.06)';
      c.fillRect(x, y + press * 3, w, 44);
      c.strokeStyle = rgba(on ? col : 'bone', on ? 1 : 0.25); c.lineWidth = 1.5;
      c.strokeRect(x + 0.5, y + 0.5 + press * 3, w - 1, 43);
      label(c, text, x + w / 2, y + 28 + press * 3, { size: 16, col: on ? rgba('ink') : rgba('bone', 0.7), align: 'center', wt: 600, track: 2 });
    };
    group(ry + 100, '转速', 'SPEED');
    const s45 = t >= T_SPEED;
    toggle(rx + 24, ry + 146, 150, '33', !s45, 'cyan');
    toggle(rx + 190, ry + 146, 150, '45', s45, 'cyan', pulse(t, T_SPEED, 0.08));
    group(ry + 236, '唱针', 'STYLUS');
    const sB = t >= T_STYLUS;
    toggle(rx + 24, ry + 282, 150, 'A · 圆针', !sB, 'cyan');
    toggle(rx + 190, ry + 282, 150, 'B · 椭圆针', sB, 'cyan', pulse(t, T_STYLUS, 0.08));
    group(ry + 372, '音轨', 'TRACKS');
    const amb = prog(t, T_TRACK, T_TRACK + 0.6, ease.outCubic);
    const faders: [string, number][] = [['旋律', 0.8 - 0.5 * amb], ['伴奏', 0.55 - 0.35 * amb], ['环境', 0.25 + 0.7 * amb]];
    faders.forEach(([n, v], i) => {
      const y = ry + 430 + i * 56;
      zh(c, n, rx + 24, y + 22, { size: 18, wt: 500, col: rgba('bone', 0.8) });
      c.fillStyle = 'rgba(255,255,255,0.08)'; c.fillRect(rx + 90, y + 10, 250, 6);
      c.fillStyle = rgba(i === 2 ? 'amber' : 'cyan'); c.fillRect(rx + 90, y + 10, 250 * v, 6);
      c.fillStyle = rgba('bone'); c.fillRect(rx + 90 + 250 * v - 5, y, 10, 26);
    });
    group(ry + 610, '双盘偏移', 'OFFSET');
    const beats = Math.round(keys(t, [[T_SLIDE0, 0], [T_SLIDE0 + 0.6, 1, ease.inOutCubic], [T_SLIDE0 + 1.2, 1], [T_SLIDE0 + 1.8, 2, ease.inOutCubic]]) * 100) / 100;
    for (let k = 0; k < 4; k++) toggle(rx + 24 + k * 84, ry + 656, 72, `+${k}`, Math.round(beats) === k, 'amber');

    // ---------------- decks (centre/right)
    const dx = 560, dw = W - dx - 120;
    const lane = (y: number, name: string, sub: string, events: { at: number; len: number; kind: 'note' | 'gap' | 'knock' | 'rain' }[], off: number, reveal: number) => {
      c.fillStyle = 'rgba(21,26,33,0.92)'; c.fillRect(dx, y, dw, 220);
      c.fillStyle = rgba('bone', 0.9); c.fillRect(dx, y, 8, 220);
      zh(c, name, dx + 30, y + 40, { size: 24, wt: 800 });
      label(c, sub, dx + 30, y + 64, { size: 12, col: rgba('bone', 0.5) });
      // beat grid: 8 beats
      const gx = dx + 30, gw = dw - 60, gy = y + 92, gh = 100;
      for (let b = 0; b <= 8; b++) {
        c.fillStyle = rgba('bone', b % 4 === 0 ? 0.3 : 0.1);
        c.fillRect(gx + (gw * b) / 8, gy, 1, gh);
        if (b < 8) label(c, String(b + 1), gx + (gw * b) / 8 + 6, gy - 6, { size: 10, col: rgba('bone', 0.35) });
      }
      const bw = gw / 8;
      for (const e of events) {
        const x = gx + (e.at + off) * bw;
        const w = e.len * bw;
        if (e.kind === 'note') { c.fillStyle = rgba('cyan', 0.8); c.fillRect(x + 4, gy + 30, w - 8, 40); }
        if (e.kind === 'gap') {
          c.strokeStyle = rgba('red', 0.9); c.setLineDash([6, 6]); c.lineWidth = 2;
          c.strokeRect(x + 4, gy + 14, w - 8, 72); c.setLineDash([]);
          label(c, 'GAP', x + w / 2, gy + gh + 2, { size: 11, col: rgba('red'), align: 'center' });
        }
        if (e.kind === 'rain') {
          for (let i = 0; i < 26; i++) {
            const xx = gx + hash(i, 61) * gw, hh = 6 + hash(i, 62) * 30;
            c.fillStyle = rgba('bone', 0.12); c.fillRect(xx, gy + 50 - hh / 2, 3, hh);
          }
        }
        if (e.kind === 'knock' && reveal > 0) {
          c.fillStyle = rgba('amber', reveal);
          c.fillRect(x + 4, gy + 22, w - 8, 56);
        }
      }
    };
    lane(220, '第一张 · R01', 'MELODY · 33 RPM', [
      { at: 0, len: 1, kind: 'note' }, { at: 1, len: 1, kind: 'note' }, { at: 2, len: 1, kind: 'note' },
      { at: 3, len: 1, kind: 'gap' },
      { at: 4, len: 1, kind: 'note' }, { at: 5, len: 1, kind: 'note' }, { at: 6, len: 1, kind: 'note' }, { at: 7, len: 1, kind: 'note' },
    ], 0, 0);
    const reveal = clamp((t >= T_STYLUS ? 0.35 : 0) + 0.65 * amb);
    lane(480, '第二张 · R02', s45 ? `RAIN + KNOCK · 45 RPM · ${sB ? 'STYLUS B' : 'STYLUS A'}` : 'RAIN + ??? · 33 RPM · 读取不稳定', [
      { at: 0, len: 8, kind: 'rain' },
      { at: 1.05, len: 0.2, kind: 'knock' }, { at: 1.3, len: 0.2, kind: 'knock' }, { at: 1.55, len: 0.42, kind: 'knock' },
    ], beats, s45 ? reveal : 0);
    // before 45 rpm, R02 lane is noisy static
    if (!s45) {
      for (let i = 0; i < 60; i++) {
        const x = dx + 30 + hash(i, Math.floor(t * 12)) * (dw - 60);
        c.fillStyle = rgba('bone', 0.2 * hash(i, 5)); c.fillRect(x, 572 + hash(i, 6) * 100, 2 + hash(i, 7) * 20, 2);
      }
    }

    // the match: R01's gap lights, knocks bracket, a link line between lanes
    const mk = prog(t, T_MATCH, T_MATCH + 0.4, ease.outCubic);
    if (mk > 0) {
      const gx = dx + 30, bw = (dw - 60) / 8;
      const x = gx + 3 * bw;
      c.fillStyle = rgba('amber', 0.85 * mk);
      for (const [a, l] of [[0.05, 0.2], [0.3, 0.2], [0.55, 0.42]] as const) c.fillRect(x + a * bw + 4, 220 + 92 + 22, l * bw - 8, 56);
      c.strokeStyle = rgba('amber', mk); c.lineWidth = 2;
      c.beginPath(); c.moveTo(x + bw / 2, 220 + 200); c.lineTo(x + bw / 2, 480 + 110); c.stroke();
      brackets(c, x - 6, 220 + 80, bw + 12, 480 + 200 - 220 - 80 + 10, 18, rgba('amber', mk), 3);
      // sequence readout
      const sy = 760;
      c.fillStyle = 'rgba(21,26,33,0.95)'; c.fillRect(dx, sy, dw, 170);
      c.fillStyle = rgba('amber'); c.fillRect(dx, sy, 8, 170);
      label(c, 'EVENT SEQUENCE · 事件序列', dx + 30, sy + 40, { size: 13, col: rgba('bone', 0.55) });
      const seq = ['短', '短', '长'];
      seq.forEach((s, i) => {
        const a = prog(t, T_MATCH + 0.3 + i * 0.25, T_MATCH + 0.5 + i * 0.25);
        c.globalAlpha = a;
        const x0 = dx + 30 + i * 120;
        c.fillStyle = rgba('amber'); c.fillRect(x0, sy + 64, i === 2 ? 100 : 40, 18);
        zh(c, s, x0, sy + 132, { size: 36, wt: 900, col: rgba('bone') });
        c.globalAlpha = 1;
      });
      const ta = prog(t, T_MATCH + 1.2, T_MATCH + 2.2);
      zh(c, typed('一张唱片的空白，是另一张唱片的回应。', ta), dx + 440, sy + 108, { size: 34, wt: 500, col: rgba('bone', 0.95), track: 3 });
      // MATCH stamp
      const sa = window01(t, T_MATCH, f.dur, 0.06, 0.01);
      c.save(); c.globalAlpha = sa;
      slab(c, W - 420, 150, 300, 56, -20, rgba('amber'));
      label(c, 'MATCH  ✓', W - 270, 188, { size: 22, col: rgba('ink'), align: 'center', wt: 600, track: 6 });
      c.restore();
    }

    // cursor that does the clicks
    const cp: [number, number][] = [[1100, 700], [rx + 265, ry + 168], [rx + 265, ry + 304], [rx + 90 + 250 * 0.95, ry + 430 + 112 + 13], [rx + 24 + 84 + 36, ry + 678], [rx + 24 + 168 + 36, ry + 678], [1500, 860]];
    const ct = [0, T_SPEED - 0.3, T_STYLUS - 0.3, T_TRACK + 0.4, T_SLIDE0 + 0.3, T_SLIDE0 + 1.5, T_MATCH + 1.0];
    const kx = keys(t, ct.map((tt, i) => [tt, cp[i]![0], ease.inOutCubic] as [number, number, (x: number) => number]));
    const ky = keys(t, ct.map((tt, i) => [tt, cp[i]![1], ease.inOutCubic] as [number, number, (x: number) => number]));
    if (t < T_MATCH + 1.2) {
      c.fillStyle = rgba('bone');
      c.beginPath(); c.moveTo(kx, ky); c.lineTo(kx, ky + 26); c.lineTo(kx + 7, ky + 20); c.lineTo(kx + 12, ky + 30); c.lineTo(kx + 16, ky + 28); c.lineTo(kx + 11, ky + 18); c.lineTo(kx + 19, ky + 18); c.closePath(); c.fill();
    }
    // step hint (top centre)
    const hint = t < T_SPEED ? '依据封套附纸，选择转速' : t < T_STYLUS ? '读取不稳定 —— 更换唱针' : t < T_SLIDE0 ? '调高环境声，寻找雨里的声音' : t < T_MATCH ? '错位叠放两张唱片' : '';
    if (hint) {
      tri(c, dx + 12, 160, 9, rgba('cyan'), 0);
      zh(c, hint, dx + 30, 168, { size: 22, wt: 500, col: rgba('bone', 0.85) });
    }
    if (t < T_SPEED) stripes(c, dx, 196, dw, 6, rgba('cyan', 0.6), 16, 6, t * 40);

    comp.draw(renderer, this.L.upload(), out);
    // a soft bump on each knock after the match (on the beat grid)
    const kb = t > T_MATCH ? pulse((t - T_MATCH) % (BEAT * 4), 0, 0.12) : 0;
    return { hud: 1, bloom: 0.5, hudTag: 'RECORD 02', hudNote: '雨中的敲击', zoom: 1 + kb * 0.006 + prog(t, T_MATCH, f.dur) * 0.03, flash: pulse(t, T_MATCH, 0.12) * 0.12 };
  }
}
