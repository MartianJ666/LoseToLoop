// The record shop at night, drawn as pixel art on a 384x216 canvas: cold blue-grey room,
// rain on the window, one warm lamp over the workbench, shelves of sleeves, the turntable,
// the owner at the window. Every shot after the opening is this one room; the loop takes its
// things away one by one (ShopOpts). drawPast is the remembered room in the same layout
// (warm daylight, piano, the one who knocked on the desk).
import { pxDisc, pxRain, px } from './_kit';
import { hash } from '../engine/util';

export const PW_ = 384, PH_ = 216;
/** Turntable platter centre and radius in canvas px. */
export const TT = { x: 228, y: 156, r: 30 };
/** Canvas px -> screen px at zoom 1. */
export const SHOP_S = 5;
/** Radius (screen px) of the smooth vector record that opens and closes the film at the screen centre. */
export const REC_R = 380;
/**
 * Zoom (camera centred on TT) at which the pixel record (radius TT.r - 1) is as big on screen as the
 * vector record. The match dissolves between the two happen at this camera.
 */
export const REC_MATCH_ZOOM = REC_R / ((TT.r - 1) * SHOP_S);
/**
 * The record's angle at trailer time t (rad, clockwise on screen). One clock for the whole film:
 * the record never stops turning across cuts. It appears at 6.6 s and spins up over ~2.4 s to 33⅓ rpm.
 */
export const recordAngle = (t: number) => {
  const w = 3.49, t0 = 6.6, ramp = 2.4;
  if (t <= t0) return 0;
  if (t < t0 + ramp) { const u = t - t0; return (w * u * u) / (2 * ramp); }
  return w * (ramp / 2 + (t - t0 - ramp));
};
/** Screen position of a canvas point under a PixelLayer camera (zoom, cx, cy). */
export const shopToScreen = (x: number, y: number, zoom: number, cx: number, cy: number) =>
  ({ x: (x - cx) * SHOP_S * zoom + 960, y: (y - cy) * SHOP_S * zoom + 540 });

const sleeveCols = ['#3d5161', '#6b3a3e', '#7d6a45', '#2f4a48', '#544463', '#7a4b33', '#3b4458', '#5d6b52'];

export interface ShopOpts {
  t: number;
  lamp?: number; // 0..1 warm lamp intensity
  spin?: number; // record angle (rad)
  record?: boolean; // record on platter
  arm?: number; // tonearm 0 = rest, 1 = on record
  past?: number; // 0..1 dissolve into the memory room (applied by the caller per region)
  parcel?: boolean;
  note?: boolean;
  hand?: number; // 0..1 a hand reaching toward the record from the bottom
  knock?: number; // 0..1 pulse: the desk "knock" marks glow
  // what is still there (the loop takes things away one by one)
  owner?: number; // 0..1 the owner at the window, back to camera; below 1 the figure peels away
  rainT?: number; // rain clock (defaults to t); hold it still to freeze the rain mid-air
  lights?: boolean; // city lights through the window
  sign?: boolean; // the shop name painted on the glass
  shelves?: number; // rows of sleeves left on the shelf (0..3)
  faceOut?: boolean; // the face-out sleeve
  wall?: number; // 0..1 the room itself (window, shelf, lamp fixture); 0 leaves only the bench
}

/**
 * Draw a pixel shape that dissolves: `k` 1 = whole, 0 = gone. Pixels leave in a fixed random
 * order and drift upward as they go. `rim` colours the right-hand edge (light from the lamp).
 */
export function dissolve(c: CanvasRenderingContext2D, x0: number, y0: number, x1: number, y1: number,
  inside: (x: number, y: number) => boolean, k: number, col: string, seed: number, rim?: string) {
  const gone = 1 - k;
  for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
    if (!inside(x, y)) continue;
    const h = hash(x, y, seed);
    const edge = rim && !inside(x + 1, y);
    if (h >= gone) { px(c, x, y, 1, 1, edge ? rim! : col); continue; }
    const a = (gone - h) / 0.18; // age since this pixel let go
    if (a < 1) px(c, x + Math.round(a * 6 * (hash(x, y, seed + 1) - 0.3)), y - Math.round(a * a * 26), 1, 1, edge ? rim! : col);
  }
}

/** The owner, standing at the window with their back to the room. */
const ownerShape = (x: number, y: number) => {
  const hx = x - 78, hy = y - 56;
  if (hx * hx + hy * hy <= 49) return true; // head
  if (y >= 62 && y < 67) return Math.abs(x - 78) <= 3; // neck
  if (y >= 67 && y <= 117) {
    const hw = y < 71 ? 9 + (y - 67) * 1.4 : 14 - (y - 71) * 0.05; // sloped shoulders, then the body
    return Math.abs(x - 78) <= hw;
  }
  return false;
};

/** Knock marks: two short, one long, scratched into the bench edge just in front of the window. */
export const KNOCK = { x: 108, y: 123 };
function knockMarks(c: CanvasRenderingContext2D, col: string) {
  px(c, 98, 122, 3, 2, col); px(c, 104, 122, 3, 2, col); px(c, 110, 122, 9, 2, col);
}

/** The owner silhouette; once the room is gone it lifts a little off the black so it can still be seen. */
export function drawOwner(c: CanvasRenderingContext2D, k: number, lamp = 1, wall = 1) {
  if (k <= 0) return;
  const m = 1 - wall;
  const col = `rgb(${Math.round(9 + 17 * m)},${Math.round(11 + 20 * m)},${Math.round(15 + 25 * m)})`;
  dissolve(c, 62, 48, 94, 117, ownerShape, k, col, 77, `rgba(255,170,90,${0.35 * lamp + 0.25 * m})`);
}

/** Draw the present-day shop. */
export function drawShop(c: CanvasRenderingContext2D, o: ShopOpts) {
  const t = o.t, lamp = o.lamp ?? 1;
  const wall = o.wall ?? 1;
  if (wall < 1) { px(c, 0, 0, PW_, PH_, '#06080b'); c.save(); c.globalAlpha = wall; }
  // back wall
  px(c, 0, 0, PW_, PH_, '#141a22');
  for (let y = 0; y < 120; y += 6) px(c, 0, y, PW_, 1, '#171e27');
  // window (left), night outside
  const wx = 18, wy = 16, ww = 120, wh = 92;
  px(c, wx - 4, wy - 4, ww + 8, wh + 8, '#0c1015');
  px(c, wx, wy, ww, wh, '#0e1a26');
  // city lights blurred behind rain
  for (let i = 0; i < 18 && (o.lights ?? true); i++) {
    const lx = wx + hash(i, 11) * ww, ly = wy + 30 + hash(i, 12) * 56;
    const col = i % 5 === 0 ? 'rgba(255,180,63,0.35)' : i % 3 === 0 ? 'rgba(232,50,62,0.25)' : 'rgba(63,214,226,0.22)';
    pxDisc(c, lx, ly, 2 + Math.floor(hash(i, 13) * 3), col);
  }
  const rt = o.rainT ?? t;
  pxRain(c, wx, wy, ww, wh, rt, 90, 'rgba(170,215,235,0.45)', 3);
  // droplets running down the glass
  for (let i = 0; i < 9; i++) {
    const dx = wx + 6 + hash(i, 21) * (ww - 12);
    const dy = wy + ((hash(i, 22) * wh + rt * (6 + hash(i, 23) * 10)) % wh);
    px(c, dx, dy, 1, 2, 'rgba(210,235,245,0.7)');
    px(c, dx, dy - 6, 1, 6, 'rgba(210,235,245,0.18)');
  }
  // frame + mullions
  px(c, wx + ww / 2 - 1, wy, 2, wh, '#0c1015');
  px(c, wx, wy + wh / 2 - 1, ww, 2, '#0c1015');
  // painted shop name on glass (mirrored, faint)
  if (o.sign ?? true) {
    px(c, wx + 14, wy + 8, 36, 2, 'rgba(255,180,63,0.25)');
    px(c, wx + 14, wy + 12, 22, 1, 'rgba(255,180,63,0.18)');
  }

  // shelves (right)
  const sx = 262;
  px(c, sx - 4, 8, 126, 116, '#10151c');
  const rows = o.shelves ?? 3;
  for (let row = 0; row < 3; row++) {
    if (row >= rows) { px(c, sx - 4, 12 + row * 38 + 32, 126, 3, '#2a2019'); continue; }
    const y = 12 + row * 38;
    px(c, sx - 4, y + 32, 126, 3, '#2a2019');
    let x = sx;
    let i = 0;
    while (x < sx + 116) {
      const w = 3 + Math.floor(hash(row, i, 1) * 3);
      const h = 22 + Math.floor(hash(row, i, 2) * 9);
      const col = sleeveCols[Math.floor(hash(row, i, 3) * sleeveCols.length)]!;
      px(c, x, y + 32 - h, w, h, col);
      px(c, x, y + 32 - h, 1, h, 'rgba(255,255,255,0.06)');
      x += w + (hash(row, i, 4) > 0.85 ? 3 : 0);
      i++;
    }
  }
  // one face-out sleeve
  if ((o.faceOut ?? true) && rows > 0) {
    px(c, sx + 40, 14, 26, 26, '#1b2530');
    pxDisc(c, sx + 53, 27, 8, '#0b0d10');
    px(c, sx + 52, 26, 2, 2, '#E8323E');
  }

  // hanging lamp (centre) — cone of warm light
  const lx = 200, ly = 40;
  px(c, lx, 0, 1, ly - 6, '#0b0e12');
  px(c, lx - 9, ly - 6, 19, 6, '#2b2f35');
  px(c, lx - 6, ly, 13, 2, `rgba(255,214,140,${0.6 + 0.4 * lamp})`);
  c.save();
  const g = c.createRadialGradient(lx, ly + 80, 6, lx, ly + 80, 130);
  g.addColorStop(0, `rgba(255,170,70,${0.24 * lamp})`);
  g.addColorStop(1, 'rgba(255,170,70,0)');
  c.fillStyle = g;
  c.beginPath(); c.moveTo(lx - 8, ly + 2); c.lineTo(lx + 8, ly + 2); c.lineTo(lx + 120, PH_); c.lineTo(lx - 120, PH_); c.closePath(); c.fill();
  c.restore();
  if (wall < 1) c.restore();
  // the owner at the window, back to us, lit on one side by the lamp; drawn outside the room's
  // fade so they are the last thing left in it
  drawOwner(c, o.owner ?? 0, lamp, wall);

  // workbench
  px(c, 0, 120, PW_, PH_ - 120, '#3a271c');
  for (let i = 0; i < 12; i++) px(c, 0, 124 + i * 8, PW_, 1, 'rgba(0,0,0,0.18)');
  for (let i = 0; i < 30; i++) px(c, hash(i, 31) * PW_, 122 + hash(i, 32) * 94, 4 + hash(i, 33) * 18, 1, 'rgba(255,220,180,0.05)');
  px(c, 0, 118, PW_, 3, '#56392a');
  // warm pool on bench
  c.save();
  const g2 = c.createRadialGradient(TT.x - 20, 160, 10, TT.x - 20, 160, 150);
  g2.addColorStop(0, `rgba(255,170,70,${0.22 * lamp})`);
  g2.addColorStop(1, 'rgba(255,170,70,0)');
  c.fillStyle = g2; c.fillRect(0, 118, PW_, PH_ - 118);
  c.restore();

  // knock marks; they glow when the knocking answers (o.knock)
  const kg = o.knock ?? 0;
  knockMarks(c, kg > 0.01 ? `rgba(255,${Math.round(150 + 60 * kg)},${Math.round(60 + 40 * kg)},${0.35 + 0.65 * kg})` : 'rgba(20,12,8,0.6)');

  // turntable plinth
  px(c, TT.x - 46, TT.y - 38, 100, 72, '#1c1f24');
  px(c, TT.x - 46, TT.y - 38, 100, 2, '#2d3138');
  px(c, TT.x - 46, TT.y + 32, 100, 2, '#101215');
  pxDisc(c, TT.x, TT.y, TT.r + 2, '#0d0f12');
  pxDisc(c, TT.x, TT.y, TT.r, '#2a2d33');
  if (o.record ?? true) {
    pxDisc(c, TT.x, TT.y, TT.r - 1, '#0a0b0d');
    // grooves
    for (let r = 10; r < TT.r - 2; r += 3) {
      c.strokeStyle = 'rgba(255,255,255,0.05)';
      c.beginPath(); c.arc(TT.x + 0.5, TT.y + 0.5, r, 0, Math.PI * 2); c.stroke();
    }
    // sheen that stays put + label that turns
    c.fillStyle = 'rgba(255,214,160,0.16)';
    c.beginPath(); c.moveTo(TT.x, TT.y); c.arc(TT.x, TT.y, TT.r - 2, -2.4, -2.1); c.closePath(); c.fill();
    c.beginPath(); c.moveTo(TT.x, TT.y); c.arc(TT.x, TT.y, TT.r - 2, 0.75, 1.05); c.closePath(); c.fill();
    pxDisc(c, TT.x, TT.y, 8, '#d9d3c4');
    const a = o.spin ?? 0;
    px(c, TT.x + Math.cos(a) * 5 - 1, TT.y + Math.sin(a) * 5 - 1, 2, 2, '#E8323E');
    px(c, TT.x, TT.y, 1, 1, '#000');
  }
  // tonearm: pivot top-right of plinth
  const pvx = TT.x + 42, pvy = TT.y - 30;
  pxDisc(c, pvx, pvy, 4, '#8a8f97');
  const ang = 1.62 + 0.5 * (o.arm ?? 0); // rest angle → over the record
  const ex = pvx + Math.cos(ang) * 46, ey = pvy + Math.sin(ang) * 46;
  c.strokeStyle = '#b7bcc4'; c.lineWidth = 2;
  c.beginPath(); c.moveTo(pvx, pvy); c.lineTo(ex, ey); c.stroke();
  px(c, ex - 3, ey - 1, 6, 4, '#d9dde2');
  // speed buttons
  px(c, TT.x - 40, TT.y + 24, 6, 3, '#3FD6E2');
  px(c, TT.x - 32, TT.y + 24, 6, 3, '#3a3f46');

  // parcel (left on bench)
  if (o.parcel) {
    px(c, 40, 132, 70, 42, '#9c8460');
    px(c, 40, 132, 70, 2, '#b49a72');
    px(c, 70, 132, 10, 42, '#d6cba8');
    px(c, 48, 140, 16, 10, '#ece6d6');
    pxDisc(c, 98, 145, 5, 'rgba(232,50,62,0.55)');
    pxDisc(c, 98, 145, 3, '#9c8460');
    // sleeves peeking out
    px(c, 44, 126, 30, 7, '#2f4a48'); px(c, 52, 124, 30, 9, '#6b3a3e');
  }
  if (o.note) {
    px(c, 120, 178, 40, 22, '#efe9da');
    px(c, 124, 184, 28, 1, '#7c766a'); px(c, 124, 189, 22, 1, '#7c766a');
  }
  // the hand: simple silhouette sleeve + fingers from bottom edge
  const hk = o.hand ?? 0;
  if (hk > 0) {
    const hx = TT.x + 6, hy = PH_ + 10 - hk * 52;
    c.fillStyle = '#1a1d24';
    c.beginPath(); c.moveTo(hx - 30, PH_); c.lineTo(hx - 10, hy + 18); c.lineTo(hx + 12, hy + 22); c.lineTo(hx + 18, PH_); c.closePath(); c.fill();
    c.fillStyle = '#c99d82';
    c.fillRect(hx - 9, hy + 6, 18, 14);
    c.fillRect(hx - 8, hy, 3, 8); c.fillRect(hx - 4, hy - 2, 3, 10); c.fillRect(hx, hy - 1, 3, 9); c.fillRect(hx + 4, hy + 2, 3, 7);
    c.fillStyle = 'rgba(0,0,0,0.25)'; c.fillRect(hx - 9, hy + 16, 18, 2);
  }
}

/** The one who knocked: standing at the window like the owner does now, one arm down to the bench. */
const knockerShape = (handY: number) => (x: number, y: number) => {
  const hx = x - 77, hy = y - 55;
  if (hx * hx + hy * hy <= 42) return true; // head
  if (y >= 61 && y < 66) return Math.abs(x - 77) <= 3; // neck
  if (y >= 66 && y <= 117) {
    const hw = y < 70 ? 8 + (y - 66) * 1.3 : 13 - (y - 70) * 0.04;
    if (Math.abs(x - 77) <= hw) return true;
  }
  // arm: shoulder (89, 72) to the hand on the bench (100, handY)
  const ax = 89, ay = 72, bx = 100, by = handY;
  const vx = bx - ax, vy = by - ay, u = Math.max(0, Math.min(1, ((x - ax) * vx + (y - ay) * vy) / (vx * vx + vy * vy)));
  const dx = x - (ax + vx * u), dy = y - (ay + vy * u);
  return dx * dx + dy * dy <= (u > 0.92 ? 3.2 : 1.6);
};

/**
 * The remembered room: the same layout in warm late-afternoon light. Where the owner stands at the
 * window now, someone else stood then, keeping time on the bench (short, short, long) for a child
 * at the piano. `who` 1 = there, 0 = gone (dissolves upward); `knock` 0..1 = the hand is down.
 */
export function drawPast(c: CanvasRenderingContext2D, o: { t: number; who?: number; knock?: number }) {
  px(c, 0, 0, PW_, PH_, '#e8cfa2');
  for (let y = 0; y < 120; y += 6) px(c, 0, y, PW_, 1, 'rgba(160,110,60,0.06)');
  // window full of sun (same place as the shop window)
  px(c, 14, 12, 128, 100, '#b7895a');
  px(c, 18, 16, 120, 92, '#fff2d2');
  px(c, 77, 16, 2, 92, '#b7895a'); px(c, 18, 61, 120, 2, '#b7895a');
  // light shafts
  c.fillStyle = 'rgba(255,244,214,0.35)';
  c.beginPath(); c.moveTo(18, 108); c.lineTo(138, 108); c.lineTo(260, 216); c.lineTo(90, 216); c.closePath(); c.fill();
  // dust motes
  for (let i = 0; i < 24; i++) {
    const x = 60 + hash(i, 41) * 180 + Math.sin(o.t * 0.6 + i) * 4;
    const y = 110 + ((hash(i, 42) * 100 + o.t * 3) % 100);
    px(c, x, y, 1, 1, 'rgba(255,255,255,0.7)');
  }
  // upright piano on the right (where the shelves are now)
  px(c, 256, 30, 124, 100, '#3b2418');
  px(c, 256, 30, 124, 4, '#5a3826');
  px(c, 266, 44, 104, 40, '#2c1a11');
  px(c, 290, 48, 40, 28, '#f6efdc');
  for (let i = 0; i < 5; i++) px(c, 293, 52 + i * 4, 34, 1, '#8a8070');
  px(c, 300, 60, 2, 2, '#3a2a20'); px(c, 312, 56, 2, 2, '#3a2a20');
  px(c, 256, 100, 124, 14, '#f3eee2');
  for (let k = 0; k < 31; k++) px(c, 256 + k * 4, 100, 1, 14, '#9d968a');
  for (let k = 0; k < 31; k++) if ([1, 2, 4, 5, 6].includes(k % 7)) px(c, 258 + k * 4, 100, 2, 8, '#1a1410');
  // the child at the piano
  const ch = 'rgba(70,44,32,0.85)';
  px(c, 302, 112, 14, 22, ch); pxDisc(c, 309, 106, 6, ch); px(c, 298, 134, 22, 5, ch);
  px(c, 296, 113, 6, 3, ch); px(c, 316, 113, 6, 3, ch);
  // the same bench, younger wood
  px(c, 0, 120, 250, PH_ - 120, '#8a5a38');
  for (let i = 0; i < 12; i++) px(c, 0, 124 + i * 8, 250, 1, 'rgba(0,0,0,0.12)');
  px(c, 0, 118, 250, 3, '#a8704a');
  px(c, 250, 114, PW_ - 250, PH_ - 114, '#c69a6e');
  // the knock marks, fresh
  const kg = o.knock ?? 0;
  knockMarks(c, `rgba(255,${Math.round(150 + 60 * kg)},${Math.round(60 + 40 * kg)},${0.45 + 0.55 * kg})`);
  // the music box on the bench
  px(c, 150, 150, 34, 22, '#5d3b27'); px(c, 150, 150, 34, 3, '#7a5236');
  px(c, 162, 158, 10, 6, '#d9b26a');
  // the one who knocked, backlit by the window
  const handY = 121 - Math.round(5 * (1 - kg));
  dissolve(c, 60, 46, 104, 122, knockerShape(handY), o.who ?? 1, '#3c2618', 91, 'rgba(255,236,190,0.9)');
}
