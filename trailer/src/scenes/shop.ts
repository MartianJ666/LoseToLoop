// 9–27 s. The pixel shop at night. The record that closes the opening shot is on the turntable;
// the arm lowers by itself, then the melody thread reaches from the stylus up through the lamp
// to the owner at the window. Zoom onto the knock marks on the bench; their screen position is
// where the reveal will open into the past. This shot carries every loop pass.
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { W, H, Layer2D } from '../engine/gl';
import { ease, keys, prog } from '../engine/util';
import { PixelLayer } from './_kit';
import { drawShop, recordAngle, REC_MATCH_ZOOM, KNOCK, SHOP_S, shopToScreen, TT } from './_shop';
import { armAt, drawThread, headAt, LOOK, LOOP_LENS, LOOPS_DUR, loopAt, RecordPass, SHOP_CAM, shopState, type Cam } from './_story';

export default class Shop extends Scene {
  handlesTransition = true;
  L = new PixelLayer();
  canvas = new Layer2D();
  rec = new RecordPass();
  tmp: THREE.WebGLRenderTarget;

  constructor(ctx: any) {
    super(ctx);
    this.tmp = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType });
  }

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt, dur = f.dur;
    const pre = t < 0.4; // the opening record is still on screen before the cut
    const post = t >= dur - 1.2; // the record returns and covers the shop before the cut to title

    // camera settles on the whole room, then pushes onto the knock marks; each loop pass zooms a touch closer
    const intro = t <= 3;
    const cam = intro ? keys(t, [[0, REC_MATCH_ZOOM, ease.inOutCubic], [1.2, SHOP_CAM.zoom], [3, SHOP_CAM.zoom, ease.inOutCubic]]) : 0;
    const inKnock = shopToScreen(KNOCK.x, KNOCK.y, SHOP_CAM.zoom, SHOP_CAM.cx, SHOP_CAM.cy);
    const zoom = intro ? cam : post ? keys(t, [[dur - 1.2, SHOP_CAM.zoom], [dur, REC_MATCH_ZOOM, ease.inOutCubic]]) :
      loopAt(Math.min(LOOPS_DUR - 0.01, t - 3)).zoom;
    const target: Cam = intro ? { zoom: cam, cx: TT.x, cy: TT.y } : post ? { zoom: zoom!, cx: TT.x, cy: TT.y } :
      keys(t, [[3, SHOP_CAM.zoom], [4.4, loopAt(0).zoom, ease.inOutCubic], [8, loopAt(0).zoom]]) > 0 ? { zoom, cx: KNOCK.x + 6, cy: KNOCK.y } : SHOP_CAM;

    const c = this.L.ctx;
    this.L.ctx.clearRect(0, 0, this.L.w, this.L.h);
    if (pre) {
      drawShop(c, { t: t + 20, lamp: 1, owner: 0, record: false, spin: recordAngle(f.t) });
    } else if (post) {
      drawShop(c, { t: t + 20, lamp: 1, owner: prog(t, dur - 0.9, dur - 0.3, ease.inCubic), record: true, spin: recordAngle(f.t) });
    } else {
      const lt = t - 3, loop = loopAt(Math.min(LOOPS_DUR - 0.01, lt));
      const state = { t: t + 20, lamp: 1, owner: 1, record: true, spin: recordAngle(f.t), arm: armAt(loop.m), ...shopState(loop.state) };
      drawShop(c, state);
    }
    this.L.show(renderer, comp, out, { ...target, mode: 'replace' });

    const ca = this.canvas.ctx;
    this.canvas.clear();
    if (!pre && !post) {
      const lt = t - 3, loop = loopAt(Math.min(LOOPS_DUR - 0.01, lt));
      drawThread(ca, target, { head: headAt(loop.m), phase: loop.m * 8, gap: loop.gap, alpha: 1 - prog(t, dur - 1.2, dur - 0.6) });
    }
    comp.draw(renderer, this.canvas.upload(), out);

    // the incoming opening record dissolves over the first 0.4 s
    if (pre && f.under) {
      this.rec.render(renderer, this.tmp, { ang: recordAngle(f.t), x: shopToScreen(TT.x, TT.y, zoom!, TT.x, TT.y).x, y: shopToScreen(TT.x, TT.y, zoom!, TT.x, TT.y).y, R: (TT.r - 1) * SHOP_S * zoom! });
      comp.draw(renderer, f.under, out, { opacity: 1 - prog(t, 0, 0.4, ease.inOutCubic) });
      comp.draw(renderer, this.tmp.texture, out);
    }
    // the outgoing record appears
    if (post) {
      const onscreen = shopToScreen(TT.x, TT.y, zoom!, target.cx, target.cy);
      const a = prog(t, dur - 1.2, dur - 0.2, ease.inOutCubic);
      this.rec.render(renderer, this.tmp, { ang: recordAngle(f.t), x: onscreen.x, y: onscreen.y, R: (TT.r - 1) * SHOP_S * zoom! });
      comp.draw(renderer, this.tmp.texture, out, { opacity: a });
    }

    // zoom punch on the first knock (one frame pop, no motion blur)
    const kn = !pre && !post && t >= 4.4 && t < 6.2 ? Math.sin((t - 4.4) * 10.5) * 0.005 * Math.exp(-(t - 4.4) * 3.5) : 0;
    return { ...LOOK, zoom: 1 + kn };
  }
}
