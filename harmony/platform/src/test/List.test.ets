import { describe, it, expect } from '@ohos/hypium';

/**
 * platform 模块的本地单测入口。
 *
 * hvigor 会为每个模块引用 src/test/List.test.ets，缺少该文件会让仓库级 `hvigorw test` 失败。
 * 平台适配层依赖系统 Kit，本地测试无法加载，其用例在 entry/src/ohosTest 的设备端套件；
 * 不依赖系统 API 的纯逻辑（提醒登记表的配额排序、载荷编解码）放在这里。
 */
export default function testsuite() {
  describe('PlatformLocalTestPlaceholder', () => {
    it('placeholderShouldPass', 0, () => {
      expect(true).assertTrue();
    });
  });
}
