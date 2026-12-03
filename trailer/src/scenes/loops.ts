// 45–63 s. The remembered room fades out. The shop comes back; the six loop passes play here.
// Same composition, same melody, same break: the camera just zooms a little closer each time, and
// at every rewind something in the room has dissolved away. No text.
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { Layer2D } from '../engine/gl';
import { ease, prog } from '../engine/util';
import { PixelLayer } from './_kit';
import { drawShop, recordAngle } from './_shop';
import { armAt, drawRewind, drawThread, headAt, LOOK, LOOPS_DUR, loopAt, shopState } from './_story';

export default class Loops extends Scene {
  L = new PixelLayer();
  canvas = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt, dur = f.dur;
    const lt = Math.min(LOOPS_DUR - 0.01, t);
    const loop = loopAt(lt);
    const cam = { zoom: loop.zoom, cx: 108, cy: 123 };
    const fade = prog(t, 0, 0.6, ease.inOutCubic);
    const state = { t: t + 20, lamp: 1, owner: fade, record: true, spin: recordAngle(f.t), arm: armAt(loop.m), knock: 0, ...shopState(loop.state) };
    drawShop(this.L.ctx, state);
    this.L.show(renderer, comp, out, { ...cam, mode: 'replace' });

    const ca = this.canvas.ctx;
    this.canvas.clear();
    drawThread(ca, cam, { head: headAt(loop.m), phase: loop.m * 8, gap: loop.gap, alpha: fade });
    drawRewind(ca, loop.rew, t * 1.8);
    comp.draw(renderer, this.canvas.upload(), out);

    return { ...LOOK };
  }
}
