import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import {
  CLEAR_TAGS_SQL,
  INSERT_TAG_SQL,
  LIST_TAGS_SQL,
  catalogOrder,
  pendingRegistrations,
  tagsToRegister,
} from '../../main/ets/store/TagRegistry';

/**
 * 标签注册表的纯逻辑（任务 1.2、2.1、2.2、2.3）：
 * 注册去重、保持插入顺序、按注册表顺序合并，以及清空。
 * 真正写库由 `NoteStore` 调用这些语句完成（设备端用例覆盖）。
 */
export default function tagRegistryTest() {
  describe('TagRegistryTest', () => {
    it('normalizesAndDeduplicates', 0, () => {
      eqList(tagsToRegister(['#b', ' #a ', '#b', '', '   ', '#c']), ['#b', '#a', '#c'], '去空白、去重、保持首次出现顺序');
      eqList(tagsToRegister([]), [], '空列表');
    });

    it('keepsExistingRegistryOrderAndAppendsNewTags', 0, () => {
      const registry = ['#work', '#travel'];
      eqList(pendingRegistrations(registry, ['#travel', '#idea', '#work', '#idea']), ['#idea'],
        '只写注册表里没有的新标签');
      eqList(catalogOrder(registry, ['#idea', '#work']), ['#work', '#travel', '#idea'],
        '注册表在前，新标签按出现顺序追加');
    });

    it('removedLastReferenceStillRemainsInTheCatalog', 0, () => {
      // spec `note-organization`：移除最后一个引用后再次打开标签框仍能选到 work
      const registry = ['#work', '#travel'];
      eqList(catalogOrder(registry, ['#travel']), ['#work', '#travel'], 'work 没有引用也保留在目录里');
    });

    it('usesStatementsThatAreIdempotentAndOrdered', 0, () => {
      ok(LIST_TAGS_SQL.includes('ORDER BY rowid'), '按注册顺序读出');
      ok(LIST_TAGS_SQL.startsWith('SELECT text FROM tags'), '从标签表读取');
      ok(INSERT_TAG_SQL.includes('INSERT OR IGNORE'), '重复注册被忽略');
      ok(CLEAR_TAGS_SQL.startsWith('DELETE FROM tags'), '清空所有数据时清空注册表');
    });

    it('registersDuplicatesOnlyOnce', 0, () => {
      // 模拟 listTags 读回后再次注册同一批标签：不产生重复项
      const registered = tagsToRegister(['#a', '#a', '#b']);
      eq(registered.length, 2, '注册表里每个标签只有一条');
      eq(registered[1], '#b', '顺序稳定');
    });
  });
}
