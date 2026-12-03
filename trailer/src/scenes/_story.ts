// Pieces shared by the shots after the opening: the smooth vector record that opens and closes
// the film, the ripple reveal between two frames, the melody as a thread of light, the rewind,
// and the loop schedule (how far each pass gets, and what the loop has taken away so far).
import * as THREE from 'three';
import { FSPass, W, H } from '../engine/gl';
import { clamp, ease, hash, keys, prog } from '../engine/util';
import type { PostOverrides } from '../engine/scene';
import { GLSL_VINYL, glf } from './_kit';
import { REC_R, SHOP_S, shopToScreen, type ShopOpts } from './_shop';

/** The camera every shop shot settles on: the whole room, a touch closer than the full canvas. */
export const SHOP_CAM = { zoom: 1.04, cx: 192, cy: 112 };
export type Cam = { zoom: number; cx: number; cy: number };

/** Post look shared by every shot, so nothing jumps at a cut. */
export const LOOK: PostOverrides = { bloom: 0.6, vignette: 0.45, grain: 0.055, ca: 1.0, halation: 0.25 };

// ------------------------------------------------------------------ the vector record
/**
 * Black frame with the smooth record at (x, y), radius R, label angle `ang`; `arcs` 0..1 grows the
 * three coloured arcs of the game icon (cyan outer, amber middle, red inner). The arcs turn with the label.
 */
export class RecordPass {
  pass = new FSPass(/* glsl */ `
    uniform vec2 C; uniform float R, ang, arcs;
    ${GLSL_VINYL}
    float arc(vec2 p, float r, float a0, float w, float th) {
      float a = atan(p.y, p.x);
      float da = abs(mod(a - a0 + PI, TAU) - PI);
      float m = 1.0 - smoothstep(w - 0.08, w, da);
      float d = abs(length(p) - r);
      return m * step(0.001, w) * exp(-d * d / (th * th));
    }
    void main() {
      vec2 p = FRAG_PX; p.y = ${glf(H)} - p.y;
      vec2 q = p - C;
      vec3 col = vec3(0.004, 0.005, 0.007);
      vec4 v = vinyl(q, R, ang);
      col = mix(col, v.rgb, v.a);
      vec2 r = rot2(ang) * q;
      float th = 2.6 * R / 300.0;
      col += C_CYAN * 2.2 * arc(r, R * 0.93, 0.6, 1.05 * arcs, th);
      col += C_AMBER * 2.0 * arc(r, R * 0.72, 2.75, 0.85 * arcs, th);
      col += C_RED * 2.2 * arc(r, R * 0.55, -1.7, 0.75 * arcs, th);
      fragColor = vec4(col, 1.0);
    }`, { C: { value: new THREE.Vector2(W / 2, H / 2) }, R: { value: REC_R }, ang: { value: 0 }, arcs: { value: 0 } });

  render(r: THREE.WebGLRenderer, out: THREE.WebGLRenderTarget, o: { x?: number; y?: number; R?: number; ang: number; arcs?: number }) {
    (this.pass.u.C!.value as THREE.Vector2).set(o.x ?? W / 2, o.y ?? H / 2);
    this.pass.u.R!.value = o.R ?? REC_R;
    this.pass.u.ang!.value = o.ang;
    this.pass.u.arcs!.value = o.arcs ?? 0;
    this.pass.render(r, out);
  }
}

// ------------------------------------------------------------------ ripple reveal
/**
 * Composite b over a inside a water-ring edge of radius r around c (screen px, y down). The edge
 * wobbles like a ring on water and carries a thin bright line plus two fainter echo rings outside.
 */
export class RevealPass {
  pass = new FSPass(/* glsl */ `
    uniform sampler2D a, b; uniform vec2 c; uniform float r, t, ring; uniform vec3 tint;
    void main() {
      vec2 p = FRAG_PX; p.y = ${glf(H)} - p.y;
      float d = length(p - c);
      float wob = smoothstep(0.0, 240.0, r);
      float edge = r + wob * (14.0 * sin(d * 0.05 - t * 6.0) + 10.0 * snoise(vec2(atan(p.y - c.y, p.x - c.x) * 3.0, t * 0.6)));
      float k = r > 0.5 ? 1.0 - smoothstep(edge - 3.0, edge + 3.0, d) : 0.0;
      vec3 col = mix(texture(a, vUv).rgb, texture(b, vUv).rgb, k);
      float on = step(0.5, r) * (1.0 - smoothstep(1700.0, 2500.0, r));
      float rg = exp(-pow((d - edge) / 3.0, 2.0));
      float echo = exp(-pow((d - edge - 60.0) / 2.0, 2.0)) * 0.4 + exp(-pow((d - edge - 130.0) / 2.0, 2.0)) * 0.2;
      col += tint * (rg * 1.4 + echo) * on * ring;
      fragColor = vec4(col, 1.0);
    }`, { a: { value: null }, b: { value: null }, c: { value: new THREE.Vector2() }, r: { value: 0 }, t: { value: 0 }, ring: { value: 1 }, tint: { value: new THREE.Vector3(1, 0.85, 0.6) } });

  render(rd: THREE.WebGLRenderer, out: THREE.WebGLRenderTarget, a: THREE.Texture, b: THREE.Texture, o: { x: number; y: number; r: number; t: number; ring?: number; tint?: [number, number, number] }) {
    const u = this.pass.u;
    u.a!.value = a; u.b!.value = b;
    (u.c!.value as THREE.Vector2).set(o.x, o.y);
    u.r!.value = o.r; u.t!.value = o.t; u.ring!.value = o.ring ?? 1;
    (u.tint!.value as THREE.Vector3).set(...(o.tint ?? [1, 0.85, 0.6]));
    this.pass.render(rd, out);
  }
}

// ------------------------------------------------------------------ the melody, as a thread of light
// From the stylus, up through the lamp light, across the room to the owner at the window (canvas px).
const TP = [[246, 165], [214, 90], [150, 142], [91, 75]] as const;
function bez(s: number) {
  const u = 1 - s;
  const a = u * u * u, b = 3 * u * u * s, c = 3 * u * s * s, d = s * s * s;
  return {
    x: a * TP[0][0] + b * TP[1][0] + c * TP[2][0] + d * TP[3][0],
    y: a * TP[0][1] + b * TP[1][1] + c * TP[2][1] + d * TP[3][1],
  };
}
/** Where the thread breaks, as a fraction of its length: always the same place. */
export const CUT_S = 0.56;

export interface ThreadOpts {
  /** 0..1 how far the thread has reached from the stylus. */
  head: number;
  /** wave phase (advance it with the melody; hold it to freeze the thread). */
  phase: number;
  /** 0..1 the break opening at CUT_S (0 = whole). */
  gap?: number;
  alpha?: number;
}

/** The point on the thread at s under a camera (screen px), without the wave. */
export const threadPoint = (s: number, cam: Cam) => { const p = bez(s); return shopToScreen(p.x, p.y, cam.zoom, cam.cx, cam.cy); };

/** Draw the melody thread (additive, smooth: the one thing in the room that is not made of pixels). */
export function drawThread(c: CanvasRenderingContext2D, cam: Cam, o: ThreadOpts) {
  const head = clamp(o.head), gap = clamp(o.gap ?? 0), alpha = o.alpha ?? 1;
  if (head <= 0.001 || alpha <= 0.001) return;
  const N = 220;
  const segs: { x: number; y: number }[][] = [[]];
  for (let i = 0; i <= N; i++) {
    const s = (i / N) * head;
    if (gap > 0 && Math.abs(s - CUT_S) < gap * 0.045) { if (segs[segs.length - 1]!.length) segs.push([]); continue; }
    const p = bez(s), q = bez(Math.min(1, s + 0.002)), pm = bez(Math.max(0, s - 0.002));
    const tx = q.x - pm.x, ty = q.y - pm.y, tl = Math.hypot(tx, ty) || 1;
    const taper = prog(s, 0, 0.12, ease.outCubic) * (0.55 + 0.45 * s);
    const w = 3.2 * taper * Math.sin(Math.PI * 2 * s * 6.5 - o.phase);
    // the far half sags a little and dims once the thread has broken
    const far = s > CUT_S ? gap : 0;
    const x = p.x + (-ty / tl) * w, y = p.y + (tx / tl) * w + far * 3 * (s - CUT_S) * 10;
    segs[segs.length - 1]!.push(shopToScreen(x, y, cam.zoom, cam.cx, cam.cy));
  }
  const z = cam.zoom * SHOP_S / 5;
  c.save();
  c.globalCompositeOperation = 'lighter';
  c.lineCap = 'round'; c.lineJoin = 'round';
  for (const [lw, a] of [[18, 0.05], [7, 0.16], [2.4, 0.95]] as const) {
    c.lineWidth = lw * z;
    for (let k = 0; k < segs.length; k++) {
      const seg = segs[k]!;
      if (seg.length < 2) continue;
      const dim = k > 0 ? 1 - 0.55 * gap : 1;
      c.strokeStyle = `rgba(255,196,124,${a * alpha * dim})`;
      c.beginPath();
      c.moveTo(seg[0]!.x, seg[0]!.y);
      for (let i = 1; i < seg.length; i++) c.lineTo(seg[i]!.x, seg[i]!.y);
      c.stroke();
    }
  }
  // the head, still reaching
  if (head < 0.999 && gap === 0) {
    const last = segs[segs.length - 1]!.at(-1);
    if (last) {
      const g = c.createRadialGradient(last.x, last.y, 0, last.x, last.y, 22 * z);
      g.addColorStop(0, `rgba(255,230,190,${0.9 * alpha})`); g.addColorStop(1, 'rgba(255,200,130,0)');
      c.fillStyle = g; c.beginPath(); c.arc(last.x, last.y, 22 * z, 0, Math.PI * 2); c.fill();
    }
  }
  c.restore();
}

// ------------------------------------------------------------------ the rewind
/** Bright horizontal tape lines running up the frame while time runs backwards (k 0..1). */
export function drawRewind(c: CanvasRenderingContext2D, k: number, t: number) {
  if (k <= 0.001) return;
  c.save();
  c.globalCompositeOperation = 'lighter';
  for (let i = 0; i < 9; i++) {
    const sp = 1100 + hash(i, 4) * 1300;
    const y = (((hash(i, 3) * H - t * sp) % H) + H) % H;
    const h = 2 + hash(i, 5) * 9;
    c.fillStyle = `rgba(190,215,235,${k * (0.07 + 0.1 * hash(i, 6))})`;
    c.fillRect(0, y, W, h);
  }
  c.fillStyle = `rgba(120,150,180,${0.05 * k})`;
  c.fillRect(0, 0, W, H);
  c.restore();
}

// ------------------------------------------------------------------ the loop
// Each pass plays the same few seconds of melody into the same break. The passes get shorter
// because each one starts later (the memory skips ahead), and at every rewind something in the
// room is gone. Lengths are whole beats at 80 BPM: 8, 6, 4, 3, 2, 1.
export const LOOP_LENS = [6, 4.5, 3, 2.25, 1.5, 0.75];
export const LOOPS_DUR = LOOP_LENS.reduce((a, b) => a + b, 0); // 18 s
/** Melody time of the break, the freeze after it, and the rewind. */
export const M_BREAK = 4.0, FREEZE = 0.5, REWIND = 0.35;
/** Melody time each pass starts at (the last pass runs into the break and stays frozen). */
export const M0 = LOOP_LENS.map((len, k) => (k < LOOP_LENS.length - 1 ? M_BREAK + FREEZE + REWIND - len : M_BREAK - 0.6));

/** What is left of the shop during pass k (k = LOOP_LENS.length: after the last pass). */
export function shopState(k: number): Partial<ShopOpts> {
  return {
    lights: k < 1,
    sign: k < 2,
    faceOut: k < 2,
    shelves: k < 3 ? 3 : k === 3 ? 2 : k === 4 ? 1 : 0,
    lamp: k < 4 ? 1 : k === 4 ? 0.9 : 0.8,
    wall: k < 5 ? 1 : k === 5 ? 0.6 : 0.42,
  };
}

/** Camera zoom during pass k: a little closer each time. */
export const loopZoom = (k: number) => SHOP_CAM.zoom + 0.03 * k;

/** The tonearm lowers by itself in the second before the melody starts (m = 0). */
export const armAt = (m: number) => keys(m, [[-1.0, 0], [-0.2, 1, ease.inOutCubic]]);
/** How far the thread has reached at melody time m. */
export const headAt = (m: number) => prog(m, 0.15, 2.4, ease.outCubic);

export interface LoopFrame {
  k: number; // pass index
  m: number; // melody time
  state: number; // shop state index (switches at the middle of each rewind)
  zoom: number;
  gap: number; // thread break 0..1
  fz: number; // seconds since the break (-1 before it)
  rew: number; // 0..1 rewind strength
}

/** Where the loop is at local time lt (0 .. LOOPS_DUR). */
export function loopAt(lt: number): LoopFrame {
  let t0 = 0;
  for (let k = 0; k < LOOP_LENS.length; k++) {
    const len = LOOP_LENS[k]!, last = k === LOOP_LENS.length - 1;
    if (lt >= t0 + len && !last) { t0 += len; continue; }
    const u = lt - t0, m0 = M0[k]!, tb = M_BREAK - m0;
    if (u < tb) return { k, m: m0 + u, state: k, zoom: loopZoom(k), gap: 0, fz: -1, rew: 0 };
    const fz = u - tb;
    if (last || fz < FREEZE) return { k, m: M_BREAK, state: k, zoom: loopZoom(k), gap: prog(fz, 0, 0.12, ease.outCubic), fz, rew: 0 };
    const r = clamp((fz - FREEZE) / REWIND);
    const m = M_BREAK + (M0[k + 1]! - M_BREAK) * ease.inQuad(r);
    const next = r >= 0.5;
    return { k, m, state: next ? k + 1 : k, zoom: loopZoom(next ? k + 1 : k), gap: 1 - r, fz, rew: Math.sin(Math.PI * r) };
  }
  throw new Error('unreachable');
}
