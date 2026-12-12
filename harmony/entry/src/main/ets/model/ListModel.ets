import { AttachmentKind, CHECKED_SYM, Note, UNCHECKED_SYM, formatDate, kindOf, relativeTime } from 'domain';
import { ENVELOPE_PREFIX, NoteSection, SortColumn } from 'data';
import { formatArgbHex } from './ColorRules';

/**
 * 列表页的展示规则（任务组 5）：视图模式、排序、锁定遮蔽、分类配色、滑动动作与批量操作。
 * 这些判断都不碰界面与系统能力，可以在主机上单测；页面只负责按结果渲染。
 */

/** 清单标记在列表里显示成的符号，与安卓版 Html.fromHtml 解析出的字符一致。 */
const CHECKED_GLYPH: string = '\u2713 ';
const UNCHECKED_GLYPH: string = '\u25FB ';

/** 正文最多显示的字符数（安卓版 TextHelper 里的 CONTENT_SUBSTRING_LENGTH）。 */
const CONTENT_LIMIT: number = 300;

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

/** 悬浮按钮在哪些状态下不显示（安卓版 isFabAllowed）。 */
export function fabAllowed(section: NoteSection, selectedCount: number, hasUndo: boolean,
  drawerOpen: boolean): boolean {
  if (selectedCount > 0 || hasUndo || drawerOpen) {
    return false;
  }
  return section !== NoteSection.Archive && section !== NoteSection.Reminders
    && section !== NoteSection.Trash;
}

/** 多选操作栏是否显示「归档」（安卓版 prepareActionModeMenu 的 showArchive）。 */
export function showsArchive(section: NoteSection, selectedCount: number, firstArchived: boolean): boolean {
  const allowed = section === NoteSection.Notes || section === NoteSection.Reminders
    || section === NoteSection.Uncategorized || section === NoteSection.Category;
  if (!allowed) {
    return false;
  }
  return selectedCount !== 1 || !firstArchived;
}

/** 多选操作栏是否显示「取消归档」（安卓版 prepareActionModeMenu 的 showUnarchive）。 */
export function showsUnarchive(section: NoteSection, selectedCount: number, firstArchived: boolean): boolean {
  const allowed = section === NoteSection.Archive || section === NoteSection.Uncategorized
    || section === NoteSection.Category;
  if (!allowed) {
    return false;
  }
  return selectedCount !== 1 || firstArchived;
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

/**
 * 列表里时间文字前面的说明。取值对应安卓版 TextHelper.getDateText 的三个分支：
 * 按创建时间排序时是“创建于”，按提醒排序时是“提醒设在”或“没有设置提醒”，其余是“更新于”。
 */
export enum DatePrefix {
  None = 0,
  Creation = 1,
  LastUpdate = 2,
  AlarmSetOn = 3,
  NoReminderSet = 4,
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
  /** 时间文字前面的说明，取自安卓版 TextHelper.getDateText 的分支。 */
  timePrefix: DatePrefix = DatePrefix.None;
  /** 是否有提醒（决定列表里画不画闹钟图标）。 */
  hasReminder: boolean = false;
  /** 是否有位置。 */
  hasLocation: boolean = false;
  /** 附件数量。 */
  attachmentCount: number = 0;
  /** 展开视图右侧缩略图用的附件文件名；不显示缩略图时为空。 */
  thumbnailFile: string = '';
}

/** 生成列表项需要的设置。 */
export class ListItemOptions {
  viewMode: ViewMode = ViewMode.Compact;
  colorMode: ColorMode = ColorMode.Strip;
  prettifiedDates: boolean = true;
  /** 排序方式，决定列表里显示哪个时间。 */
  sortColumn: SortColumn = SortColumn.Title;
  /** 列表分区；提醒分区强制按提醒时间显示日期文字。 */
  section: NoteSection = NoteSection.Notes;
  /** “允许免密码访问”开关；关闭时锁定笔记的标题、正文与缩略图都要遮蔽。 */
  passwordAccess: boolean = false;
  /** 相对时间的语言；null 时用英语（relativeTime 的回退）。 */
  locale: string | null = null;
}

/** 安卓版 limit()：超长时截断并补上三个点。 */
function limit(text: string, length: number): string {
  return text.length > length ? `${text.substring(0, length)}...` : text;
}

/**
 * 列表里显示的正文：去掉首尾空白并限长，清单把 “[x] ”“ [ ] ” 换成符号。
 * 与安卓版 TextHelper.parseTitleAndContent 一致。
 * 锁定笔记在库里是 `ENC1:` 密文：这里兜底返回空串，任何调用方都不会把密文渲染出来。
 */
export function displayContent(note: Note): string {
  if (note.locked && note.content.startsWith(ENVELOPE_PREFIX)) {
    return '';
  }
  const text = limit(note.content.trim(), CONTENT_LIMIT);
  if (!note.checklist || text === '') {
    return text;
  }
  return text.split(CHECKED_SYM).join(CHECKED_GLYPH).split(UNCHECKED_SYM).join(UNCHECKED_GLYPH);
}

/**
 * 列表里显示的标题（安卓版 TextHelper.parseTitleAndContent）：
 * 原样显示 note.title，不拿正文首行兜底；锁定的笔记只清空正文，标题不截断
 * （安卓版那句 `!note.getTitle().equals(titleText)` 恒为假，截断分支进不去）。
 */
function titleOf(note: Note): string {
  return note.title;
}

/** 美化日期时用相对时间，否则用完整的日期时间。 */
function formattedDate(timestamp: number | null, options: ListItemOptions, now: number): string {
  if (timestamp === null) {
    return '';
  }
  return options.prettifiedDates
    ? relativeTime(timestamp, now, options.locale)
    : formatDate(timestamp, 'yyyy-MM-dd HH:mm');
}

/** 按排序方式决定列表里显示哪个时间、带什么说明（安卓版 TextHelper.getDateText）。 */
function applyDateText(item: NoteListItem, note: Note, options: ListItemOptions, now: number): void {
  const column = options.section === NoteSection.Reminders ? SortColumn.Reminder : options.sortColumn;
  if (column === SortColumn.Creation) {
    item.timePrefix = DatePrefix.Creation;
    item.timeText = formattedDate(note.creation, options, now);
  } else if (column === SortColumn.Reminder) {
    if (note.alarm === null || note.alarm === '') {
      item.timePrefix = DatePrefix.NoReminderSet;
    } else {
      item.timePrefix = DatePrefix.AlarmSetOn;
      item.timeText = formatDate(Number(note.alarm), 'yyyy-MM-dd HH:mm');
    }
  } else {
    item.timePrefix = DatePrefix.LastUpdate;
    item.timeText = formattedDate(note.lastModification, options, now);
  }
}

/**
 * 把一条笔记变成列表项。
 * @param now 当前时间，用于相对时间与“提醒已过”的判断
 */
export function listItemOf(note: Note, options: ListItemOptions, now: number): NoteListItem {
  const item = new NoteListItem();
  // 访问密码关闭时一律遮蔽；开启但正文仍是密文（未解锁或解密失败）时也按未解锁处理，
  // 这样解密失败不会漏出缩略图，也不会把 ENC1 交给展示层。
  const masked = note.locked && (!options.passwordAccess || note.content.startsWith(ENVELOPE_PREFIX));
  item.id = note.creation ?? 0;
  item.title = titleOf(note);
  item.masked = masked;
  if (!masked && options.viewMode === ViewMode.Expanded) {
    item.content = displayContent(note);
  }
  item.attachmentCount = note.attachments.length;
  if (!masked && note.attachments.length > 0) {
    // 列表用 Image 直接读附件路径；视频首帧需要 AVImageGenerator，不能当图片渲染
    const kind = kindOf(note.attachments[0]);
    if (kind === AttachmentKind.Image || kind === AttachmentKind.Sketch) {
      item.thumbnailFile = note.attachments[0].uriPath;
    }
  }
  item.hasLocation = note.longitude !== null && note.longitude !== 0;
  item.hasReminder = note.alarm !== null && note.alarm !== '';
  applyDateText(item, note, options, now);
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

/** ARGB 整数变成 CSS 颜色：不透明时输出 `#RRGGBB`，半透明时输出 `#AARRGGBB`。 */
export function argbCss(argb: number): string {
  const value = argb >>> 0;
  if ((value >>> 24) === 0xff) {
    let hex = (value & 0xffffff).toString(16);
    while (hex.length < 6) {
      hex = `0${hex}`;
    }
    return `#${hex}`;
  }
  return `#${formatArgbHex(value)}`;
}

/**
 * 列表行的 ForEach 键里的遮蔽状态（任务 3.3）：访问密码开关与本次是否已解锁都算进来，
 * 切换开关或解锁后行键必然变化，列表行立即重建，不再依赖重启。
 */
export function maskingStateOf(passwordAccess: boolean, unlocked: boolean): string {
  return passwordAccess ? (unlocked ? 'access-unlocked' : 'access-locked') : 'access-off';
}

/**
 * 列表行的 ForEach 键。不能用笔记标识：编辑后标识不变，行会被复用，标题、正文与日期停在旧值。
 * 键里带上所有会改变这一行外观的字段；内容变化一定会改 `lastModification`；
 * 遮蔽状态变化（切换访问密码、解锁）与分类改色（分类色条取的是分类颜色）也要重建行。
 */
export function noteRowKey(note: Note, maskingState: string): string {
  return `${note.creation}:${note.lastModification}:${note.title}:${note.content.length}:${note.archived}`
    + `:${note.trashed}:${note.locked}:${note.pinned}:${note.alarm ?? ''}:${note.category?.id ?? ''}`
    + `:${note.category?.color ?? ''}:${maskingState}`;
}

/**
 * 为列表渲染构建“展示副本”（任务 3.2）：访问密码开启且本次已解锁时，把锁定笔记的正文
 * 替换成解密出的明文；解密失败或未解锁的笔记保持原样（仍是密文，由 `listItemOf` 兜底遮蔽）。
 *
 * 解密是异步的，调用方先解出 `decrypted`（密文 → 明文），这里只做纯内存的副本构造，便于单测。
 * 副本只用于渲染，调用方必须继续用原始笔记执行保存，避免把明文写回锁定笔记。
 */
export function displayCopies(notes: Note[], passwordAccess: boolean, unlocked: boolean,
  decrypted: Map<string, string>): Note[] {
  if (!passwordAccess || !unlocked) {
    return notes;
  }
  const copies: Note[] = [];
  for (const note of notes) {
    const plain = note.locked ? decrypted.get(note.content) : undefined;
    if (plain === undefined) {
      copies.push(note);
      continue;
    }
    const copy = note.copy();
    copy.content = plain;
    copies.push(copy);
  }
  return copies;
}

/**
 * 从当前原始笔记里找到与列表行对应的那条。列表行可能拿到解密后的展示副本，
 * 它只能用于渲染；归档、回收站、移除分类等保存路径必须使用这里返回的原始笔记，
 * 否则会把明文写回锁定笔记。
 */
export function saveSourceOf(notes: Note[], displayed: Note): Note | null {
  for (const note of notes) {
    if (note.creation === displayed.creation) {
      return note;
    }
  }
  return null;
}
