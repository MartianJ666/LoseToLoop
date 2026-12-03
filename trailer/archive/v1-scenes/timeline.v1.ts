// The edit. 80 BPM, 3 s bars; every cut sits on a bar line (BARS(n)) so a score at this tempo
// lines up with the picture. Total 31 bars = 93 s.
//
//  bars  time      shot
//  0–3   0–9       ripple    黑场，白色涟漪越来越多、越来越快，凝成黑胶
//  3–5   9–15      parcel    平面卡：暴雨过后，五张无名旧唱片寄到店里
//  5–9   15–27     shop      像素雨夜唱片行，第一人称工作台；纸条“请听到最后。”
//  9–12  27–36     records   五张唱片的档案卡；“五张唱片，五把钥匙”
//  12–15 36–45     needle    唱针落下，旋律在固定位置停住；心声
//  15–19 45–57     bench     修复工作台：转速、唱针、音轨、双盘错位，敲击落入空拍
//  19–23 57–69     memory    现实桌面与记忆中的桌面对上；敲击浮现
//  23–26 69–78     redo      同一旋律、两个时间；“重来”；“你记得它，却想不起自己为什么害怕。”
//  26–31 78–93     title     涟漪再起，图标成形，标题《失谐周期》
import type { TimelineEntry } from './engine/engine';
import type { SceneClass } from './engine/scene';
import { BARS } from './engine/beat';

const modules = import.meta.glob<{ default: SceneClass }>('./scenes/*.ts');
const scene = (name: string) => () => {
  const m = modules[`./scenes/${name}.ts`];
  return m ? m() : Promise.reject(new Error(`scene module not found: scenes/${name}.ts`));
};

const E = (id: string, start: number, end: number, extra: Partial<TimelineEntry> = {}): TimelineEntry =>
  ({ id, load: scene(id), start, end, ...extra });

export const TIMELINE: TimelineEntry[] = [
  E('ripple', 0, BARS(3)),
  E('parcel', BARS(3), BARS(5)),
  E('shop', BARS(5), BARS(9)),
  E('records', BARS(9), BARS(12)),
  E('needle', BARS(12), BARS(15)),
  E('bench', BARS(15), BARS(19)),
  E('memory', BARS(19), BARS(23)),
  E('redo', BARS(23), BARS(26)),
  E('title', BARS(26), BARS(31)),
];
