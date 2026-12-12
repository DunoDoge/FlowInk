/**
 * 颜色与色板布局的纯规则：
 * - 涂鸦页的 HSV 取色（色相 0–360、饱和度与明度 0–1，输出 `#RRGGBB`）；
 * - 分类颜色的 ARGB 合成、八位十六进制格式化与解析（对应安卓 MaterialDialogs
 *   ColorChooserDialog 的十六进制输入）；
 * - 分类色板的列数计算（对应安卓 FillGridView 的 auto_fit）。
 */

/** 分类色板单个色圆的直径（安卓 md_colorchooser_circlesize 为 56dp）。 */
export const PALETTE_CIRCLE_SIZE: number = 56;
/** 分类色板色圆之间的间距（安卓 md_stub_colorchooser_grid 为 8dp）。 */
export const PALETTE_SPACING: number = 8;
export function hsvHex(hueDegrees: number, saturation: number, value: number): string {
  const hue = (((hueDegrees % 360) + 360) % 360) / 60;
  const chroma = value * saturation;
  const x = chroma * (1 - Math.abs(hue % 2 - 1));
  let red = 0;
  let green = 0;
  let blue = 0;
  if (hue < 1) {
    red = chroma;
    green = x;
  } else if (hue < 2) {
    red = x;
    green = chroma;
  } else if (hue < 3) {
    green = chroma;
    blue = x;
  } else if (hue < 4) {
    green = x;
    blue = chroma;
  } else if (hue < 5) {
    red = x;
    blue = chroma;
  } else {
    red = chroma;
    blue = x;
  }
  const offset = value - chroma;
  const channel = (component: number): string =>
    Math.round((component + offset) * 255).toString(16).padStart(2, '0').toUpperCase();
  return `#${channel(red)}${channel(green)}${channel(blue)}`;
}

/** ARGB 的四个通道值，每个都在 0–255。 */
export class ArgbChannels {
  alpha: number = 255;
  red: number = 0;
  green: number = 0;
  blue: number = 0;
}

/** 把通道值夹到 0–255。 */
function clampChannel(value: number): number {
  const rounded = Math.round(value);
  if (rounded < 0) {
    return 0;
  }
  if (rounded > 255) {
    return 255;
  }
  return rounded;
}

/** 由 A/R/G/B 合成 32 位 ARGB；越界通道按 0–255 夹取。 */
export function composeArgb(alpha: number, red: number, green: number, blue: number): number {
  const composed = (clampChannel(alpha) << 24) | (clampChannel(red) << 16)
    | (clampChannel(green) << 8) | clampChannel(blue);
  return composed >>> 0;
}

/** 把 32 位 ARGB 拆成 A/R/G/B。 */
export function argbChannels(argb: number): ArgbChannels {
  const value = argb >>> 0;
  const channels = new ArgbChannels();
  channels.alpha = (value >>> 24) & 0xff;
  channels.red = (value >>> 16) & 0xff;
  channels.green = (value >>> 8) & 0xff;
  channels.blue = value & 0xff;
  return channels;
}

/** 32 位 ARGB 的八位大写十六进制（不含 `#`），用于十六进制输入框。 */
export function formatArgbHex(argb: number): string {
  return (argb >>> 0).toString(16).padStart(8, '0').toUpperCase();
}

/**
 * 解析十六进制文本为 ARGB，规则与 `android.graphics.Color.parseColor` 一致：
 * 3 位按 `#RGB` 展开、4 位按 `#ARGB` 展开、6 位补不透明、8 位按 `#AARRGGBB`；
 * 允许前导 `#`，其余长度或非十六进制字符返回 null。
 */
export function parseArgbHex(text: string): number | null {
  let hex = text.trim();
  if (hex.startsWith('#')) {
    hex = hex.slice(1);
  }
  if (hex.length === 0 || !/^[0-9a-fA-F]+$/.test(hex)) {
    return null;
  }
  if (hex.length === 3) {
    hex = `FF${hex.charAt(0)}${hex.charAt(0)}${hex.charAt(1)}${hex.charAt(1)}`
      + `${hex.charAt(2)}${hex.charAt(2)}`;
  } else if (hex.length === 4) {
    hex = `${hex.charAt(0)}${hex.charAt(0)}${hex.charAt(1)}${hex.charAt(1)}`
      + `${hex.charAt(2)}${hex.charAt(2)}${hex.charAt(3)}${hex.charAt(3)}`;
  } else if (hex.length === 6) {
    hex = `FF${hex}`;
  } else if (hex.length !== 8) {
    return null;
  }
  return Number.parseInt(hex, 16) >>> 0;
}

/** 输入框里只保留十六进制字符，并按最大长度截断；保留原有大小写以免打断输入。 */
export function sanitizeHexInput(text: string, maxLength: number): string {
  const filtered = text.replace(/[^0-9a-fA-F]/g, '');
  return filtered.length > maxLength ? filtered.slice(0, maxLength) : filtered;
}

/** 颜色在色板里的下标；按 32 位全等比较（含 alpha），不在色板里返回 -1。 */
export function paletteIndexOf(color: number, palette: number[]): number {
  const value = color >>> 0;
  for (let index = 0; index < palette.length; index++) {
    if ((palette[index] >>> 0) === value) {
      return index;
    }
  }
  return -1;
}

/**
 * 给定网格可用宽度（已去掉内边距）能放下的色圆列数，等价于安卓 FillGridView 的
 * `columnWidth=56dp` + `auto_fit`。宽度异常时至少返回 1。
 */
export function gridColumnsForWidth(width: number): number {
  if (!Number.isFinite(width) || width <= 0) {
    return 1;
  }
  const columns = Math.floor((width + PALETTE_SPACING) / (PALETTE_CIRCLE_SIZE + PALETTE_SPACING));
  return columns < 1 ? 1 : columns;
}
