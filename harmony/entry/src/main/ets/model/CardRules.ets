import { Note } from 'domain';

/**
 * 桌面卡片与动态快捷方式的规则（任务组 11）：卡片显示哪些笔记、锁定笔记如何遮蔽、
 * 数据变化后要不要刷新、单条笔记快捷方式的创建与启停。都不依赖系统能力，可在主机上单测。
 */

/** 卡片里显示一条笔记需要的信息。 */
export class CardNote {
  noteId: number = 0;
  title: string = '';
  content: string = '';
  /** 锁定的笔记只显示标题，正文不显示（任务 11.4）。 */
  masked: boolean = false;
}

/** 把笔记变成卡片上的条目；锁定笔记不显示正文。 */
export function cardNoteOf(note: Note): CardNote {
  const card = new CardNote();
  card.noteId = note.creation ?? 0;
  card.title = note.title === '' ? note.content.split('\n')[0] : note.title;
  card.masked = note.locked;
  card.content = note.locked ? '' : note.content;
  return card;
}

/** 简单卡片：显示最近修改的一条未归档、未删除的笔记。 */
export function simpleCardNote(notes: Note[]): CardNote | null {
  const candidates = notes.filter((note) => !note.archived && !note.trashed && note.title !== '');
  if (candidates.length === 0) {
    return null;
  }
  candidates.sort((left, right) => (right.lastModification ?? 0) - (left.lastModification ?? 0));
  return cardNoteOf(candidates[0]);
}

/** 列表卡片的配置。 */
export class ListCardConfig {
  /** 只看某个分类；null 表示全部。 */
  categoryId: number | null = null;
  /** 标题或正文里要包含的文字；空表示不过滤。 */
  searchPattern: string = '';
  /** 最多显示几条。 */
  limit: number = 5;
}

/** 列表卡片：按配置筛选，最近修改的在前，最多显示 limit 条。 */
export function listCardNotes(notes: Note[], config: ListCardConfig): CardNote[] {
  const result: CardNote[] = [];
  const candidates = notes.filter((note) => {
    if (note.archived || note.trashed) {
      return false;
    }
    if (config.categoryId !== null && (note.category === null || note.category.id !== config.categoryId)) {
      return false;
    }
    if (config.searchPattern !== '') {
      const text = `${note.title} ${note.content}`;
      if (!text.includes(config.searchPattern)) {
        return false;
      }
    }
    return true;
  });
  candidates.sort((left, right) => (right.lastModification ?? 0) - (left.lastModification ?? 0));
  for (let i = 0; i < candidates.length && i < config.limit; i++) {
    result.push(cardNoteOf(candidates[i]));
  }
  return result;
}

/**
 * 卡片内容的签名：标识与修改时间的组合。
 * 收藏、编辑或删除笔记会改变签名；只是打开卡片不会。用于判断要不要刷新（任务 11.3）。
 */
export function cardSignature(notes: Note[]): string {
  const parts: string[] = [];
  for (const note of notes) {
    parts.push(`${note.creation ?? 0}:${note.lastModification ?? 0}`);
  }
  parts.sort();
  return parts.join(',');
}

/** 新签名与上次不同时才刷新卡片。 */
export function shouldRefreshCard(previousSignature: string, notes: Note[]): boolean {
  return previousSignature !== cardSignature(notes);
}

/** 单条笔记快捷方式的状态（任务 11.5）。 */
export enum ShortcutState {
  None = 0,
  Enabled = 1,
  Disabled = 2,
}

/** 动态快捷方式最多几条。 */
export const MAX_DYNAMIC_SHORTCUTS: number = 5;

/** 快捷方式的动作。 */
export enum ShortcutCommand {
  Create = 0,
  Enable = 1,
  Disable = 2,
  Remove = 3,
  None = 4,
}

/**
 * 分析一次快捷方式请求：已经存在就更新状态，不存在就创建；
 * 超过上限时不再创建（返回 None）。
 */
export function shortcutCommand(current: ShortcutState, existingCount: number): ShortcutCommand {
  if (current === ShortcutState.None) {
    return existingCount >= MAX_DYNAMIC_SHORTCUTS ? ShortcutCommand.None : ShortcutCommand.Create;
  }
  return current === ShortcutState.Enabled ? ShortcutCommand.Disable : ShortcutCommand.Enable;
}
