// 72–84 s. Black, then the smooth record returns to the screen centre. Ripples open from it;
// the three coloured arcs of the game icon grow on the record as it turns. The title and tagline
// fade in low on screen, then the end card.
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { rgba } from '../engine/palette';
import { W, H, Layer2D } from '../engine/gl';
import { ease, prog, window01 } from '../engine/util';
import { glf, innerVoice, zh } from './_kit';
import { recordAngle, REC_R } from './_shop';
import { LOOK, RecordPass } from './_story';
import { FSPass } from '../engine/gl';

const EN_TITLE = 'LOSE TO LOOP';

export default class Title extends Scene {
  rec = new RecordPass();
  ripples = new FSPass(/* glsl */ `
    uniform float t;
    vec3 drops[7];
    float ripple(vec2 p, vec2 c, float t0, float R, float sp) {
      float dt = t - t0; if (dt <= 0.0 || dt > 3.5) return 0.0;
      float r = length(p - c);
      float wave = r - dt * sp;
      float s = exp(-pow(wave / 18.0, 2.0)) * (1.0 - smoothstep(0.0, 3.5, dt));
      return s * (0.5 + 0.5 * sin(wave * 0.4 - dt * 4.0));
    }
    void main() {
      drops[0] = vec3(${glf(W / 2)}, ${glf(H / 2)}, 0.4);
      drops[1] = vec3(${glf(W / 2 - 180)}, ${glf(H / 2 + 90)}, 1.2);
      drops[2] = vec3(${glf(W / 2 + 220)}, ${glf(H / 2 - 120)}, 1.5);
      drops[3] = vec3(${glf(W / 2 + 120)}, ${glf(H / 2 + 160)}, 2.0);
      drops[4] = vec3(${glf(W / 2 - 240)}, ${glf(H / 2 - 70)}, 2.3);
      drops[5] = vec3(${glf(W / 2 + 50)}, ${glf(H / 2 - 210)}, 2.7);
      drops[6] = vec3(${glf(W / 2 - 140)}, ${glf(H / 2 + 200)}, 3.1);
      vec2 p = FRAG_PX; p.y = ${glf(H)} - p.y;
      float s = 0.0;
      for (int i = 0; i < 7; i++) s += ripple(p, drops[i].xy, drops[i].z, 250.0, 340.0);
      vec3 col = vec3(0.80, 0.88, 1.0) * s * 0.4;
      fragColor = vec4(col, 1.0);
    }`, { t: { value: 0 } });
  canvas = new Layer2D();
  tmp: THREE.WebGLRenderTarget;

  constructor(ctx: any) {
    super(ctx);
    this.tmp = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType });
  }

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const { renderer, comp } = this.ctx;
    const t = f.lt, dur = f.dur;
    // comp renders over black by default
    const fade = prog(t, 0, 0.6, ease.inOutCubic);
    const arcs = prog(t, 2.4, 4.4, ease.inOutCubic);
    this.rec.render(renderer, this.tmp, { ang: recordAngle(f.t), arcs });
    comp.draw(renderer, this.tmp.texture, out, { opacity: fade });
    this.ripples.u.t!.value = t;
    this.ripples.render(renderer, out);

    const c = this.canvas.ctx;
    this.canvas.clear();
    const tit = window01(t, 4.8, dur, 0.35, 0.5);
    if (tit > 0) {
      c.globalAlpha = tit;
      zh(c, '失谐周期', 960, 800, { size: 88, wt: 600, align: 'center', track: 22, col: rgba('bone') });
      c.globalAlpha = 1;
    }
    const sub = window01(t, 5.4, dur, 0.35, 0.5);
    if (sub > 0) {
      c.globalAlpha = sub;
      c.font = '600 38px Archivo75';
      c.letterSpacing = '2px';
      c.fillStyle = rgba('sky', 0.85);
      c.textAlign = 'center';
      c.fillText(EN_TITLE, 960, 900);
      c.letterSpacing = '0px';
      c.globalAlpha = 1;
    }
    const tag = window01(t, 6.0, dur, 0.35, 0.5);
    if (tag > 0) {
      innerVoice(c, '一部关于记忆、失落与节奏的叙事游戏', prog(t, 6.0, 7.4), { y: 970, alpha: tag, size: 32 });
    }
    const end = window01(t, 8.4, dur, 0.3, 0.3);
    if (end > 0) {
      c.globalAlpha = end;
      c.fillStyle = `rgba(6,8,11,${0.75 * end})`;
      c.fillRect(0, 0, W, H);
      zh(c, 'TAPTAP SPOTLIGHT 2026 聚光灯游戏大赛', 960, 460, { size: 36, wt: 500, align: 'center', track: 6, col: rgba('bone', 0.7) });
      zh(c, 'TapTap 敬请关注', 960, 620, { size: 52, wt: 600, align: 'center', track: 12, col: rgba('bone') });
      c.globalAlpha = 1;
    }
    comp.draw(renderer, this.canvas.upload(), out);

    return { ...LOOK };
  }
}
