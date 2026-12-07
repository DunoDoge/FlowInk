import { Note } from 'domain';

/**
 * 撤销条（任务 5.6）。安卓版的批量操作先改内存里的列表，弹出撤销条；触摸列表、离开列表页或
 * 打开导航时“提交”变更（真正写库并发出事件）。撤销时把笔记恢复为原来的状态。
 *
 * 这里只维护待撤销的操作与其原始状态，不碰数据库；提交与撤销由页面调用数据层完成。
 */

export enum UndoKind {
  Archive = 0,
  Trash = 1,
  Uncategorize = 2,
}

/** 一条笔记在操作前的状态，撤销时原样写回。 */
export class NoteSnapshot {
  noteId: number = 0;
  archived: boolean = false;
  trashed: boolean = false;
  categoryId: number | null = null;
  /** 移入回收站前的提醒时间，撤销时要重新登记；空表示没有提醒。 */
  alarm: string | null = null;
  recurrenceRule: string | null = null;
}

/** 一次待撤销的操作。 */
export class UndoEntry {
  kind: UndoKind = UndoKind.Archive;
  snapshots: NoteSnapshot[] = [];
  /** 操作后的提示文字的资源名。 */
  messageResource: string = '';

  constructor(kind: UndoKind = UndoKind.Archive, snapshots: NoteSnapshot[] = [], messageResource: string = '') {
    this.kind = kind;
    this.snapshots = snapshots;
    this.messageResource = messageResource;
  }
}

/** 撤销条的状态：同一时刻只有一次待撤销的操作。 */
export class UndoState {
  pending: UndoEntry | null = null;

  /** 记下一次操作，之前的待撤销操作先提交。 */
  remember(entry: UndoEntry): UndoEntry | null {
    const previous = this.pending;
    this.pending = entry;
    return previous;
  }

  /** 提交待撤销的操作，返回要写库的条目；没有时返回 null。 */
  commit(): UndoEntry | null {
    const entry = this.pending;
    this.pending = null;
    return entry;
  }

  /** 撤销，返回要恢复的条目；没有时返回 null。 */
  undo(): UndoEntry | null {
    return this.commit();
  }

  /** 是否有待撤销的操作。 */
  hasPending(): boolean {
    return this.pending !== null;
  }
}

/** 从一条笔记取出操作前的状态。 */
export function snapshotOf(note: Note): NoteSnapshot {
  const snapshot = new NoteSnapshot();
  snapshot.noteId = note.creation ?? 0;
  snapshot.archived = note.archived;
  snapshot.trashed = note.trashed;
  snapshot.categoryId = note.category === null ? null : note.category.id;
  snapshot.alarm = note.alarm;
  snapshot.recurrenceRule = note.recurrenceRule;
  return snapshot;
}

/** 归档操作的提示文字资源。 */
export function archiveMessageResource(archived: boolean): string {
  return archived ? 'note_archived' : 'note_unarchived';
}

/** 回收站操作的提示文字资源。 */
export function trashMessageResource(trashed: boolean): string {
  return trashed ? 'note_trashed' : 'note_untrashed';
}

/** 移除分类的提示文字资源。 */
export function uncategorizeMessageResource(): string {
  return 'notes_category_removed';
}
