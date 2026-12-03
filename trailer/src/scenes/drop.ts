// 0–9 s. Black. A long held beat of nothing, then one drop: a single ring opens and fades.
// A second drop, a third; the rain starts and the rings crowd the frame. Then they stop
// spreading and settle into one set of concentric grooves: a record, turning, seen from
// right above. Its edge is what carries into the next shot. No text.
import * as THREE from 'three';
import { Scene, type Frame } from '../engine/scene';
import { FSPass } from '../engine/gl';
import { ease, hash, prog } from '../engine/util';
import { GLSL_RIPPLE, GLSL_VINYL, glf } from './_kit';
import { W, H } from '../engine/gl';
import { recordAngle, REC_R } from './_shop';

const N = 56;
const C = { x: W / 2, y: H / 2 };

export default class Drop extends Scene {
  drops: THREE.Vector3[] = [];
  bg = new FSPass(/* glsl */ `
    uniform vec3 drops[${N}];
    uniform float t, settle, spin, grooves;
    ${GLSL_RIPPLE}
    ${GLSL_VINYL}
    void main() {
      vec2 p = FRAG_PX; p.y = ${glf(H)} - p.y;
      vec2 c0 = vec2(${glf(C.x)}, ${glf(C.y)});
      float s = 0.0;
      for (int i = 0; i < ${N}; i++) {
        vec3 d = drops[i];
        s += ripple(p, d.xy, t - d.z, 230.0, 3.2);
      }
      // the rings slow and freeze into grooves around the centre
      float r = length(p - c0);
      float g = 0.5 + 0.5 * cos(r * 0.9);
      float groove = g * smoothstep(${glf(REC_R)}, ${glf(REC_R - 40)}, r) * smoothstep(40.0, 120.0, r);
      vec3 col = vec3(0.004, 0.005, 0.007);
      col += vec3(0.80, 0.88, 1.0) * s * 0.5 * (1.0 - settle);
      vec4 v = vinyl(p - c0, ${glf(REC_R)}, spin);
      col = mix(col, v.rgb, v.a * grooves);
      col += vec3(0.80, 0.88, 1.0) * groove * 0.05 * settle * (1.0 - grooves);
      fragColor = vec4(col, 1.0);
    }`, { drops: { value: [] as THREE.Vector3[] }, t: { value: 0 }, settle: { value: 0 }, spin: { value: 0 }, grooves: { value: 0 } });

  init() {
    // first drop after 1.5 s of black, alone, at the centre; the next ones land slower than
    // you expect, then the rain arrives (gaps shrink from 1.6 s to 0.05 s)
    let t = 1.5;
    for (let i = 0; i < N; i++) {
      const first = i === 0;
      const x = first ? C.x : 200 + hash(i, 1) * (W - 400);
      const y = first ? C.y : 120 + hash(i, 2) * (H - 240);
      this.drops.push(new THREE.Vector3(x, y, t));
      t += Math.max(0.05, 1.6 * Math.pow(0.78, i));
    }
    this.bg.u.drops!.value = this.drops;
  }

  render(f: Frame, out: THREE.WebGLRenderTarget) {
    const t = f.lt;
    this.bg.u.t!.value = t;
    this.bg.u.settle!.value = prog(t, 5.8, 7.4, ease.inOutCubic);
    this.bg.u.grooves!.value = prog(t, 6.6, 8.2, ease.inOutCubic);
    this.bg.u.spin!.value = recordAngle(f.t);
    this.bg.render(this.ctx.renderer, out);
    return { hud: 0, bloom: 0.7, vignette: 0.5, grain: 0.06 };
  }
}
