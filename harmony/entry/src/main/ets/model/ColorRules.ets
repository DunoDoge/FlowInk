/**
 * 颜色格式化的纯规则（涂鸦页的颜色条与笔迹）。
 * 色相用角度（0–360），饱和度与明度用 0–1，输出 `#RRGGBB`。
 */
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
