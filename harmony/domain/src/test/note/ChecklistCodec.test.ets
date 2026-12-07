import { describe, it } from '@ohos/hypium';
import { eq, eqList, ok } from '../TestSupport';
import {
  CHECKED_SYM,
  SAVED_CHECKLIST_OPTIONS,
  UNCHECKED_SYM,
  ChecklistItem,
  ChecklistTextOptions,
  countCheckedItems,
  countUncheckedItems,
  parseChecklist,
  serializeChecklist,
} from '../../main/ets/note/ChecklistCodec';

/**
 * 清单文本的读写。格式取自安卓版使用的 checklistview 库（ChecklistManager），
 * 场景对应 spec `note-checklist` 的“转为清单”“清单的保存格式”“有已勾选项时转回文本的选项”。
 */
export default function checklistCodecTest() {
  describe('ChecklistCodecTest', () => {
    it('parsesCheckedAndUncheckedMarks', 0, () => {
      const items = parseChecklist(`${CHECKED_SYM}done\n${UNCHECKED_SYM}undone`);
      eq(items.length, 2, '清单项数量');
      eq(items[0].text, 'done', '已勾选项的文字不含标记');
      ok(items[0].checked, '以 [x] 开头的项已勾选');
      eq(items[1].text, 'undone', '未勾选项的文字不含标记');
      ok(!items[1].checked, '以 [ ] 开头的项未勾选');
    });

    it('parseDropsEmptyLinesAndKeepsOrder', 0, () => {
      // spec：多行文本转清单，空行被丢弃
      const items = parseChecklist('first\n\nsecond\n\n\nthird\n\n\n');
      eqList(items.map((item) => item.text), ['first', 'second', 'third'], '空行不生成清单项');
    });

    it('parseStripsMarksInsideALine', 0, () => {
      const items = parseChecklist('a [x] b [ ] c');
      eq(items[0].text, 'a b c', '行内的标记连同其后的空格一起被去掉');
      ok(!items[0].checked, '行首不是标记时不算已勾选');
      eq(parseChecklist('[x]noSpace')[0].text, '[x]noSpace', '标记后面必须有空格才算标记');
    });

    it('parseOfEmptyTextGivesNoItems', 0, () => {
      eq(parseChecklist('').length, 0, '空文本没有清单项');
    });

    it('serializeWritesEveryItemWithItsMark', 0, () => {
      // spec：保存含勾选项的清单（2 个已勾选项和 3 个未勾选项）
      const items = [
        new ChecklistItem('a', false),
        new ChecklistItem('b', true),
        new ChecklistItem('c', false),
        new ChecklistItem('d', true),
        new ChecklistItem('e', false),
      ];
      const text = serializeChecklist(items, SAVED_CHECKLIST_OPTIONS);
      eqList(text.split('\n'), ['[ ] a', '[x] b', '[ ] c', '[x] d', '[ ] e'], '每项一行，行首为标记');
    });

    it('serializeCanDropCheckedItemsOrMarks', 0, () => {
      // spec：选择不保留已勾选项；选择保留勾选标记
      const items = [
        new ChecklistItem('a', false),
        new ChecklistItem('b', true),
        new ChecklistItem('c', false),
      ];
      const dropChecked = new ChecklistTextOptions();
      dropChecked.keepChecked = false;
      eq(serializeChecklist(items, dropChecked), '[ ] a\n[ ] c', '不保留已勾选项时其余每项独占一行');
      const noMarks = new ChecklistTextOptions();
      noMarks.showChecks = false;
      eq(serializeChecklist(items, noMarks), 'a\nb\nc', '不带标记');
      const plain = new ChecklistTextOptions();
      plain.keepChecked = false;
      plain.showChecks = false;
      eq(serializeChecklist(items, plain), 'a\nc', '没有已勾选项的清单转回文本时不带标记');
    });

    it('roundTripsThroughTheSavedFormat', 0, () => {
      const items = [
        new ChecklistItem('买菜', false),
        new ChecklistItem('做饭', true),
        new ChecklistItem('', false),
      ];
      const restored = parseChecklist(serializeChecklist(items, SAVED_CHECKLIST_OPTIONS));
      eq(restored.length, 3, '往返后项数不变');
      eqList(restored.map((item) => item.text), ['买菜', '做饭', ''], '往返后文字不变');
      eqList(restored.map((item) => String(item.checked)), ['false', 'true', 'false'], '往返后勾选状态不变');
    });

    it('countsCheckedAndUncheckedItems', 0, () => {
      // spec `note-editing`：含 5 个清单项、其中 2 项已勾选 → “2 (40%)”
      const text = '[ ] one\n[x] two\n[ ] three\n[x] four\n[ ] five';
      const completed = countCheckedItems(text);
      const total = completed + countUncheckedItems(text);
      eq(completed, 2, '已勾选项数');
      eq(total, 5, '清单项总数');
      eq(`${completed} (${Math.round(completed / total * 100)}%)`, '2 (40%)', '信息页的清单项一栏');
    });
  });
}
