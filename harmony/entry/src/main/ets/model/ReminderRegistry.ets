import { JsonKind, parseJson } from 'domain';
import { PendingReminder, QuotaPlan } from './ReminderRules';

/**
 * 代理提醒的登记表（任务 9.3）：记住每条笔记在系统里登记的提醒标识，
 * 以便取消或重新登记。表以 JSON 存在首选项里，这里只做编码、解码与配对的整理。
 */

export class ReminderRegistry {
  /** 笔记标识 → 系统提醒标识。 */
  entries: Map<number, number> = new Map<number, number>();

  /** 编码成存进首选项的 JSON。 */
  encode(): string {
    const parts: string[] = [];
    this.entries.forEach((reminderId, noteId) => {
      parts.push(`"${noteId}":${reminderId}`);
    });
    return `{${parts.join(',')}}`;
  }

  /** 从首选项里的 JSON 还原；内容不对时返回空表。 */
  static decode(text: string): ReminderRegistry {
    const registry = new ReminderRegistry();
    const root = parseJson(text);
    if (root === null || root.kind !== JsonKind.Object) {
      return registry;
    }
    root.fields.forEach((value, key) => {
      if (value.kind === JsonKind.Number) {
        const noteId = Number(key);
        if (Number.isFinite(noteId)) {
          registry.entries.set(noteId, value.numberValue);
        }
      }
    });
    return registry;
  }

  /** 记下一条笔记的提醒标识。 */
  put(noteId: number, reminderId: number): void {
    this.entries.set(noteId, reminderId);
  }

  /** 取一条笔记的提醒标识；没有登记时返回 0。 */
  get(noteId: number): number {
    return this.entries.get(noteId) ?? 0;
  }

  /** 去掉一条笔记的登记。 */
  remove(noteId: number): void {
    this.entries.delete(noteId);
  }

  /** 已经登记的笔记标识。 */
  noteIds(): number[] {
    const ids: number[] = [];
    this.entries.forEach((reminderId, noteId) => {
      ids.push(noteId);
    });
    return ids;
  }
}

/** 重新登记时要做的事。 */
export class ReconcilePlan {
  /** 需要取消的旧提醒。 */
  cancel: number[] = [];
  /** 需要重新登记的笔记。 */
  publish: PendingReminder[] = [];
  /** 超出配额而没有登记的笔记。 */
  dropped: number[] = [];
}

/**
 * 按新的登记计划整理登记表：不在计划里的旧提醒要取消，计划里的要重新登记。
 * 已经取消过的（表里没有）不重复取消。
 */
export function reconcile(registry: ReminderRegistry, plan: QuotaPlan): ReconcilePlan {
  const result = new ReconcilePlan();
  const scheduledIds = new Set<number>();
  for (const reminder of plan.scheduled) {
    scheduledIds.add(reminder.noteId);
    result.publish.push(reminder);
  }
  for (const noteId of registry.noteIds()) {
    if (!scheduledIds.has(noteId)) {
      result.cancel.push(registry.get(noteId));
    }
  }
  for (const reminder of plan.dropped) {
    result.dropped.push(reminder.noteId);
  }
  return result;
}
