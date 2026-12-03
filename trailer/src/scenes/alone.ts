// 63–72 s. The room is gone; only the owner at the window and the bench remain. The owner
// dissolves upward. Black for a beat, then text: "旋律记得。" next beat: "你呢？"
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { rgba } from '../engine/palette';
import { Layer2D } from '../engine/gl';
import { ease, prog, window01 } from '../engine/util';
import { PixelLayer, zh } from './_kit';
import { drawShop, recordAngle } from './_shop';
import { LOOK, loopAt, LOOPS_DUR, shopState } from './_story';

export default class Alone extends Scene {
  L = new PixelLayer();
  canvas = new Layer2D();

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt;
    const lt = LOOPS_DUR + t;
    const loop = loopAt(LOOPS_DUR - 0.01);
    const cam = { zoom: loop.zoom, cx: 108, cy: 123 };
    const owner = 1 - prog(t, 0, 2.4, ease.inOutCubic);
    const state = { t: t + 20, lamp: 0.8, owner, record: true, spin: recordAngle(f.t), arm: 1, ...shopState(LOOPS_DUR) };
    drawShop(this.L.ctx, state);
    this.L.show(renderer, comp, out, { ...cam, mode: 'replace' });

    const c = this.canvas.ctx;
    this.canvas.clear();
    const t1 = window01(t, 3.6, 6.6, 0.3, 0.4);
    if (t1 > 0) {
      c.globalAlpha = t1;
      zh(c, '旋律记得。', 960, 540, { size: 72, wt: 500, align: 'center', track: 12, col: rgba('bone') });
      c.globalAlpha = 1;
    }
    const t2 = window01(t, 4.35, 7.4, 0.3, 0.4);
    if (t2 > 0) {
      c.globalAlpha = t2;
      zh(c, '你呢？', 960, 660, { size: 72, wt: 500, align: 'center', track: 12, col: rgba('bone') });
      c.globalAlpha = 1;
    }
    comp.draw(renderer, this.canvas.upload(), out);

    return { ...LOOK, fade: prog(t, 7.6, 8.6) };
  }
}
