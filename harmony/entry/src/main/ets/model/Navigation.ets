import { NoteSection } from 'data';

/**
 * 主界面的分区与侧边栏菜单。
 *
 * 与安卓版一致：菜单默认是动态的，没有内容的分区与分类不显示；可以关掉“动态菜单”让全部入口常显。
 * 分区、入口是否显示都属于可以单测的判断，所以放在这里，页面只负责渲染。
 */

/** 一个菜单入口。 */
export class MenuEntry {
  /** 入口标识：分区用 `section:<值>`，分类用 `category:<标识>`。 */
  id: string = '';
  /** 分区入口的分区值；分类入口为 -1。 */
  section: number = -1;
  /** 分类入口的分类标识；分区入口为 0。 */
  categoryId: number = 0;
  /** 标题的字符串资源名，页面用 `$r` 取。 */
  titleResource: string = '';
  /** 计数。 */
  count: number = 0;
  /** 是否显示。 */
  visible: boolean = true;
  /** 分类颜色的 ARGB 值，分区入口为 0。 */
  color: number = 0;
}

/** 菜单的可见性设置。 */
export class MenuOptions {
  /** 动态菜单：隐藏空的分区与分类。 */
  dynamic: boolean = true;
  /** 是否显示“未分类”入口。 */
  showUncategorized: boolean = true;
}

/** 某个分区的笔记数量。 */
export class SectionCount {
  section: number = 0;
  count: number = 0;
}

/** 某个分类的笔记数量。 */
export class CategoryCount {
  categoryId: number = 0;
  name: string = '';
  color: string = '';
  count: number = 0;
}

/** 分区入口的标题资源名。 */
export function sectionTitleResource(section: number): string {
  switch (section) {
    case NoteSection.Archive:
      return 'archive';
    case NoteSection.Trash:
      return 'trash';
    case NoteSection.Reminders:
      return 'reminders';
    case NoteSection.Uncategorized:
      return 'settings_show_uncategorized';
    default:
      return 'notes';
  }
}

/**
 * 生成侧边栏菜单的全部入口，按安卓版 `navigation_list` 的顺序：笔记、归档、提醒、回收站、未分类，然后是分类。
 * 是否隐藏空入口由 `MenuOptions.dynamic` 决定；未分类入口另外受“显示未分类”开关控制。
 */
export function buildMenu(sections: SectionCount[], categories: CategoryCount[], options: MenuOptions): MenuEntry[] {
  const entries: MenuEntry[] = [];
  const sectionNumbers: number[] = [NoteSection.Notes, NoteSection.Archive, NoteSection.Reminders, NoteSection.Trash];
  for (const section of sectionNumbers) {
    const entry = new MenuEntry();
    entry.id = `section:${section}`;
    entry.section = section;
    entry.titleResource = sectionTitleResource(section);
    const counted = sections.find((candidate) => candidate.section === section);
    entry.count = counted === undefined ? 0 : counted.count;
    // 安卓版 checkSkippableItem 没有笔记分区这一项，“笔记”入口永远显示
    entry.visible = section === NoteSection.Notes || !options.dynamic || entry.count > 0;
    entries.push(entry);
  }
  const uncategorized = new MenuEntry();
  uncategorized.id = `section:${NoteSection.Uncategorized}`;
  uncategorized.section = NoteSection.Uncategorized;
  uncategorized.titleResource = sectionTitleResource(NoteSection.Uncategorized);
  const counted = sections.find((candidate) => candidate.section === NoteSection.Uncategorized);
  uncategorized.count = counted === undefined ? 0 : counted.count;
  uncategorized.visible = options.showUncategorized && (!options.dynamic || uncategorized.count > 0);
  entries.push(uncategorized);
  for (const category of categories) {
    const entry = new MenuEntry();
    entry.id = `category:${category.categoryId}`;
    entry.section = NoteSection.Category;
    entry.categoryId = category.categoryId;
    entry.titleResource = '';
    entry.count = category.count;
    entry.visible = !options.dynamic || category.count > 0;
    entry.color = parseColor(category.color);
    entries.push(entry);
  }
  return entries;
}

/** 当前可见的入口。 */
export function visibleEntries(entries: MenuEntry[]): MenuEntry[] {
  return entries.filter((entry) => entry.visible);
}

/** 分类颜色的字符串形式（带符号十进制 ARGB）转成数值；认不出来时用黑色。 */
export function parseColor(color: string): number {
  return /^-?\d+$/.test(color) ? Number(color) : 0;
}

/** 侧边栏已展开时选中某个入口，返回它的标识供页面比对。 */
export function entryIdOf(section: number, categoryId: number): string {
  return section === NoteSection.Category ? `category:${categoryId}` : `section:${section}`;
}
