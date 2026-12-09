import { describe, it } from '@ohos/hypium';
import { eq } from '../TestSupport';
import { hsvHex } from '../../main/ets/model/ColorRules';

/** 颜色格式化的纯规则。 */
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
  });
}
