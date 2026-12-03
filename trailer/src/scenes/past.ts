// 27–45 s. The pixel shop holds still. A ripple opens from the knock marks; inside it the same
// desk, years ago: warm daylight, piano, the one who knocked on the desk. Three pulses per bar
// (short short long). Text fades in low on screen: "原先像干扰的声音，" / "是有人在陪你找回节奏。"
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { rgba } from '../engine/palette';
import { W, H, Layer2D } from '../engine/gl';
import { ease, keys, prog, pulse, window01 } from '../engine/util';
import { PixelLayer, innerVoice } from './_kit';
import { drawShop, drawPast, recordAngle, KNOCK, shopToScreen } from './_shop';
import { LOOK, loopAt, LOOPS_DUR, RevealPass, SHOP_CAM, shopState } from './_story';
import { BEAT } from '../engine/beat';

function knocks(t: number, t0: number) {
  if (t < t0) return 0;
  const u = (t - t0) % (BEAT * 4);
  return Math.max(pulse(u, 0, 0.09), pulse(u, BEAT * 0.5, 0.09), pulse(u, BEAT, 0.25));
}

export default class Past extends Scene {
  now = new PixelLayer();
  past = new PixelLayer();
  A: THREE.WebGLRenderTarget;
  B: THREE.WebGLRenderTarget;
  reveal = new RevealPass();
  L = new Layer2D();

  constructor(ctx: any) {
    super(ctx);
    this.A = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType });
    this.B = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType });
  }

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt, dur = f.dur;
    const kn = knocks(t, 0.6);
    const lt = 3 + LOOPS_DUR - 1.2 + (t - 1.2), loop = loopAt(Math.min(LOOPS_DUR - 0.01, lt));
    const state = { t: t + 20, lamp: 1, owner: 1, record: true, spin: recordAngle(f.t), arm: 1, knock: kn, ...shopState(loop.state) };
    drawShop(this.now.ctx, state);
    drawPast(this.past.ctx, { t, knock: kn, who: 1 - prog(t, dur - 3.2, dur - 1.4, ease.inOutCubic) });

    const zoom = keys(t, [[0, loop.zoom], [2, loop.zoom + 0.07, ease.inOutCubic], [10, loop.zoom + 0.07]]);
    const cx = keys(t, [[0, SHOP_CAM.cx], [2, KNOCK.x + 6, ease.inOutCubic], [10, KNOCK.x + 6]]);
    const cy = keys(t, [[0, SHOP_CAM.cy], [2, KNOCK.y, ease.inOutCubic], [10, KNOCK.y]]);
    const o = { zoom, cx, cy, mode: 'replace' as const };
    this.now.show(renderer, comp, this.A, o);
    this.past.show(renderer, comp, this.B, o);

    const onscreen = shopToScreen(KNOCK.x, KNOCK.y, zoom, cx, cy);
    const rad = keys(t, [[2.2, 0], [4.2, 520, ease.inOutCubic], [7.0, 760, ease.inOutCubic], [9.0, 2600, ease.inOutCubic], [dur - 2, 2600], [dur, 0, ease.inOutCubic]]);
    this.reveal.render(renderer, out, this.A.texture, this.B.texture, { x: onscreen.x, y: onscreen.y, r: rad, t, ring: prog(t, dur - 2, dur, ease.inCubic) });

    const c = this.L.ctx;
    this.L.ctx.clearRect(0, 0, this.L.w, this.L.h);
    const l1 = window01(t, 4.4, dur, 0.4, 0.5);
    if (l1 > 0) {
      const g = c.createLinearGradient(0, H - 330, 0, H - 90);
      g.addColorStop(0, 'rgba(10,12,16,0)'); g.addColorStop(0.35, `rgba(10,12,16,${0.7 * l1})`);
      g.addColorStop(0.75, `rgba(10,12,16,${0.7 * l1})`); g.addColorStop(1, 'rgba(10,12,16,0)');
      c.fillStyle = g; c.fillRect(0, H - 330, W, 240);
      innerVoice(c, '原先像干扰的声音，', prog(t, 4.4, 5.6), { y: H - 230, alpha: l1, size: 44 });
      innerVoice(c, '是有人在陪你找回节奏。', prog(t, 6.0, 7.4), { y: H - 160, alpha: l1, size: 44 });
    }
    comp.draw(renderer, this.L.upload(), out);
    const kpulse = t >= 4.4 && t < 9 ? kn * 0.004 : 0;
    return { ...LOOK, zoom: 1 + kpulse };
  }
}
