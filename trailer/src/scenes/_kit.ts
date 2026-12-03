// Shared motifs for every shot: the pixel-art layer (low-res canvas shown through a camera with
// nearest filtering), small drawing helpers, and GLSL for the vinyl and the rain ripples.
import * as THREE from 'three';
import { W, H, type Compositor } from '../engine/gl';
import { rgba, HEX } from '../engine/palette';
import { font } from '../engine/type';
import { clamp, hash } from '../engine/util';

export const EN_TITLE = 'LOSE TO LOOP';

// ------------------------------------------------------------------ pixel layer
/** A low-res canvas (default 384x216, 5x upscale) drawn full-screen with nearest filtering. */
export class PixelLayer {
  canvas: HTMLCanvasElement;
  ctx: CanvasRenderingContext2D;
  texture: THREE.CanvasTexture;
  constructor(public w = 384, public h = 216) {
    this.canvas = document.createElement('canvas');
    this.canvas.width = w;
    this.canvas.height = h;
    this.ctx = this.canvas.getContext('2d', { willReadFrequently: true })!;
    this.ctx.imageSmoothingEnabled = false;
    this.texture = new THREE.CanvasTexture(this.canvas);
    this.texture.colorSpace = THREE.SRGBColorSpace;
    this.texture.minFilter = THREE.NearestFilter;
    this.texture.magFilter = THREE.NearestFilter;
    this.texture.generateMipmaps = false;
  }
  /**
   * Draw full-screen through a camera: canvas point (cx, cy) lands on the screen centre, and one
   * canvas px covers zoom x (W / w) screen px. Outside the canvas is left untouched (black on a cleared target).
   * At zoom 1 with the default centre the canvas fills the frame exactly.
   */
  show(r: THREE.WebGLRenderer, comp: Compositor, out: THREE.WebGLRenderTarget, o: { zoom?: number; cx?: number; cy?: number; opacity?: number; mode?: 'normal' | 'replace' | 'add' } = {}) {
    this.texture.needsUpdate = true;
    const z = o.zoom ?? 1;
    const cx = o.cx ?? this.w / 2, cy = o.cy ?? this.h / 2;
    // compositor uv = (vUv - 0.5) * scale + 0.5 + offset (uv y is up; canvas y is down)
    const ox = cx / this.w - 0.5;
    const oy = -(cy / this.h - 0.5);
    comp.draw(r, this.texture, out, { mode: o.mode ?? 'normal', opacity: o.opacity ?? 1, scale: [1 / z, 1 / z], offset: [ox, oy] });
  }
}

/** Integer-snapped rect for pixel art. */
export function px(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, col: string) {
  c.fillStyle = col;
  c.fillRect(Math.round(x), Math.round(y), Math.max(1, Math.round(w)), Math.max(1, Math.round(h)));
}

/** Pixel disc (filled circle) with optional ring outline. */
export function pxDisc(c: CanvasRenderingContext2D, cx: number, cy: number, r: number, col: string) {
  c.fillStyle = col;
  for (let y = -r; y <= r; y++) {
    const hw = Math.floor(Math.sqrt(Math.max(0, r * r - y * y)));
    c.fillRect(Math.round(cx - hw), Math.round(cy + y), hw * 2 + 1, 1);
  }
}

/** Night rain streaks inside a rect (window), deterministic in t. */
export function pxRain(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, t: number, n = 70, col = 'rgba(160,210,230,0.55)', seed = 1) {
  c.save();
  c.beginPath(); c.rect(x, y, w, h); c.clip();
  c.fillStyle = col;
  for (let i = 0; i < n; i++) {
    const sp = 140 + hash(i, seed, 2) * 90;
    const len = 3 + Math.floor(hash(i, seed, 3) * 5);
    const xx = x + Math.floor(hash(i, seed) * w);
    const span = h + 20, u = (hash(i, seed, 1) * span + t * sp) % span;
    const yy = y + (u < 0 ? u + span : u) - 10;
    c.fillRect(xx, Math.floor(yy), 1, len);
  }
  c.restore();
}

// ------------------------------------------------------------------ flat graphic vocabulary
/** Small tracked caps label (mono). */
export function label(c: CanvasRenderingContext2D, text: string, x: number, y: number, o: { size?: number; col?: string; align?: CanvasTextAlign; track?: number; wt?: number } = {}) {
  c.font = font.mono(o.size ?? 14, o.wt ?? 500);
  c.letterSpacing = `${o.track ?? 3}px`;
  c.textAlign = o.align ?? 'left';
  c.textBaseline = 'alphabetic';
  c.fillStyle = o.col ?? rgba('bone', 0.7);
  c.fillText(text, x, y);
  c.letterSpacing = '0px';
}

/** Chinese display text. */
export function zh(c: CanvasRenderingContext2D, text: string, x: number, y: number, o: { size?: number; col?: string; align?: CanvasTextAlign; track?: number; wt?: number; serif?: boolean; base?: CanvasTextBaseline } = {}) {
  const s = o.size ?? 48;
  c.font = o.serif ? font.serif(s, o.wt ?? 700) : font.sans(s, o.wt ?? 700);
  c.letterSpacing = `${o.track ?? 0}px`;
  c.textAlign = o.align ?? 'left';
  c.textBaseline = o.base ?? 'alphabetic';
  c.fillStyle = o.col ?? rgba('bone');
  c.fillText(text, x, y);
  c.letterSpacing = '0px';
}

/** Diagonal hazard stripes filling a rect. */
export function stripes(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, col: string, gap = 14, width = 6, shift = 0) {
  c.save();
  c.beginPath(); c.rect(x, y, w, h); c.clip();
  c.strokeStyle = col;
  c.lineWidth = width;
  c.beginPath();
  const s = ((shift % gap) + gap) % gap;
  for (let u = -h - gap + s; u < w + gap; u += gap) { c.moveTo(x + u, y + h); c.lineTo(x + u + h, y); }
  c.stroke();
  c.restore();
}

/** Barcode block, seeded. */
export function barcode(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, seed: number, col: string) {
  c.fillStyle = col;
  let u = 0, i = 0;
  while (u < w) {
    const bw = 1 + Math.floor(hash(seed, i) * 4);
    if (hash(seed, i, 9) > 0.4) c.fillRect(x + u, y, Math.min(bw, w - u), h);
    u += bw + 1 + Math.floor(hash(seed, i, 3) * 2);
    i++;
  }
}

/** Parallelogram slab (skew in px over its height). */
export function slab(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, skew: number, col: string) {
  c.fillStyle = col;
  c.beginPath();
  c.moveTo(x + skew, y); c.lineTo(x + w + skew, y); c.lineTo(x + w, y + h); c.lineTo(x, y + h);
  c.closePath(); c.fill();
}

/** Corner brackets around a rect. */
export function brackets(c: CanvasRenderingContext2D, x: number, y: number, w: number, h: number, k: number, col: string, lw = 2) {
  c.strokeStyle = col; c.lineWidth = lw;
  c.beginPath();
  c.moveTo(x, y + k); c.lineTo(x, y); c.lineTo(x + k, y);
  c.moveTo(x + w - k, y); c.lineTo(x + w, y); c.lineTo(x + w, y + k);
  c.moveTo(x, y + h - k); c.lineTo(x, y + h); c.lineTo(x + k, y + h);
  c.moveTo(x + w - k, y + h); c.lineTo(x + w, y + h); c.lineTo(x + w, y + h - k);
  c.stroke();
}

/** Filled triangle pointing right (dir 0), down (1), left (2), up (3). */
export function tri(c: CanvasRenderingContext2D, x: number, y: number, s: number, col: string, dir = 0) {
  c.save(); c.translate(x, y); c.rotate((dir * Math.PI) / 2);
  c.fillStyle = col;
  c.beginPath(); c.moveTo(s, 0); c.lineTo(-s * 0.6, -s * 0.8); c.lineTo(-s * 0.6, s * 0.8); c.closePath(); c.fill();
  c.restore();
}

/** Typewriter: the first n characters of text for progress k (0..1). */
export const typed = (text: string, k: number) => [...text].slice(0, Math.floor(clamp(k) * [...text].length + 1e-6)).join('');

/** Fine dotted grid on the whole frame (flat background texture). */
export function dotGrid(c: CanvasRenderingContext2D, col: string, step = 40, r = 1.2) {
  c.fillStyle = col;
  for (let y = step / 2; y < H; y += step) for (let x = step / 2; x < W; x += step) c.fillRect(x - r, y - r, r * 2, r * 2);
}

/** Inner-voice line: centred low on screen, fades in per character (thin sans, wide tracking). */
export function innerVoice(c: CanvasRenderingContext2D, text: string, k: number, o: { y?: number; col?: string; size?: number; alpha?: number } = {}) {
  const chars = [...text];
  const s = o.size ?? 40;
  c.font = font.sans(s, 400);
  c.letterSpacing = '6px';
  c.textAlign = 'left';
  c.textBaseline = 'alphabetic';
  const total = c.measureText(text).width;
  let x = W / 2 - total / 2;
  const n = chars.length;
  for (let i = 0; i < n; i++) {
    const a = clamp(k * (n + 4) - i, 0, 1) * (o.alpha ?? 1);
    c.fillStyle = (o.col ?? 'rgba(236,234,228,') + a + ')';
    c.fillText(chars[i]!, x, o.y ?? H - 150);
    x += c.measureText(chars[i]!).width;
  }
  c.letterSpacing = '0px';
}

export { HEX };

// ------------------------------------------------------------------ GLSL
/** A JS number as a GLSL float literal. */
export const glf = (x: number) => (Number.isInteger(x) ? x.toFixed(1) : String(x));

/**
 * vinyl(p, R, ang): colour + coverage of a record of radius R centred at the origin, p in screen px
 * with y down. The grooves are rotation-invariant; the sheen is fixed to the light (two lobes at
 * 0.9 rad and its opposite, as in the pixel record), and only the label turns: its red mark points
 * along `ang`, the same angle convention as the pixel record (see recordAngle in _story.ts).
 */
export const GLSL_VINYL = /* glsl */ `
vec4 vinyl(vec2 p, float R, float ang) {
  float r = length(p);
  float a = atan(p.y, p.x);
  float cov = 1.0 - smoothstep(R - 1.0, R + 1.0, r);
  if (cov <= 0.0) return vec4(0.0);
  float rn = r / R;
  // grooves: two frequencies + a few wider gaps between tracks
  float g = 0.5 + 0.5 * sin(r * 1.9 + 2.0 * snoise(vec2(r * 0.05, 3.0)));
  float tracks = smoothstep(0.004, 0.0, abs(fract(rn * 6.0 + 0.3) - 0.5) - 0.49);
  vec3 col = mix(vec3(0.010, 0.011, 0.013), vec3(0.022, 0.024, 0.028), g);
  col *= 1.0 - 0.6 * tracks;
  float lobe = pow(abs(cos(a - 0.9)), 18.0) * smoothstep(0.35, 0.95, rn);
  col += vec3(0.20, 0.22, 0.26) * lobe * (0.55 + 0.45 * g);
  // label
  float lab = 1.0 - smoothstep(R * 0.30 - 1.0, R * 0.30 + 1.0, r);
  vec2 q = rot2(ang) * p;
  float mark = step(0.0, q.x) * step(abs(q.y), R * 0.02) * step(R * 0.12, r);
  vec3 lc = mix(C_PAPER * 0.85, C_RED * 0.7, mark);
  col = mix(col, lc, lab);
  float hole = 1.0 - smoothstep(R * 0.025 - 1.0, R * 0.025 + 1.0, r);
  col = mix(col, vec3(0.0), hole);
  // rim
  col += vec3(0.12) * smoothstep(R - 4.0, R - 1.0, r) * cov;
  return vec4(col * cov, cov);
}`;

/** Ripple rings from point drops: ring(p, centre, age) — thin bright ring growing with age, fading. */
export const GLSL_RIPPLE = /* glsl */ `
float ripple(vec2 p, vec2 c, float age, float speed, float life) {
  if (age < 0.0 || age > life) return 0.0;
  float r = age * speed;
  float d = abs(length(p - c) - r);
  float w = 1.2 + age * 2.0;
  float fade = (1.0 - age / life);
  fade *= fade;
  float ring = exp(-d * d / (w * w));
  // a fainter second ring trailing behind
  float d2 = abs(length(p - c) - r * 0.72);
  ring += 0.45 * exp(-d2 * d2 / (w * w * 1.5));
  return ring * fade;
}`;
