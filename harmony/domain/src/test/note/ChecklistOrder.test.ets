import { describe, it } from '@ohos/hypium';
import { eq, ok } from '../TestSupport';
import { ChecklistItem } from '../../main/ets/note/ChecklistCodec';
import {
  CheckedItemBehavior,
  behaviorOf,
  checkItem,
  insertItem,
  moveCheckedToBottom,
  moveItem,
  toggleItem,
  uncheckItem,
} from '../../main/ets/note/ChecklistOrder';

function items(spec: string): ChecklistItem[] {
  // 形如 "a:b:c"：小写未勾选，大写已勾选
  return spec.split(':').map((token) => new ChecklistItem(token.toLowerCase(), token === token.toUpperCase()));
}

function show(list: ChecklistItem[]): string {
  let result = '';
  for (const item of list) {
    result += item.checked ? item.text.toUpperCase() : item.text;
  }
  return result;
}

/**
 * 清单项的勾选与排序规则，对应 spec `note-checklist` 的“已勾选项的位置行为”与拖拽排序，
 * 行为取自安卓版使用的 checklistview 库。
 */
export default function checklistOrderTest() {
  describe('ChecklistOrderTest', () => {
    it('mapsTheThreeBehaviors', 0, () => {
      eq(behaviorOf('0'), CheckedItemBehavior.Hold, '保持位置');
      eq(behaviorOf('1'), CheckedItemBehavior.MoveToBottom, '移到末尾');
      eq(behaviorOf('2'), CheckedItemBehavior.MoveToEndOfUnchecked, '移到未勾选项之后');
      eq(behaviorOf('未知'), CheckedItemBehavior.Hold, '认不出来时保持位置');
    });

    it('holdsPositionWhenConfigured', 0, () => {
      const list = toggleItem(items('a:b:c'), 1, CheckedItemBehavior.Hold);
      eq(show(list), 'aBc', '勾选后位置不变');
    });

    it('movesCheckedToTheBottom', 0, () => {
      const list = toggleItem(items('a:b:c'), 0, CheckedItemBehavior.MoveToBottom);
      eq(show(list), 'bcA', '勾选第一项后移到末尾');
      const last = toggleItem(items('a:b:c'), 2, CheckedItemBehavior.MoveToBottom);
      eq(show(last), 'abB'.replace('B', 'c'.toUpperCase()), '本来就在末尾时不移动');
    });

    it('movesCheckedAfterTheLastUnchecked', 0, () => {
      // 未勾选：a、c；勾选 b 后应排到 c 之后
      const list = toggleItem(items('a:b:c:d'), 1, CheckedItemBehavior.MoveToEndOfUnchecked);
      eq(show(list), 'acdB', '勾选项移到未勾选项之后');
    });

    it('keepsOrderWithinCheckedAndUnchecked', 0, () => {
      let list = items('a:b:c');
      list = toggleItem(list, 0, CheckedItemBehavior.MoveToBottom);
      list = toggleItem(list, 0, CheckedItemBehavior.MoveToBottom);
      eq(show(list), 'cAB', '两次勾选后已勾选项按勾选顺序排在末尾');
    });

    it('movesUncheckedBeforeTheFirstChecked', 0, () => {
      // spec：取消勾选时把该项上移到第一个已勾选项之前
      const list = toggleItem(items('a:B:c'), 1, CheckedItemBehavior.MoveToBottom);
      eq(show(list), 'acb', '没有其他已勾选项时移到末尾');
      ok(!list[2].checked, '取消勾选后不在已勾选块里');
    });

    it('movesUncheckedToTheEndWhenNothingIsChecked', 0, () => {
      const list = uncheckItem(items('A:b:C'), 0, CheckedItemBehavior.MoveToBottom);
      eq(show(list), 'bCa', '取消勾选后移到第一个已勾选项之前');
    });

    it('movesAnItemByDrag', 0, () => {
      eq(show(moveItem(items('a:b:c'), 0, 3)), 'bca', '第一项拖到末尾');
      eq(show(moveItem(items('a:b:c'), 2, 0)), 'cab', '最后一项拖到开头');
      eq(show(moveItem(items('a:b:c'), 1, 1)), 'abc', '原地不动');
      eq(show(moveItem(items('a:b:c'), 5, 0)), 'abc', '越界时原样返回');
    });

    it('insertsANewItem', 0, () => {
      const list = insertItem(items('a:b'), 1, 'x');
      eq(list.length, 3, '插入一项');
      eq(list[1].text, 'x', '插入到指定位置');
      ok(!list[1].checked, '新项未勾选');
    });

    it('movesAllCheckedToTheBottom', 0, () => {
      // 清单菜单里的“移动已勾选项到底部”
      const list = moveCheckedToBottom(items('A:b:C:d'));
      eq(show(list), 'bdAC', '已勾选项按原顺序移到末尾');
    });

    it('doesNotMutateTheOriginalList', 0, () => {
      const original = items('a:b:c');
      toggleItem(original, 0, CheckedItemBehavior.MoveToBottom);
      eq(show(original), 'abc', '原清单不变');
    });
  });
}
