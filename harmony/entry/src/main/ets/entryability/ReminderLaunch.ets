import { common } from '@kit.AbilityKit';
import { Want } from '@kit.AbilityKit';
import {
  getSetting,
  initializeDatabase,
  initializePreferences,
  noteById,
  saveNote,
  setSetting,
} from 'data';
import { SETTING_REMINDER_REGISTRY } from 'data';
import { Note, nextReminderOf, parseAlarm } from 'domain';
import { cancelReminder, publishReminder, ReminderSpec } from 'platform';
import { notificationText, reminderBodyOf } from '../model/NotificationRules';
import { ReminderRegistry } from '../model/ReminderRegistry';
import { localizedAppName } from '../common/AppName';

/**
 * 提醒到点后的处理（任务 9.4）：从通知打开应用时，如果笔记的提醒已经过去，
 * 就把提醒时间推进到下一次（按重复规则），取消归档，并重新登记下一次提醒。
 * 过期保护：提醒时间没到就什么都不做。需要真机验证。
 */
export async function handleReminderLaunch(context: common.UIAbilityContext, want: Want): Promise<void> {
  const parameters = want.parameters;
  if (parameters === undefined || parameters === null) {
    return;
  }
  const raw = parameters['noteId'];
  const noteId = typeof raw === 'number' ? raw : Number(raw);
  if (!Number.isFinite(noteId) || noteId <= 0) {
    return;
  }
  await initializePreferences(context);
  await initializeDatabase(context);
  const note = await noteById(noteId);
  if (note === null) {
    return;
  }
  const now = Date.now();
  const alarm = parseAlarm(note.alarm);
  if (alarm <= 0 || alarm > now) {
    // 提醒还没到，属于提前打开通知的情况
    return;
  }
  note.reminderFired = true;
  const next = nextReminderOf(note, now);
  if (next > 0) {
    note.alarm = String(next);
  }
  note.archived = false;
  await saveNote(context, note, true);

  const registry = ReminderRegistry.decode(await getSetting(SETTING_REMINDER_REGISTRY));
  const oldReminder = registry.get(noteId);
  if (oldReminder !== 0) {
    await cancelReminder(oldReminder);
    registry.remove(noteId);
  }
  if (next > 0) {
    const spec = new ReminderSpec();
    // 锁定笔记的正文不进入通知：这里读到的是 ENC1 密文，且通知在锁屏也可见
    const text = notificationText(note, true, localizedAppName(context));
    spec.at = next;
    spec.noteId = noteId;
    spec.title = text.title;
    spec.content = reminderBodyOf(text);
    spec.expiredContent = spec.content;
    const reminderId = await publishReminder(context, spec);
    if (reminderId >= 0) {
      registry.put(noteId, reminderId);
    }
  }
  await setSetting(SETTING_REMINDER_REGISTRY, registry.encode());
}
