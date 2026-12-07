import { DefaultWordCounter, Note, NoteInfo, getNoteInfo, relativeTime, formatDate } from 'domain';
import { NoteSection, SortColumn } from 'data';

/**
 * 列表页的展示规则（任务组 5）：视图模式、排序、锁定遮蔽、分类配色、滑动动作与批量操作。
 * 这些判断都不碰界面与系统能力，可以在主机上单测；页面只负责按结果渲染。
 */

/** 列表项的视图模式。 */
export enum ViewMode {
  Expanded = 0,
  Compact = 1,
}

/** 由设置里的“展开视图”开关得到视图模式。 */
export function viewModeOf(expandedView: boolean): ViewMode {
  return expandedView ? ViewMode.Expanded : ViewMode.Compact;
}

/** 排序菜单的一项。 */
export class SortOption {
  /** 设置里保存的值，与安卓版一致：title、creation、last_modification、alarm。 */
  value: string = '';
  /** 在 `sortable_columns_human_readable` 数组里的下标，菜单文字取那里。 */
  index: number = 0;
  /** 对应的查询排序。 */
  column: SortColumn = SortColumn.Title;

  constructor(value: string = '', index: number = 0, column: SortColumn = SortColumn.Title) {
    this.value = value;
    this.index = index;
    this.column = column;
  }
}

/** 排序菜单，顺序与安卓版一致。 */
export const SORT_OPTIONS: SortOption[] = [
  new SortOption('title', 0, SortColumn.Title),
  new SortOption('creation', 1, SortColumn.Creation),
  new SortOption('last_modification', 2, SortColumn.LastModification),
  new SortOption('alarm', 3, SortColumn.Reminder),
];

/** 设置里的排序值转成查询排序；认不出来时按标题。 */
export function sortColumnOf(setting: string): SortColumn {
  const option = SORT_OPTIONS.find((candidate) => candidate.value === setting);
  return option === undefined ? SortColumn.Title : option.column;
}

/** 分类配色的四种取值，与安卓版一致。 */
export enum ColorMode {
  Disabled = 0,
  Strip = 1,
  List = 2,
  Complete = 3,
}

/** 设置里的分类配色取值转成枚举；认不出来时用“仅色条”（安卓版的默认值）。 */
export function colorModeOf(setting: string): ColorMode {
  switch (setting) {
    case 'disabled':
      return ColorMode.Disabled;
    case 'list':
      return ColorMode.List;
    case 'complete':
      return ColorMode.Complete;
    default:
      return ColorMode.Strip;
  }
}

/** 列表卡片用不用分类颜色作背景。 */
export function usesCategoryBackground(mode: ColorMode): boolean {
  return mode === ColorMode.List || mode === ColorMode.Complete;
}

/** 编辑页用不用分类颜色条。 */
export function usesCategoryStrip(mode: ColorMode): boolean {
  return mode === ColorMode.Strip || mode === ColorMode.Complete;
}

/** 颜色亮度，与安卓版 ColorsUtil 的公式一致。 */
export function colorLuminance(argb: number): number {
  const red = (argb >> 16) & 0xff;
  const green = (argb >> 8) & 0xff;
  const blue = argb & 0xff;
  return 0.2126 * red + 0.7152 * green + 0.0722 * blue;
}

/** 背景上该用深色还是浅色文字：亮度超过 100 用深色。 */
export function contrastOn(argb: number): string {
  return colorLuminance(argb) > 100 ? '#000000' : '#FFFFFF';
}

/** 把带符号十进制的颜色字符串转成数值；空或认不出来时返回 null。 */
export function parseArgb(color: string): number | null {
  return /^-?\d+$/.test(color) ? Number(color) : null;
}

/** 滑动会执行的动作。 */
export enum SwipeAction {
  None = 0,
  Restore = 1,
  RemoveCategory = 2,
  Archive = 3,
  Trash = 4,
}

/**
 * 一次滑动该做什么，与安卓版 ListFragment.onNoteSwipedPerformAction 一致：
 * 未分类分区不能滑动；回收站里是恢复；分类里是移除分类；
 * 归档里是移入回收站；笔记分区按“滑动移入回收站”的开关决定是归档还是移入回收站。
 */
export function swipeAction(section: NoteSection, swipeEnabled: boolean, swipeToTrash: boolean): SwipeAction {
  if (!swipeEnabled || section === NoteSection.Uncategorized) {
    return SwipeAction.None;
  }
  switch (section) {
    case NoteSection.Trash:
      return SwipeAction.Restore;
    case NoteSection.Category:
      return SwipeAction.RemoveCategory;
    case NoteSection.Archive:
      return SwipeAction.Trash;
    default:
      return swipeToTrash ? SwipeAction.Trash : SwipeAction.Archive;
  }
}

/** 批量操作。 */
export enum BatchAction {
  Categorize = 0,
  Tag = 1,
  Share = 2,
  Merge = 3,
  Archive = 4,
  Trash = 5,
  SelectAll = 6,
  Reminder = 7,
}

/**
 * 批量操作是否可用。
 * - 分享只在选中一条时可用，合并只在选中两条及以上时可用（spec `note-organization`）
 * - 所选笔记含锁定笔记时，除全选与合并外都要先验证密码；未验证时这些操作不可用
 */
export function isBatchActionEnabled(action: BatchAction, selectedCount: number, anyLocked: boolean,
  passwordVerified: boolean): boolean {
  if (selectedCount === 0) {
    return action === BatchAction.SelectAll;
  }
  if (action === BatchAction.Share && selectedCount !== 1) {
    return false;
  }
  if (action === BatchAction.Merge && selectedCount < 2) {
    return false;
  }
  if (anyLocked && !passwordVerified && action !== BatchAction.SelectAll && action !== BatchAction.Merge) {
    return false;
  }
  return true;
}

/** 列表项的展示数据。 */
export class NoteListItem {
  id: number = 0;
  title: string = '';
  /** 摘要：展开视图显示正文，紧凑视图为空；锁定的笔记为空。 */
  content: string = '';
  /** 锁定的笔记在列表里隐藏正文与缩略图。 */
  masked: boolean = false;
  /** 分类颜色的 ARGB 值；没有分类时为空。 */
  categoryColor: number | null = null;
  /** 需要分类配色作背景时的背景色。 */
  background: string = '';
  /** 背景上的文字颜色。 */
  foreground: string = '';
  /** 时间文字：美化日期时用相对时间。 */
  timeText: string = '';
  /** 清单进度文字，如 “2/5”；不是清单时为空。 */
  checklistText: string = '';
  /** 提醒文字；没有提醒时为空。 */
  reminderText: string = '';
  /** 是否有位置。 */
  hasLocation: boolean = false;
  /** 附件数量。 */
  attachmentCount: number = 0;
  /** 是否有附件（紧凑视图画缩略图用；锁定的笔记不画）。 */
  showThumbnail: boolean = false;
}

/** 生成列表项需要的设置。 */
export class ListItemOptions {
  viewMode: ViewMode = ViewMode.Compact;
  colorMode: ColorMode = ColorMode.Strip;
  prettifiedDates: boolean = true;
  /** 排序方式；提醒分区会按提醒时间显示。 */
  sortColumn: SortColumn = SortColumn.Title;
}

function titleOf(note: Note): string {
  if (note.title !== '') {
    return note.title;
  }
  // 没有标题时用正文的第一行，与安卓版一样
  const firstLine = note.content.split('\n')[0];
  return firstLine.length > 120 ? `${firstLine.substring(0, 120)}…` : firstLine;
}

/**
 * 把一条笔记变成列表项。
 * @param now 当前时间，用于相对时间与“提醒已过”的判断
 */
export function listItemOf(note: Note, options: ListItemOptions, now: number): NoteListItem {
  const item = new NoteListItem();
  item.id = note.creation ?? 0;
  item.title = titleOf(note);
  item.masked = note.locked;
  if (!note.locked && options.viewMode === ViewMode.Expanded) {
    item.content = note.content;
  }
  item.attachmentCount = note.attachments.length;
  item.showThumbnail = !note.locked && note.attachments.length > 0;
  item.hasLocation = note.longitude !== null && note.longitude !== 0;
  const info: NoteInfo = getNoteInfo(note, new DefaultWordCounter());
  if (note.checklist) {
    item.checklistText = `${info.checklistCompletedItems}/${info.checklistItems}`;
  }
  if (note.alarm !== null && note.alarm !== '') {
    const alarm = Number(note.alarm);
    if (Number.isFinite(alarm) && alarm > 0) {
      item.reminderText = options.prettifiedDates ? relativeTime(alarm, now, null) : formatDate(alarm, 'yyyy-MM-dd HH:mm');
    }
  }
  if (options.prettifiedDates && note.lastModification !== null) {
    item.timeText = relativeTime(note.lastModification, now, null);
  } else if (note.lastModification !== null) {
    item.timeText = formatDate(note.lastModification, 'yyyy-MM-dd HH:mm');
  }
  if (note.category !== null) {
    const argb = parseArgb(note.category.color);
    item.categoryColor = argb;
    if (argb !== null && usesCategoryBackground(options.colorMode)) {
      item.background = argbCss(argb);
      item.foreground = contrastOn(argb);
    }
  }
  return item;
}

/** ARGB 整数变成 #RRGGBB。 */
export function argbCss(argb: number): string {
  let hex = (argb & 0xffffff).toString(16);
  while (hex.length < 6) {
    hex = `0${hex}`;
  }
  return `#${hex}`;
}
