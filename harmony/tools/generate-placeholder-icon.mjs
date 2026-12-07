/**
 * 生成占位应用图标（分层图标：前景 + 背景，以及启动页图标）。
 *
 * 只依赖 Node 内置的 zlib，手写 PNG 编码，保证图标来源可复现。
 * 这是程序生成的占位图标，不包含任何上游 Omni-Notes 的图形；品牌图标定稿后直接替换
 * AppScope/resources/base/media 与 entry/src/main/resources/base/media 下的同名文件即可。
 *
 * 用法：node tools/generate-placeholder-icon.mjs <harmony 目录的绝对路径>
 */
import { deflateSync } from 'node:zlib';
import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const CRC_TABLE = new Int32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) {
    c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  }
  CRC_TABLE[n] = c;
}

function crc32(buf) {
  let c = -1;
  for (let i = 0; i < buf.length; i++) {
    c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ -1) >>> 0;
}

function pngChunk(type, data) {
  const out = Buffer.alloc(12 + data.length);
  out.writeUInt32BE(data.length, 0);
  out.write(type, 4, 'ascii');
  data.copy(out, 8);
  out.writeUInt32BE(crc32(out.subarray(4, 8 + data.length)), 8 + data.length);
  return out;
}

/** 把 RGBA 像素写成 8 位 RGBA 的 PNG。 */
function writePng(path, width, height, rgba) {
  const raw = Buffer.alloc((width * 4 + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (width * 4 + 1)] = 0;
    Buffer.from(rgba.buffer, y * width * 4, width * 4).copy(raw, y * (width * 4 + 1) + 1);
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;
  const png = Buffer.concat([
    Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', deflateSync(raw, { level: 9 })),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
  mkdirSync(dirname(path), { recursive: true });
  writeFileSync(path, png);
}

const SIZE = 1024;
const SUPERSAMPLE = 4;

function hex(color) {
  return [parseInt(color.slice(1, 3), 16), parseInt(color.slice(3, 5), 16), parseInt(color.slice(5, 7), 16)];
}

const TOP = hex('#1d2b53');
const BOTTOM = hex('#0f7b8a');

/** 背景色：自上而下的线性渐变。y 为以画布顶边为 0、底边为 1 的坐标。 */
function backgroundAt(y) {
  const t = Math.min(1, Math.max(0, y));
  const [r1, g1, b1] = TOP;
  const [r2, g2, b2] = BOTTOM;
  return [r1 + (r2 - r1) * t, g1 + (g2 - g1) * t, b1 + (b2 - b1) * t, 255];
}

/** 圆盘与尖端点的凸包：两条切线围成的锥形，接上下方圆盘的圆弧。 */
const DROP_HEIGHT = 0.46;
const DROP_RADIUS = DROP_HEIGHT * 0.36;
const DROP_TIP_Y = -DROP_HEIGHT / 2;
const DROP_CENTER_Y = DROP_HEIGHT / 2 - DROP_RADIUS;
const TIP_TO_CENTER = DROP_CENTER_Y - DROP_TIP_Y;
const TANGENT_LENGTH = Math.sqrt(TIP_TO_CENTER * TIP_TO_CENTER - DROP_RADIUS * DROP_RADIUS);

function insideDrop(x, y) {
  const belowTip = y - DROP_TIP_Y;
  if (belowTip < 0) {
    return false;
  }
  if (Math.hypot(x, y - DROP_CENTER_Y) <= DROP_RADIUS) {
    return true;
  }
  // 锥形段：到切点所在平面为止，半宽随深度线性增大
  const tangentDepth = TANGENT_LENGTH * TANGENT_LENGTH / TIP_TO_CENTER;
  return belowTip <= tangentDepth && Math.abs(x) <= belowTip * DROP_RADIUS / TANGENT_LENGTH;
}

function renderIcon(size, withBackground) {
  const rgba = new Uint8Array(size * size * 4);
  for (let py = 0; py < size; py++) {
    for (let px = 0; px < size; px++) {
      let hit = 0;
      for (let sy = 0; sy < SUPERSAMPLE; sy++) {
        for (let sx = 0; sx < SUPERSAMPLE; sx++) {
          const x = (px + (sx + 0.5) / SUPERSAMPLE) / size - 0.5;
          const y = (py + (sy + 0.5) / SUPERSAMPLE) / size - 0.5;
          if (insideDrop(x, y)) {
            hit++;
          }
        }
      }
      const cover = hit / (SUPERSAMPLE * SUPERSAMPLE);
      const idx = (py * size + px) * 4;
      if (withBackground) {
        const bg = backgroundAt(py / size);
        for (let c = 0; c < 3; c++) {
          rgba[idx + c] = Math.round(bg[c] + (255 - bg[c]) * cover);
        }
        rgba[idx + 3] = 255;
      } else {
        rgba[idx] = 255;
        rgba[idx + 1] = 255;
        rgba[idx + 2] = 255;
        rgba[idx + 3] = Math.round(255 * cover);
      }
    }
  }
  return rgba;
}

const root = process.argv[2];
if (!root) {
  console.error('用法：node tools/generate-placeholder-icon.mjs <harmony 目录的绝对路径>');
  process.exit(1);
}

writePng(join(root, 'AppScope/resources/base/media/background.png'), SIZE, SIZE, renderIcon(SIZE, true));
writePng(join(root, 'AppScope/resources/base/media/foreground.png'), SIZE, SIZE, renderIcon(SIZE, false));
writePng(join(root, 'entry/src/main/resources/base/media/startIcon.png'), 256, 256, renderIcon(256, true));
console.log('占位图标已生成');
console.log('脚本位置：', fileURLToPath(import.meta.url));
