import { Attachment } from './Attachment';
import { sameCategory } from './Category';
import { Note } from './Note';
import { isFutureAlarm } from '../time/DateRules';

/**
 * 保存笔记的规则，与安卓版编辑页的保存流程一致（DetailFragment.saveNote、discard、onSaveFinished，
 * SaveNoteTask，DbHelper.updateNote、updateNoteMerged，NoteMerger）。这里只做判断，
 * 不碰数据库与文件；数据层按这里给出的结果去执行。
 */

/** 保存一次笔记时可能的结果。 */
export enum SaveDecision {
  /** 笔记处于锁定状态且本次还没有通过密码验证：不保存，避免用编辑器里的内容盖掉加密的正文。 */
  LockedUnverified = 0,
  /** 离开编辑页时标题、正文和附件都是空：不创建这条笔记。 */
  Empty = 1,
  /** 与上一次保存相比没有任何变化：不写数据库。 */
  Unchanged = 2,
  /** 需要保存。 */
  Save = 3,
}

/** 一次保存的计划。 */
export class SavePlan {
  decision: SaveDecision = SaveDecision.Unchanged;
  /** 保存时是否把修改时间更新为现在。只改了分类、归档、回收站或锁定状态时不更新。 */
  updateLastModification: boolean = true;
}

/** 一次“放弃更改”的计划。 */
export class DiscardPlan {
  /** 进入编辑页之后新增的附件，它们的文件要删除。 */
  attachmentsToDelete: Attachment[] = [];
  /** 需要写回数据库的原始笔记；新笔记从未保存过，直接丢弃时为 null。 */
  noteToRestore: Note | null = null;
}

/**
 * 编辑页判断“有没有变化”所依据的两份笔记（安卓版的 noteOriginal 与 note）。
 * original 是打开编辑页时的笔记，persisted 是上一次保存成功时的笔记；
 * 新笔记的两份都是一条空笔记（没有标识）。
 */
export class SaveBaselines {
  original: Note = new Note();
  persisted: Note = new Note();

  constructor(original: Note) {
    this.original = original.copy();
    this.persisted = original.copy();
  }

  /** 保存成功后把两份基线都换成保存结果；保存被跳过（saved 为 null）时保持不变。 */
  advanceTo(saved: Note | null): void {
    if (saved !== null) {
      this.original = saved.copy();
      this.persisted = saved.copy();
    }
  }
}

/** 笔记处于锁定状态且本次还没有通过密码验证。 */
export function isLockedAndUnverified(note: Note | null): boolean {
  return note !== null && note.locked && !note.passwordChecked;
}

/**
 * 把输入框里的标题与正文写回编辑笔记（安卓版 saveNote 开头的两行 set）。
 * 锁定且未通过密码验证时输入框里显示的不是真实内容，不写回；没有编辑笔记时什么也不做。
 */
export function syncEditorText(editor: Note | null, title: string, content: string): void {
  if (editor === null || isLockedAndUnverified(editor)) {
    return;
  }
  editor.title = title;
  editor.content = content;
}

/**
 * 保存时是否更新修改时间（安卓版 lastModificationUpdatedNeeded）。
 * 把基线的分类、归档、回收站、锁定状态换成编辑页的值之后，如果还有别的不同，才说明内容变了。
 * 不改动传入的两个对象。
 */
export function needsLastModificationUpdate(baseline: Note, editor: Note): boolean {
  const reference = baseline.copy();
  reference.category = editor.category;
  reference.archived = editor.archived;
  reference.trashed = editor.trashed;
  reference.locked = editor.locked;
  return editor.isChanged(reference);
}

/**
 * 决定这次保存怎么做（安卓版 saveNote）。调用前先用 syncEditorText 把输入框的内容写回编辑笔记。
 * @param editor        编辑页当前的笔记
 * @param baseline      上一次保存时的笔记（新笔记是一条空笔记）
 * @param goingBack     是否因为离开编辑页而保存。只有这时空笔记才被直接丢弃
 * @param autoLocation  是否开启了“自动定位”。开启时新笔记的位置不算用户修改，不触发保存
 */
export function planSave(editor: Note, baseline: Note, goingBack: boolean, autoLocation: boolean): SavePlan {
  const plan = new SavePlan();
  if (isLockedAndUnverified(editor)) {
    plan.decision = SaveDecision.LockedUnverified;
    return plan;
  }
  if (goingBack && editor.title === '' && editor.content === '' && editor.attachments.length === 0) {
    plan.decision = SaveDecision.Empty;
    return plan;
  }
  const reference = baseline.copy();
  if (editor.creation === null && autoLocation) {
    reference.latitude = editor.latitude;
    reference.longitude = editor.longitude;
  }
  if (!editor.isChanged(reference)) {
    plan.decision = SaveDecision.Unchanged;
    return plan;
  }
  plan.decision = SaveDecision.Save;
  plan.updateLastModification = needsLastModificationUpdate(baseline, editor);
  return plan;
}

/**
 * 决定“放弃更改”怎么做（安卓版 discard）。
 * 进入编辑页之后新增的附件要删除；“已保存的附件”指原来就有的加上基线里的，它们都保留。
 * 已经保存过的笔记要把原始内容写回去（不更新修改时间）；新笔记直接丢弃。
 */
export function planDiscard(original: Note, baseline: Note, editor: Note): DiscardPlan {
  const plan = new DiscardPlan();
  const savedAttachments = original.attachments.concat(baseline.attachments);
  plan.attachmentsToDelete = editor.attachments.filter((attachment) => {
    return !savedAttachments.some((saved) => saved.sameAs(attachment));
  });
  plan.noteToRestore = original.creation !== null ? original : null;
  return plan;
}

/**
 * 保存时保护外部改动（安卓版 NoteMerger.mergePreservingExternalChanges）。
 * 编辑期间，分类、归档、回收站、提醒、锁定状态可能被别的流程改了（比如从通知把提醒推迟）。
 * 编辑页没有改动某一项时，以数据库里的当前值为准；编辑页改过的以编辑页为准。
 * 笔记已被删除（current 为 null）时无从合并，原样返回编辑笔记的副本。
 * 返回编辑笔记的副本，不改动传入的对象。
 */
export function mergePreservingExternalChanges(editor: Note, original: Note, current: Note | null): Note {
  const merged = editor.copy(true);
  if (current === null) {
    return merged;
  }
  if (sameCategory(editor.category, original.category)) {
    merged.category = current.category;
  }
  if (editor.archived === original.archived) {
    merged.archived = current.archived;
  }
  if (editor.trashed === original.trashed) {
    merged.trashed = current.trashed;
  }
  if (editor.alarm === original.alarm) {
    merged.alarm = current.alarm;
  }
  if (editor.reminderFired === original.reminderFired) {
    merged.reminderFired = current.reminderFired;
  }
  if (editor.recurrenceRule === original.recurrenceRule) {
    merged.recurrenceRule = current.recurrenceRule;
  }
  if (editor.locked === original.locked) {
    merged.locked = current.locked;
  }
  return merged;
}

/** 写入数据库前补上标识与修改时间（安卓版 updateNoteInTransaction 的开头部分）。 */
export function applyTimestamps(note: Note, updateLastModification: boolean, now: number): void {
  if (note.creation === null) {
    note.creation = now;
  }
  if (note.lastModification === null || updateLastModification) {
    note.lastModification = now;
  }
}

/**
 * 计算一次保存实际要写入数据库的笔记。返回 null 表示这次保存要跳过，不产生任何副作用。
 *
 * - 没有标识的是新笔记（或合并的结果）：补上标识与修改时间后创建
 * - 已保存过的笔记：先合并外部的改动，提醒时间还在将来时把“提醒已触发”清零；
 *   它在编辑期间已被删除（current 为 null）时跳过，不会把它重新创建出来
 *
 * 返回值是新对象，不改动传入的对象。它的 attachmentsOld 是基线里的附件（已保存的那一份），
 * 数据层用它和 attachments 比较出本次删除的附件。
 *
 * @param editor      要保存的内容
 * @param baselines   编辑页的两份基线
 * @param current     数据库里现在的笔记；尚未读取或已被删除时为 null（新笔记不受影响）
 */
export function noteToPersist(editor: Note, baselines: SaveBaselines, current: Note | null,
  updateLastModification: boolean, now: number): Note | null {
  let toPersist: Note | null;
  if (editor.creation === null) {
    toPersist = editor.copy(true);
  } else if (current === null) {
    return null;
  } else {
    toPersist = mergePreservingExternalChanges(editor, baselines.original, current);
    if (isFutureAlarm(toPersist.alarm, now)) {
      toPersist.reminderFired = false;
    }
  }
  toPersist.attachmentsOld = baselines.persisted.attachments.slice();
  applyTimestamps(toPersist, updateLastModification, now);
  return toPersist;
}
