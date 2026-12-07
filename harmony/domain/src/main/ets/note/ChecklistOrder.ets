import { ChecklistItem } from './ChecklistCodec';

/**
 * 清单项的勾选与排序规则，与安卓版使用的 checklistview 库一致。
 *
 * - 勾选后的位置按“已勾选项行为”设置决定：保持位置、移到清单末尾、移到未勾选项之后
 * - 取消勾选时（非“保持位置”模式）把该项移到第一个已勾选项之前
 * - 拖拽排序只是把一项从原位置挪到新位置，其余项的相对顺序不变
 */

export enum CheckedItemBehavior {
  /** 保持位置。 */
  Hold = 0,
  /** 移到清单末尾。 */
  MoveToBottom = 1,
  /** 移到所有未勾选项之后（即已勾选项块的开头）。 */
  MoveToEndOfUnchecked = 2,
}

/** 把设置里的取值（"0"/"1"/"2"）转成枚举；认不出来时保持位置。 */
export function behaviorOf(setting: string): CheckedItemBehavior {
  switch (setting) {
    case '1':
      return CheckedItemBehavior.MoveToBottom;
    case '2':
      return CheckedItemBehavior.MoveToEndOfUnchecked;
    default:
      return CheckedItemBehavior.Hold;
  }
}

function copyItems(items: ChecklistItem[]): ChecklistItem[] {
  return items.map((item) => new ChecklistItem(item.text, item.checked));
}

/** 把一项从 from 挪到 to；越界时原样返回。 */
export function moveItem(items: ChecklistItem[], from: number, to: number): ChecklistItem[] {
  if (from < 0 || from >= items.length || to < 0 || to > items.length || from === to) {
    return copyItems(items);
  }
  const result = copyItems(items);
  const moved = result.splice(from, 1)[0];
  result.splice(to > from ? to - 1 : to, 0, moved);
  return result;
}

/** 勾选一项：先改状态，再按设置决定位置。 */
export function checkItem(items: ChecklistItem[], index: number, behavior: CheckedItemBehavior): ChecklistItem[] {
  if (index < 0 || index >= items.length) {
    return copyItems(items);
  }
  const result = copyItems(items);
  result[index].checked = true;
  if (behavior === CheckedItemBehavior.Hold || index === result.length - 1) {
    return result;
  }
  if (behavior === CheckedItemBehavior.MoveToBottom) {
    const moved = result.splice(index, 1)[0];
    result.push(moved);
    return result;
  }
  // 移到未勾选项之后：从末尾往前找第一个未勾选项，插到它后面
  for (let j = result.length - 1; j > index; j--) {
    if (!result[j].checked) {
      const moved = result.splice(index, 1)[0];
      result.splice(j, 0, moved);
      return result;
    }
  }
  return result;
}

/** 取消勾选一项：先改状态，再按设置把它移到第一个已勾选项之前。 */
export function uncheckItem(items: ChecklistItem[], index: number, behavior: CheckedItemBehavior): ChecklistItem[] {
  if (index < 0 || index >= items.length) {
    return copyItems(items);
  }
  const result = copyItems(items);
  result[index].checked = false;
  if (behavior === CheckedItemBehavior.Hold) {
    return result;
  }
  let position = 0;
  for (let i = 0; i < result.length; i++) {
    position = i;
    if (result[i].checked) {
      break;
    }
  }
  const moved = result.splice(index, 1)[0];
  const insertAt = position > result.length ? result.length : position;
  result.splice(insertAt, 0, moved);
  return result;
}

/** 勾选或取消勾选一项，返回新的清单。 */
export function toggleItem(items: ChecklistItem[], index: number, behavior: CheckedItemBehavior): ChecklistItem[] {
  if (index < 0 || index >= items.length) {
    return copyItems(items);
  }
  return items[index].checked
    ? uncheckItem(items, index, behavior)
    : checkItem(items, index, behavior);
}

/**
 * 把已勾选项手动移到末尾（清单菜单里的“移动已勾选项到底部”）。
 * 未勾选项之间的相对顺序、已勾选项之间的相对顺序都不变。
 */
export function moveCheckedToBottom(items: ChecklistItem[]): ChecklistItem[] {
  const unchecked = items.filter((item) => !item.checked).map((item) => new ChecklistItem(item.text, false));
  const checked = items.filter((item) => item.checked).map((item) => new ChecklistItem(item.text, true));
  return unchecked.concat(checked);
}

/** 在第一项之前或最后一项之后插入新项（换行拆分时用）。 */
export function insertItem(items: ChecklistItem[], index: number, text: string): ChecklistItem[] {
  const result = copyItems(items);
  const at = index < 0 ? 0 : (index > result.length ? result.length : index);
  result.splice(at, 0, new ChecklistItem(text, false));
  return result;
}
