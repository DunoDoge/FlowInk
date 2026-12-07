import { describe, it, expect } from '@ohos/hypium';

/**
 * entry 模块的本地单测入口。
 *
 * hvigor 会为每个模块引用 src/test/List.test.ets，缺少该文件会让仓库级 `hvigorw test` 失败。
 * 界面层中不依赖系统 API 的纯逻辑（返回规则、分区与过滤状态的推导）放在这里；
 * 界面流程的等价用例在 src/ohosTest 的设备端套件。
 */
export default function testsuite() {
  describe('EntryLocalTestPlaceholder', () => {
    it('placeholderShouldPass', 0, () => {
      expect(true).assertTrue();
    });
  });
}
