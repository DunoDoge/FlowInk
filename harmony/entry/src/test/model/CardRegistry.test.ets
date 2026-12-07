import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { CardRegistry } from '../../main/ets/model/CardRegistry';

/** 卡片实例登记表（任务 11.3）。 */
export default function cardRegistryTest() {
  describe('CardRegistryTest', () => {
    it('roundTripsThroughJson', 0, () => {
      const registry = new CardRegistry();
      registry.upsert('form-1', 'simple', 'sig-a');
      registry.upsert('form-2', 'list', 'sig-b');
      const restored = CardRegistry.decode(registry.encode());
      eq(restored.entries.length, 2, '两个实例');
      eq(restored.signatureOf('form-2'), 'sig-b', '签名还原');
      eq(restored.entries[0].name, 'simple', '名字还原');
    });

    it('decodesBrokenJsonAsEmpty', 0, () => {
      ok(CardRegistry.decode('').entries.length === 0, '空字符串');
      ok(CardRegistry.decode('not json').entries.length === 0, '不是 JSON');
      ok(CardRegistry.decode('{}').entries.length === 0, '不是数组');
      ok(CardRegistry.decode('[{"name":"simple"}]').entries.length === 0, '没有实例标识');
    });

    it('updatesExistingEntries', 0, () => {
      const registry = new CardRegistry();
      registry.upsert('form-1', 'simple', 'old');
      registry.upsert('form-1', 'simple', 'new');
      eq(registry.entries.length, 1, '不重复添加');
      eq(registry.signatureOf('form-1'), 'new', '签名更新');
    });

    it('removesEntries', 0, () => {
      const registry = new CardRegistry();
      registry.upsert('form-1', 'simple', 'sig');
      registry.remove('form-1');
      ok(registry.signatureOf('form-1') === null, '移除后没有登记');
    });
  });
}
