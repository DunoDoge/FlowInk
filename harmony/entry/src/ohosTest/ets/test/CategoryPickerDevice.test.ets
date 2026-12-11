import { describe, it, expect } from '@ohos/hypium';
import { publishCreatedCategory, takeCreatedCategoryId } from '../../../main/ets/model/CategoryPicker';

/**
 * 跨页面回传新建分类标识的设备端用例：`AppStorage` 只在设备运行时可用。
 * 覆盖需求「新建类别可立即关联到当前笔记」的交接协议：写入后取走一次、取走即删除、
 * 无效标识不写入。
 */
export default function categoryPickerDeviceTest() {
  describe('CategoryPickerDeviceTest', () => {
    it('publishesAndTakesCreatedCategoryOnce', 0, () => {
      publishCreatedCategory(1700000000001);
      expect(takeCreatedCategoryId()).assertEqual(1700000000001);
      expect(takeCreatedCategoryId() === null).assertTrue();
    });

    it('ignoresInvalidCategoryId', 0, () => {
      publishCreatedCategory(0);
      expect(takeCreatedCategoryId() === null).assertTrue();
      publishCreatedCategory(null);
      expect(takeCreatedCategoryId() === null).assertTrue();
    });
  });
}
