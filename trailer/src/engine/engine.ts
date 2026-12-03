// The engine (after mexicat/pdoom-video, MIT): owns the renderer, loads the scenes of the
// timeline, renders any trailer time deterministically, crossfades overlapping entries,
// averages sub-frames for motion blur, then runs the HUD and post chain.
import * as THREE from 'three';
import { Compositor, FSPass, W, H, PW, PH, makeRT, clearRT } from './gl';
import { DEFAULT_POST, Post, type PostParams } from './post';
import { Hud } from './hud';
import type { Frame, Scene, SceneClass, SceneCtx, PostOverrides } from './scene';
import { loadFonts } from './type';
import { beatAt, barAt } from './beat';

export interface TimelineEntry {
  id: string;
  load: () => Promise<{ default: SceneClass }>;
  start: number;
  end: number;
  params?: Record<string, any>;
  post?: PostOverrides;
}

interface Loaded { entry: TimelineEntry; scene: Scene | null; error?: string }

export class Engine {
  renderer: THREE.WebGLRenderer;
  comp = new Compositor();
  post!: Post;
  hud = new Hud();
  loaded = new Map<string, Loaded>();
  errors: string[] = [];
  timeline: TimelineEntry[];
  duration: number;
  private rts = [makeRT(), makeRT(), makeRT()];
  private mixRT = makeRT(W, H, { depthBuffer: false });
  private sumRT = makeRT(W, H, { depthBuffer: false, type: THREE.FloatType });
  private avgRT = makeRT(W, H, { depthBuffer: false });
  private finalRT = new THREE.WebGLRenderTarget(PW, PH, { type: THREE.UnsignedByteType, depthBuffer: false });
  private blit: FSPass;
  private xfade: FSPass;
  private accum: FSPass;

  constructor(public canvas: HTMLCanvasElement, timeline: TimelineEntry[]) {
    this.timeline = timeline;
    this.duration = Math.max(...timeline.map((e) => e.end));
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' });
    this.renderer.setPixelRatio(1);
    this.renderer.setSize(PW, PH, false);
    this.renderer.autoClear = false;
    this.blit = new FSPass(`uniform sampler2D src; void main(){ fragColor = texture(src, vUv); }`, { src: { value: null } });
    this.xfade = new FSPass(`uniform sampler2D a; uniform sampler2D b; uniform float k;
      void main(){ fragColor = mix(texture(a, vUv), texture(b, vUv), k); }`, { a: { value: null }, b: { value: null }, k: { value: 0 } });
    // adds a sub-frame to the sum; non-finite pixels are dropped so one NaN cannot poison the average
    this.accum = new FSPass(`uniform sampler2D src;
      void main() {
        vec4 c = texture(src, vUv);
        bool ok = abs(c.r) <= 6e4 && abs(c.g) <= 6e4 && abs(c.b) <= 6e4;
        fragColor = ok ? c : vec4(0.0);
      }`, { src: { value: null } }, { blending: THREE.CustomBlending, transparent: true });
    const am = this.accum.mat;
    am.blendEquation = THREE.AddEquation;
    am.blendSrc = THREE.OneFactor; am.blendDst = THREE.OneFactor;
    am.blendSrcAlpha = THREE.ZeroFactor; am.blendDstAlpha = THREE.OneFactor;
  }

  async init(only?: (e: TimelineEntry) => boolean) {
    await loadFonts();
    this.post = new Post();
    const entries = only ? this.timeline.filter(only) : this.timeline;
    await Promise.all(entries.map((e) => this.loadEntry(e)));
  }

  private async loadEntry(e: TimelineEntry) {
    const rec: Loaded = { entry: e, scene: null };
    this.loaded.set(e.id, rec);
    try {
      const mod = await e.load();
      const ctx: SceneCtx = { renderer: this.renderer, comp: this.comp, W, H, id: e.id, params: e.params ?? {}, start: e.start, end: e.end };
      const s = new mod.default(ctx);
      await s.init();
      rec.scene = s;
    } catch (err) {
      rec.error = String((err as Error)?.stack ?? err);
      this.errors.push(`[${e.id}] ${rec.error}`);
      console.error(`scene ${e.id} failed`, err);
    }
  }

  async reload(id: string) {
    const e = this.timeline.find((x) => x.id === id);
    if (e) await this.loadEntry(e);
  }

  /**
   * Render time t. `samples` > 1 averages that many sub-frames spread over `shutter` x dt around t
   * (motion blur + temporal AA) before post. Post parameters are read from the middle sub-frame.
   */
  render(t: number, dt = 1 / 60, toScreen = true, samples = 1, shutter = 0.5) {
    const r = this.renderer;
    let outTex: THREE.Texture;
    let post: PostParams = { ...DEFAULT_POST };
    if (samples <= 1) {
      ({ outTex, post } = this.composite(t));
    } else {
      clearRT(r, this.sumRT, [0, 0, 0], 0);
      const mid = samples >> 1;
      for (let k = 0; k < samples; k++) {
        const u = (k + 0.5) / samples - 0.5;
        const res = this.composite(Math.max(0, t + dt * shutter * u));
        this.accum.u.src!.value = res.outTex;
        this.accum.render(r, this.sumRT);
        if (k === mid) post = res.post;
      }
      this.comp.draw(r, this.sumRT.texture, this.avgRT, { mode: 'replace', opacity: 1 / samples, premult: false });
      outTex = this.avgRT.texture;
    }
    const hudTex = this.hud.draw(t, this.duration, post);
    this.post.render(r, outTex, hudTex, this.finalRT, post, t);
    if (toScreen) {
      this.blit.u.src!.value = this.finalRT.texture;
      this.blit.render(r, null);
    }
  }

  private frameFor(e: TimelineEntry, t: number, under: THREE.Texture | null, tin: number, tout: number): Frame {
    const beat = beatAt(t);
    return {
      t, lt: t - e.start, p: (t - e.start) / (e.end - e.start), dur: e.end - e.start,
      beat, bar: barAt(t), beatPhase: beat - Math.floor(beat), under, tin, tout,
    };
  }

  private composite(t: number): { outTex: THREE.Texture; post: PostParams } {
    const r = this.renderer;
    const active = this.timeline.filter((e) => t >= e.start && t < e.end && this.loaded.has(e.id)).sort((a, b) => a.start - b.start);
    let post: PostParams = { ...DEFAULT_POST };
    let under: THREE.Texture | null = null;
    let outTex: THREE.Texture | null = null;
    active.forEach((e, idx) => {
      const rec = this.loaded.get(e.id)!;
      const rt = this.rts[idx % this.rts.length]!;
      const prev = active[idx - 1], next = active[idx + 1];
      const tin = prev ? Math.min(1, (t - e.start) / Math.max(1e-3, prev.end - e.start)) : 1;
      const tout = next ? Math.max(0, (t - next.start) / Math.max(1e-3, e.end - next.start)) : 0;
      if (!rec.scene) { clearRT(r, rt, [0.25, 0, 0]); under = outTex = rt.texture; return; }
      const s = rec.scene;
      let ov: PostOverrides | void = undefined;
      try {
        ov = s.render(this.frameFor(e, t, idx > 0 ? under : null, tin, tout), rt);
      } catch (err) {
        console.error(`scene ${e.id} render error`, err);
        clearRT(r, rt, [0.25, 0, 0]);
      }
      post = { ...post, ...(e.post ?? {}), ...(ov ?? {}) };
      if (idx > 0 && !s.handlesTransition && under) {
        this.xfade.u.a!.value = under;
        this.xfade.u.b!.value = rt.texture;
        this.xfade.u.k!.value = tin;
        this.xfade.render(r, this.mixRT);
        outTex = this.mixRT.texture;
      } else outTex = rt.texture;
      under = outTex;
    });
    if (!outTex) { clearRT(r, this.rts[0]!, [0, 0, 0]); outTex = this.rts[0]!.texture; }
    return { outTex, post };
  }

  async readPixelsAsync(buf?: Uint8Array) {
    const out = buf ?? new Uint8Array(PW * PH * 4);
    await this.renderer.readRenderTargetPixelsAsync(this.finalRT, 0, 0, PW, PH, out);
    return out;
  }
}
