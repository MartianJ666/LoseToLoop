// The edit. 80 BPM, 3 s bars; 28 bars total = 84 s. Every major cut sits on a bar line.
// The timeline overlaps adjacent scenes by ~1 s so the crossfade is smooth.
//
//  bars  time      shot
//  0–3   0–9       drop      黑场，白色涟漪，凝成黑胶
//  3–9   9–27      shop      像素雨夜唱片行，针落，旋律线流到窗前；敲痕
//  9–15  27–45     past      敲痕的涟漪开启记忆：练习室，短短长敲门，人影碎成像素
//  15–21 45–63     loops     同一镜头重复6遍，每遍缺一样东西
//  21–24 63–72     alone     空荡荡的店，人影消散；文字"旋律记得。你呢？"
//  24–28 72–84     title     涟漪再起，图标成形，标题《失谐周期》
import type { TimelineEntry } from './engine/engine';
import type { SceneClass } from './engine/scene';
import { BARS } from './engine/beat';

const modules = import.meta.glob<{ default: SceneClass }>('./scenes/*.ts');
const scene = (name: string) => () => {
  const m = modules[`./scenes/${name}.ts`];
  return m ? m() : Promise.reject(new Error(`scene module not found: scenes/${name}.ts`));
};

const E = (id: string, start: number, end: number): TimelineEntry => ({ id, load: scene(id), start, end });

export const TIMELINE: TimelineEntry[] = [
  E('drop', 0, BARS(3.2)),
  E('shop', BARS(2.9), BARS(9.4)),
  E('past', BARS(8.8), BARS(15.4)),
  E('loops', BARS(14.8), BARS(21.4)),
  E('alone', BARS(20.8), BARS(24.4)),
  E('title', BARS(23.8), BARS(28)),
];
