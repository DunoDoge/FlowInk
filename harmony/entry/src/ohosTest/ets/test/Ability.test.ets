import { describe, it, expect } from '@ohos/hypium';

/**
 * 设备端测试套件的起点：先证明测试框架能在设备上运行。
 * 对应安卓仪器测试类的界面流程用例在后续任务组中加入。
 */
export default function abilityTest() {
  describe('FlowInkSmokeTest', () => {
    it('frameworkRunsOnDevice', 0, () => {
      expect('FlowInk').assertEqual('FlowInk');
    });
  });
}
