import { Note, parseAlarm } from 'domain';

/**
 * 提醒的规则（任务组 9）：配额滚动策略、延后时间、笔记状态变化时该登记还是取消、
 * 置顶通知与提醒的关系。都不依赖系统能力，可以在主机上单测。
 */

/** 代理提醒最多登记多少条（设计里的 N=56）。 */
export const REMINDER_QUOTA: number = 56;

/** 一条待登记的提醒。 */
export class PendingReminder {
  noteId: number = 0;
  /** 提醒时间的时间戳。 */
  at: number = 0;

  constructor(noteId: number = 0, at: number = 0) {
    this.noteId = noteId;
    this.at = at;
  }
}

/** 配额分配的结果。 */
export class QuotaPlan {
  /** 要登记的提醒，按时间从近到远。 */
  scheduled: PendingReminder[] = [];
  /** 因为超出配额而没有登记的提醒。 */
  dropped: PendingReminder[] = [];
}

/**
 * 配额滚动策略：只保留时间最近的 `quota` 条，其余不登记并计入被丢弃的数量。
 * 已经过去的提醒不再登记（由触发处理负责清理）。
 */
export function planReminders(reminders: PendingReminder[], now: number, quota: number): QuotaPlan {
  const plan = new QuotaPlan();
  const future = reminders.filter((reminder) => reminder.at > now);
  future.sort((left, right) => left.at - right.at);
  for (let i = 0; i < future.length; i++) {
    if (i < quota) {
      plan.scheduled.push(future[i]);
    } else {
      plan.dropped.push(future[i]);
    }
  }
  return plan;
}

/** 从笔记里取出待登记的提醒；没有提醒或时间无效时返回 null。 */
export function reminderOf(note: Note): PendingReminder | null {
  const alarm = parseAlarm(note.alarm);
  if (alarm <= 0 || note.trashed) {
    return null;
  }
  return new PendingReminder(note.creation ?? 0, alarm);
}

/** 延后提醒的时间：现在加上设置的分钟数。 */
export function snoozeUntil(now: number, snoozeMinutes: number): number {
  const minutes = snoozeMinutes > 0 ? snoozeMinutes : 10;
  return now + minutes * 60 * 1000;
}

/** 提醒时间是否可接受：必须是将来（设置提醒时拒绝过去的时间）。 */
export function isAcceptableReminder(alarm: number, now: number): boolean {
  return alarm > now;
}

export enum ReminderAction {
  None = 0,
  Register = 1,
  Cancel = 2,
}

/**
 * 笔记状态变化后提醒该怎么办：
 * 移入回收站或彻底删除要取消，取消归档或移出回收站要重新登记，锁定的笔记不登记提醒。
 */
export function actionForNote(trashed: boolean, deleted: boolean, hasReminder: boolean, locked: boolean): ReminderAction {
  if (deleted || trashed) {
    return ReminderAction.Cancel;
  }
  if (!hasReminder || locked) {
    return ReminderAction.None;
  }
  return ReminderAction.Register;
}

/**
 * 置顶通知与提醒互不顶替：同一条笔记既有提醒又置顶时，
 * 提醒到点仍要弹提醒，置顶通知保持不动。
 */
export function pinnedNotificationSurvivesReminder(pinned: boolean): boolean {
  return pinned;
}
