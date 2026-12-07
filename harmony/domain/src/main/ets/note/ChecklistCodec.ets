/**
 * 清单的文本格式，与安卓版一致，以保证备份互通：每行一项，已勾选项以 “[x] ” 开头，
 * 未勾选项以 “[ ] ” 开头。
 */
export const CHECKED_SYM: string = '[x] ';
export const UNCHECKED_SYM: string = '[ ] ';

/** 清单里的一项。 */
export class ChecklistItem {
  text: string;
  checked: boolean;

  constructor(text: string, checked: boolean) {
    this.text = text;
    this.checked = checked;
  }
}

/** 转回纯文本时的选项。 */
export class ChecklistTextOptions {
  /** 是否保留已勾选项。 */
  keepChecked: boolean = true;
  /** 是否在每行开头写上勾选标记。 */
  showChecks: boolean = true;
}

/** 保存到正文时使用的选项：所有项都写入，并带上标记。 */
export const SAVED_CHECKLIST_OPTIONS: ChecklistTextOptions = new ChecklistTextOptions();

const CHECKED_MARK_PATTERN: RegExp = /\[x\] /g;
const UNCHECKED_MARK_PATTERN: RegExp = /\[ \] /g;

/**
 * 把正文解析成清单。空行不生成清单项。
 * 与安卓版一致：行首的标记决定该项是否已勾选，行内其余位置的标记也会被去掉。
 */
export function parseChecklist(text: string): ChecklistItem[] {
  const items: ChecklistItem[] = [];
  if (text.length === 0) {
    return items;
  }
  for (const line of text.split('\n')) {
    if (line.length === 0) {
      continue;
    }
    const checked = line.indexOf(CHECKED_SYM) === 0;
    const itemText = line.replace(CHECKED_MARK_PATTERN, '').replace(UNCHECKED_MARK_PATTERN, '');
    items.push(new ChecklistItem(itemText, checked));
  }
  return items;
}

/** 把清单写回正文，每项一行。 */
export function serializeChecklist(items: ChecklistItem[], options: ChecklistTextOptions): string {
  const lines: string[] = [];
  for (const item of items) {
    if (item.checked && !options.keepChecked) {
      continue;
    }
    const mark = options.showChecks ? (item.checked ? CHECKED_SYM : UNCHECKED_SYM) : '';
    lines.push(mark + item.text);
  }
  return lines.join('\n');
}

/** 正文里已勾选项的数量。 */
export function countCheckedItems(text: string): number {
  return countOccurrences(text, CHECKED_SYM);
}

/** 正文里未勾选项的数量。 */
export function countUncheckedItems(text: string): number {
  return countOccurrences(text, UNCHECKED_SYM);
}

/** 统计 sub 在 text 中出现的次数，彼此不重叠。 */
export function countOccurrences(text: string, sub: string): number {
  if (sub.length === 0) {
    return 0;
  }
  return text.split(sub).length - 1;
}
