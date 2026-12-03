import { hexToLinear } from './util';

// 《失谐周期》宣传片色板：冷蓝灰环境 + 少量暖灯；图标的青、红、琥珀三色作为强调色。
// 平面设计部分（明日方舟式）以近白纸色和墨黑为主，一次只用一种强调色。
export const HEX = {
  ink: '#0A0C10', // 底色黑（偏冷）
  ink2: '#151A21', // 抬起的黑：面板
  slate: '#26303C', // 冷蓝灰：夜间室内
  graphite: '#56606C', // 暗线、次要文字
  ash: '#98A1AB', // 中灰
  bone: '#ECEAE4', // 纸白：主文字、平面底
  paper: '#DCD8CF', // 稍暗的纸色
  cyan: '#3FD6E2', // 图标外圈：现在、雨、信号
  red: '#E8323E', // 图标内圈：重来、警告
  amber: '#FFB43F', // 图标中圈：暖灯、敲击、记忆
  wood: '#5A3A28', // 工作台木色
} as const;

export type PaletteKey = keyof typeof HEX;

/** Linear RGB triplets for GL uniforms. */
export const LIN: Record<PaletteKey, [number, number, number]> = Object.fromEntries(
  Object.entries(HEX).map(([k, v]) => [k, hexToLinear(v)]),
) as Record<PaletteKey, [number, number, number]>;

/** CSS rgba() for Canvas2D. */
export function rgba(key: PaletteKey | string, a = 1): string {
  const hex = (HEX as Record<string, string>)[key] ?? key;
  const n = parseInt(hex.replace('#', ''), 16);
  return `rgba(${(n >> 16) & 255},${(n >> 8) & 255},${n & 255},${a})`;
}
