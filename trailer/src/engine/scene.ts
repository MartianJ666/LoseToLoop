// Scene API. A scene owns a time window of the trailer and renders HDR linear colour into
// the render target it is given. Everything must be a deterministic function of time:
// the export renders sub-frames out of order for motion blur.
import type * as THREE from 'three';
import type { Compositor } from './gl';
import type { PostParams } from './post';

export interface SceneCtx {
  renderer: THREE.WebGLRenderer;
  comp: Compositor;
  W: number;
  H: number;
  /** Timeline entry id and its free-form params. */
  id: string;
  params: Record<string, any>;
  /** Entry window (seconds). */
  start: number;
  end: number;
}

export interface Frame {
  /** Trailer time (s). */
  t: number;
  /** Local time since this scene's start, its 0..1 progress, and the window length. */
  lt: number;
  p: number;
  dur: number;
  /** Continuous beat / bar index on the fixed tempo grid (see beat.ts), and their phases. */
  beat: number;
  bar: number;
  beatPhase: number;
  /** Previous scene's frame while the two overlap (a transition), else null. */
  under: THREE.Texture | null;
  /** 0..1 through the overlap with the previous scene (1 when not overlapping). */
  tin: number;
  /** 0..1 through the overlap with the next scene (0 when not overlapping). */
  tout: number;
}

export type PostOverrides = Partial<PostParams>;

export abstract class Scene {
  /** If true, the scene composites `f.under` itself during its incoming transition. */
  handlesTransition = false;
  protected ctx: SceneCtx;
  constructor(ctx: SceneCtx) { this.ctx = ctx; }
  init(): Promise<void> | void {}
  /** Render into `out` (HalfFloat, linear HDR). Must fully overwrite it. */
  abstract render(f: Frame, out: THREE.WebGLRenderTarget): PostOverrides | void;
}

export type SceneClass = new (ctx: SceneCtx) => Scene;
