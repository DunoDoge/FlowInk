import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import {
  argbChannels,
  composeArgb,
  formatArgbHex,
  gridColumnsForWidth,
  hsvHex,
  paletteIndexOf,
  parseArgbHex,
  sanitizeHexInput,
} from '../../main/ets/model/ColorRules';

/** 颜色格式化与分类 ARGB 取色的纯规则。 */
export default function colorRulesTest() {
  describe('ColorRulesTest', () => {
    it('formatsPrimaryColors', 0, () => {
      eq(hsvHex(0, 1, 1), '#FF0000', '红');
      eq(hsvHex(120, 1, 1), '#00FF00', '绿');
      eq(hsvHex(240, 1, 1), '#0000FF', '蓝');
    });

    it('formatsGraysAndBlack', 0, () => {
      eq(hsvHex(0, 0, 1), '#FFFFFF', '白');
      eq(hsvHex(0, 0, 0), '#000000', '黑');
    });

    it('wrapsTheHue', 0, () => {
      eq(hsvHex(360, 1, 1), hsvHex(0, 1, 1), '360 度折回 0 度');
      eq(hsvHex(-120, 1, 1), hsvHex(240, 1, 1), '负角度折回');
    });

    it('composesArgbFromChannels', 0, () => {
      eq(composeArgb(255, 244, 67, 54), 0xFFF44336, '不透明橙红');
      eq(composeArgb(128, 255, 87, 34), 0x80FF5722, '半透明橙红');
      eq(composeArgb(0, 0, 0, 0), 0, '全透明黑');
      eq(composeArgb(300, -5, 300, 12.4), 0xFF00FF0C, '越界通道夹取并取整');
    });

    it('splitsArgbIntoChannels', 0, () => {
      const channels = argbChannels(0x80FF5722);
      eq(channels.alpha, 128, 'A');
      eq(channels.red, 255, 'R');
      eq(channels.green, 87, 'G');
      eq(channels.blue, 34, 'B');
      const opaque = argbChannels(0xFFF44336);
      eq(opaque.alpha, 255, '不透明颜色的 A');
    });

    it('formatsArgbHexAsEightUppercaseDigits', 0, () => {
      eq(formatArgbHex(0x80FF5722), '80FF5722', '半透明');
      eq(formatArgbHex(0xFF000000), 'FF000000', '不透明黑');
      eq(formatArgbHex(0), '00000000', '全透明');
      eq(formatArgbHex(0xFF00FF), '00FF00FF', '缺位补零');
    });

    it('parsesThreeAndFourDigitHex', 0, () => {
      eq(parseArgbHex('F00'), 0xFFFF0000, '#RGB 展开');
      eq(parseArgbHex('0f0'), 0xFF00FF00, '#RGB 小写');
      eq(parseArgbHex('8F00'), 0x88FF0000, '#ARGB 展开');
      eq(parseArgbHex('#8F00'), 0x88FF0000, '#ARGB 允许前导 #');
    });

    it('parsesSixAndEightDigitHex', 0, () => {
      eq(parseArgbHex('FF5722'), 0xFFFF5722, '六位补不透明');
      eq(parseArgbHex('#ff5722'), 0xFFFF5722, '六位带 # 与小写');
      eq(parseArgbHex('80FF5722'), 0x80FF5722, '八位 ARGB');
      eq(parseArgbHex('00000000'), 0, '全透明黑');
    });

    it('rejectsInvalidHex', 0, () => {
      ok(parseArgbHex('') === null, '空文本');
      ok(parseArgbHex('#') === null, '只有 #');
      ok(parseArgbHex('F') === null, '一位');
      ok(parseArgbHex('FF') === null, '两位');
      ok(parseArgbHex('FFFFF') === null, '五位');
      ok(parseArgbHex('FFFFFFF') === null, '七位');
      ok(parseArgbHex('GG') === null, '非十六进制字符');
      ok(parseArgbHex('80 FF 57 22') === null, '含空格');
    });

    it('sanitizesHexInput', 0, () => {
      eq(sanitizeHexInput('ff-00 99zz', 8), 'ff0099', '去掉非法字符并保留大小写');
      eq(sanitizeHexInput('00112233AA', 8), '00112233', '超过最大长度截断');
      eq(sanitizeHexInput('#80ff5722', 8), '80ff5722', '去掉 #');
      eq(sanitizeHexInput('', 8), '', '空文本');
    });

    it('findsPaletteIndexByFullArgb', 0, () => {
      const palette: number[] = [0xFFF44336, 0xFFE91E63, 0xFF9C27B0];
      eq(paletteIndexOf(0xFFE91E63, palette), 1, '命中');
      eq(paletteIndexOf(0xE91E63, palette), -1, '缺 alpha 不算命中');
      eq(paletteIndexOf(0x80E91E63, palette), -1, 'alpha 不同不算命中');
      eq(paletteIndexOf(0xFFFFFFFF, palette), -1, '不在色板里');
    });

    it('computesPaletteColumnsFromWidth', 0, () => {
      eq(gridColumnsForWidth(290), 4, '窄屏四列');
      eq(gridColumnsForWidth(314), 5, '参考宽度五列');
      eq(gridColumnsForWidth(400), 6, '宽屏六列');
      eq(gridColumnsForWidth(0), 1, '零宽度至少一列');
      eq(gridColumnsForWidth(-10), 1, '负宽度至少一列');
    });
  });
}
